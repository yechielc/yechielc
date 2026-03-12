public without sharing class FinancialLogPdfButtonController {
    private Financial_Log__c financialLog { get; set; }
    public Financial_Log__c currentFinancialLog { get; set; }
    public String firstIPName { get; set; }
    public String secondIPName { get; set; }
    public Decimal accountBalance { get; set; }
    public List<TableRow> accountStatementRows { get; set; }
    public List<TableRow> programRows { get; set; }
    public Datetime dateDocument { get; set; }
    public Decimal programChargesSum { get; set; }
    public Decimal bankFeesSum { get; set; }
    public Decimal paidSum { get; set; }
    public Decimal totalCurrentBalance { get; set; }
    public Decimal estimatedFutureBalance { get; set; }
    public Decimal totalProgramCost { get; set; }

    public static final String PDF_NAME = 'Financial Log.pdf';
    private static final String PDF_REFERENCE = '/apex/{1}?Id={2}';

    public FinancialLogPdfButtonController(ApexPages.StandardController stdController) {

        this.financialLog = (Financial_Log__c) stdController.getRecord();
        if (this.financialLog != null && String.isNotEmpty(this.financialLog.Id)) {
            this.currentFinancialLog = [
                    SELECT Id,
                            Household__r.First_IP_Name__c,
                            Household__r.Second_IP_Name__c,
                            Account_Number__c,
                            Account_Balance__c,
                            All_Payments_Request__c
                    FROM Financial_Log__c
                    WHERE Id = :this.financialLog.Id
                    LIMIT 1
            ];

            if(String.isNotBlank(this.currentFinancialLog.Household__r.First_IP_Name__c)){
                Contact firstIP = [SELECT Id, FirstName, LastName  FROM Contact
                WHERE Id = :this.currentFinancialLog.Household__r.First_IP_Name__c];
                if (firstIP != null)
                this.firstIPName = firstIP.FirstName + ' ' + firstIP.LastName;
            }

            if(String.isNotBlank(this.currentFinancialLog.Household__r.Second_IP_Name__c)){
                Contact secondIP = [SELECT Id, FirstName, LastName  FROM Contact
                WHERE Id = :this.currentFinancialLog.Household__r.Second_IP_Name__c];
                if (secondIP != null)
                this.secondIPName = secondIP.FirstName + ' ' + secondIP.LastName;
            }

            this.accountBalance = (this.currentFinancialLog.Account_Balance__c == null)?0:this.currentFinancialLog.Account_Balance__c;

            this.retrieveFilteredPlans(this.currentFinancialLog.Id);
            this.retrieveAllPlans(this.currentFinancialLog.Id);

        }

        Datetime now = Datetime.now();
        Integer offset = UserInfo.getTimeZone().getOffset(now);
        this.dateDocument = now.addSeconds(offset / 1000);

    }
    private void retrieveFilteredPlans(Id logId) {
        List<Payment_Request__c> filteredPayments = new List<Payment_Request__c>();
        List<TableRow> tableRows = new List<TableRow>();

        filteredPayments = [
                SELECT Id,
                        Financial_Log__c,
                        Financial_Log__r.All_Payments_Request__c,
                        PDF_populate_records_by_status__c,
                        PDF_populate_records_by_Program__c,
                        Sent_for_Approval__c,
                        Name,
                        PDF_Account_statement_Account_name__c,
                        PDF_Account_statements_Credit_debit_USD__c,
                        PDF_Account_statement_Program_charges__c,
                        Main_Payment_Plan_Amount__c,
                        Amount__c,
                        Bank_Account__c
                FROM Payment_Request__c
                WHERE Financial_Log__c = :logId AND PDF_populate_records_by_status__c = TRUE AND PDF_populate_records_by_Program__c = TRUE
                ORDER BY Sent_for_Approval__c ASC
        ];
        Integer counter = 0;
        CustomerWrapper wrapper = retrieveAllCustomerPayments(logId);

        for (Payment_Request__c payment : filteredPayments) {
            TableRow currentRow = new TableRow();
            currentRow.nameRecord = payment.Name;
            currentRow.datePayment = payment.Sent_for_Approval__c;
            currentRow.bankAccount = payment.Bank_Account__c;
            // currentRow.nrRow = ++counter;
            currentRow.amountToDisplayUSD = payment.PDF_Account_statements_Credit_debit_USD__c;
            currentRow.isProgramCharges = payment.PDF_Account_statement_Program_charges__c;
            tableRows.add(currentRow);

            if (wrapper.parentIdToChild.get(payment.Id) != null) {
                List<TableRow> customerPayments = wrapper.parentIdToChild.get(payment.Id);
                for (TableRow paymentCustomerRow : customerPayments) {
                    paymentCustomerRow.nrRow = ++counter;
                    tableRows.add(paymentCustomerRow);
                }
            }
        }

        if (!wrapper.orphanChildren.isEmpty()) {
            // for (TableRow row : wrapper.orphanChildren) {
            //     row.nrRow = ++counter;
            // }
            tableRows.addAll(wrapper.orphanChildren);
        }

        //tableRows.addAll(retrieveAllCustomerPayments(logId, counter));

        // tableRows.sort();
        sortTableRows(tableRows);
        for (Integer i = 0; i < tableRows.size(); i++) {
            tableRows.get(i).nrRow = i+1;            
        }

        Decimal sumCharges = 0;
        Decimal bankFees = 0;
        Decimal paidSum = 0;
        Decimal lastBalance;
        for (TableRow row : tableRows) {
            if (row.balance == null) {
                if (lastBalance == null) {
                    row.balance = 0;
                } else {
                    row.balance = lastBalance;
                }

            }
            if (row.amountToDisplayUSD != null) {
                addCorrectBalance(row, tableRows);

                if (row.isProgramCharges == true) {
                    if (!row.isPositive) {
                        sumCharges += row.amountToDisplayUSD;
                    }
                } else if (row.isProgramCharges == false) {
                    bankFees += row.amountToDisplayUSD;
                }
                if (row.isPositive) {
                    paidSum += row.amountToDisplayUSD;
                }
            }
            lastBalance = row.balance;
        }
        this.totalCurrentBalance = paidSum + bankFees + sumCharges;
        this.paidSum = paidSum;
        this.bankFeesSum = bankFees;
        this.programChargesSum = sumCharges;
        this.accountStatementRows = tableRows;
        Decimal allPaymentRequest = (this.currentFinancialLog.All_Payments_Request__c != null) ? this.currentFinancialLog.All_Payments_Request__c : 0;
        this.estimatedFutureBalance = allPaymentRequest + this.programChargesSum;
    }
    private static CustomerWrapper retrieveAllCustomerPayments(Id logId) {
        CustomerWrapper wrapper = new CustomerWrapper();
        List<TableRow> tableRows = new List<TableRow>();
        List<Customer_Payment__c> allCustomerPayments = new List<Customer_Payment__c>();
        List<TableRow> withoutParent = new List<TableRow>();
        Map<String, List<TableRow>> parentIdToChild = new Map<String, List<TableRow>>();
        allCustomerPayments = [
                SELECT Id,
                        Financial_Log__c,
                        Name,
                        Activity_Description__c,
                        Payment_Date__c,
                        Bank_Account__c,
                        Bank_Account__r.Name,
                        Amount__c, Payment_Request__c
                FROM Customer_Payment__c
                WHERE Financial_Log__c = :logId /*AND Payment_Request__c != NULL*/
                ORDER BY Payment_Date__c ASC
        ];
        for (Customer_Payment__c customerPayment : allCustomerPayments) {
            TableRow currentRow = new TableRow();
            currentRow.nameRecord = customerPayment.Activity_Description__c;
            currentRow.datePayment = customerPayment.Payment_Date__c;
            currentRow.bankAccount = (customerPayment.Bank_Account__c != null) ? customerPayment.Bank_Account__r.Name : null;
            //currentRow.nrRow = ++count;
            currentRow.amountToDisplayUSD = customerPayment.Amount__c;
            currentRow.isPositive = true;
            if (customerPayment.Payment_Request__c == null) {
                withoutParent.add(currentRow);
            } else {
                List<TableRow> kids = parentIdToChild.get(customerPayment.Payment_Request__c) == null ? new List<TableRow>() : parentIdToChild.get(customerPayment.Payment_Request__c);
                kids.add(currentRow);
                parentIdToChild.put(customerPayment.Payment_Request__c, kids);
            }

            tableRows.add(currentRow);
        }
        wrapper.allRows = tableRows;
        wrapper.orphanChildren = withoutParent;
        wrapper.parentIdToChild = parentIdToChild;
        //customer wrapper
        return wrapper;
    }

    private void retrieveAllPlans(Id logId) {
        List<Payment_Request__c> allPayments = new List<Payment_Request__c>();
        List<TableRow> tableRows = new List<TableRow>();
        allPayments = [
                SELECT Id,
                        Financial_Log__c,
                        Financial_Log__r.All_Payments_Request__c,
                        Payment_Status__c,
                        Sent_for_Approval__c,
                        Payment_Number__c,
                        Amount__c,
                        Name,
                        Bank_Account__c,
                        PDF_program_payment_schedule_Amount_USD__c,
                        PDF_populate_records_by_Program__c,
                        PDF_program_payment_schedule_Activity_d__c,
                        //Discount__c,
                        CreatedDate

                FROM Payment_Request__c
                WHERE Financial_Log__c = :logId AND PDF_populate_records_by_Program__c = TRUE
                ORDER BY Payment_Number__c ASC
        ];
        Integer counter = 0;
        Decimal programSum = 0;
        for (Payment_Request__c payment : allPayments) {
            String bankfee = 'bank fee';
            if(!payment.Name.toLowerCase().contains(bankfee.toLowerCase())){
                //Boolean hasDiscount = (payment.Discount__c != null && payment.Discount__c != 0) ? true : false;
            TableRow currentRow = new TableRow();
            currentRow.nrRow = ++counter;
            currentRow.nameRecord = payment.PDF_program_payment_schedule_Activity_d__c;
            currentRow.isPositive = true;
            currentRow.amountToDisplayUSD = payment.PDF_program_payment_schedule_Amount_USD__c == null ? 0 : payment.PDF_program_payment_schedule_Amount_USD__c;
            tableRows.add(currentRow);
            programSum = payment.Financial_Log__r.All_Payments_Request__c;
            /*if (!currentRow.isDiscount && payment.Amount__c != null) {
                programSum += currentRow.amountToDisplayUSD = payment.Amount__c;
            }
            if (hasDiscount && currentRow.amountToDisplayUSD != null) {
                TableRow discountRow = createDiscountRow(currentRow, ++counter, payment.Discount__c);
                discountRow.isPositive = false;
                tableRows.add(discountRow);
            }*/
            }
        }
        this.totalProgramCost = programSum;
        this.programRows = tableRows;
    }
    private static void addCorrectBalance(TableRow currentRow, List<TableRow> tableRows) {
        Decimal currentValue = currentRow.amountToDisplayUSD;
        // Decimal correctBalance = (currentRow.isPositive && currentValue < 0) || (!currentRow.isPositive && currentValue > 0) ? (-1) * currentValue : currentValue;
        Decimal correctBalance = currentValue;
        if (currentRow.nrRow == 1) {
            currentRow.balance = correctBalance;
        } else {
            currentRow.balance = tableRows[currentRow.nrRow - 2].balance + correctBalance;
        }
    }

    public static Attachment generateVFasPdf(Id recordId) {

        List<String> params = new List<String>{
                URL.getSalesforceBaseUrl().toExternalForm(), 'c__FinancialLogButtonPage', recordId
        };

        String urlString = String.format(PDF_REFERENCE, params);
        PageReference page = new PageReference(urlString);
        page.setRedirect(true);
        Blob pdf;
        try {
            pdf = page.getContentAsPDF();
        } catch (Exception e) {
            System.debug(e.getMessage());
            pdf = Blob.valueOf(e.getMessage());
        }
        Attachment att = new Attachment();
        att.Body = pdf;
        att.Name = PDF_NAME;
        att.IsPrivate = false;
        att.ParentId = recordId;

        return att;
    }

    private static void sortTableRows( List<TableRow> tableRowsToSort){
        Integer n = tableRowsToSort.size();
        Boolean swapped;
        do {
            swapped = false;
            for(Integer i = 1; i < n; i++) {
                if(tableRowsToSort[i - 1].datePayment > tableRowsToSort[i].datePayment) {
                    
                    TableRow temp = tableRowsToSort[i - 1];
                    tableRowsToSort[i - 1] = tableRowsToSort[i];
                    tableRowsToSort[i] = temp;
                    swapped = true;
                }
            }
            n = n - 1;
        } while(swapped);

    }

    public class CustomerWrapper {
        public List<TableRow> allRows;
        public Map<String, List<TableRow>> parentIdToChild;
        public List<TableRow> orphanChildren;
    }

    
    public class TableRow {
        // public class TableRow implements Comparable{
        public String nameRecord { get; set; }
        public Date datePayment { get; set; }
        public String bankAccount { get; set; }
        public Boolean isDiscount { get; set; }
        public Boolean isProgramCharges { get; set; }
        public Boolean isPositive { get; set; }
        public Boolean isUSD { get; set; }
        public Decimal amountToDisplayUSD { get; set; }
        public Decimal balance { get; set; }
        public Integer nrRow { get; set; }

        public TableRow() {
            this.isUSD = true;
            this.isDiscount = false;
            this.isPositive = false;
        }

        // public Integer compareTo(Object obj) {
        //     if (obj == null) return 1;
    
        //     TableRow other = (TableRow)obj;
        //     if (this.datePayment == null) {
        //         return (other.datePayment == null) ? 0 : -1;
        //     }
        //     if (other.datePayment == null) return 1;
    
        //     // Apex allows direct comparison of Date objects using relational operators
        //     if (this.datePayment > other.datePayment) {
        //         return 1;
        //     } else if (this.datePayment < other.datePayment) {
        //         return -1;
        //     } else {
        //         return 0;
        //     }
        // }

        /*public TableRow duplicate() {
            TableRow row = this;
            TableRow currentRow = new TableRow();
            currentRow.isUSD = row.isUSD;
            currentRow.isDiscount = row.isDiscount;
            currentRow.datePayment = row.datePayment;
            currentRow.bankAccount = row.bankAccount;
            currentRow.nameRecord = row.nameRecord;
            currentRow.symbolCur = row.symbolCur;
            currentRow.amountToDisplayUSD = row.amountToDisplayUSD;
            return currentRow;
        }*/
    }
}