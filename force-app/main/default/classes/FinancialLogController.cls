public with sharing class FinancialLogController {

    private Payment_Request__c paymentRequest { get; set; }
    public Payment_Request__c currentPaymentRequest { get; set; }
    /*private final List<String> PAYMENT_FIELDS_USD = new List<String>{
            'Cost_Escrow_Num__c', 'Cost_Expenses_Num__c', 'Cost_SP_1647_Num__c', 'Cost_SP_1650_Num__c', 'Tammuz__c'
    };*/
    private final static List<String> PAYMENT_FIELDS_USD = new List<String>{
            'Cost_Escrow_Before_Discount__c',
            'Cost_Expenses_Before_Discount__c',
            'Cost_SP_1647_Before_Discount__c',
            'Cost_SP_1650_Before_Discount__c',
            'Tammuz_Before_Discount__c',
            'Tammuz_Brazil_Before_Discount__c'
    };
    private final static Map<String, String> PAYMENT_LABELS_USD = new Map<String, String>{
            'Cost_Escrow_Before_Discount__c' => 'Cost_Escrow_Num__c', 'Cost_Expenses_Before_Discount__c' => 'Cost_Expenses_Num__c',
            'Cost_SP_1647_Before_Discount__c' => 'Cost_SP_1647_Num__c', 'Cost_SP_1650_Before_Discount__c' => 'Cost_SP_1650_Num__c',
            'Tammuz_Before_Discount__c' => 'Tammuz__c',
            'Tammuz_Brazil_Before_Discount__c' => 'Tammuz_Brazil__c'
    };
    /*private final List<String> PAYMENT_FIELDS_EUR = new List<String>{
            'Cost_Escrow_Num__c', 'Cost_Expenses_Num__c', 'Tammuz__c'
    };*/
    private final static List<String> HIDE_AMOUNT_COUNTRIES = new List<String>{
            'USA', 'Israel'
    };
    private final static Map<String, String> PAYMENT_LABELS_EUR = new Map<String, String>{
            'Cost_Escrow_Before_Discount__c' => 'Cost_Escrow_Num__c', 'Cost_Expenses_Before_Discount__c' => 'Cost_Expenses_Num__c',
            'Tammuz_Before_Discount__c' => 'Tammuz__c'
    };
    private final static List<String> PAYMENT_FIELDS_EUR = new List<String>{
            'Cost_Escrow_Before_Discount__c', 'Cost_Expenses_Before_Discount__c', 'Tammuz_Before_Discount__c'
    };
    private final static Map<String, String> SYMBOL_CURRENCY = new Map<String, String>{
            'ILS' => '₪', 'EUR' => '€'
    };
    private static final String PDF_DESCRIPTION = 'Financial for {0}';
    private static final String PDF_NAME = 'Financial Log {0}.pdf';
    private static final String PDF_REFERENCE = '/apex/{1}?Id={2}';

    public List<TableRow> accountStatementRows { get; set; }
    public List<TableRow> programRows { get; set; }
    public Decimal programChargesSum { get; set; }
    public Decimal bankFeesSum { get; set; }
    public Decimal paidSum { get; set; }
    public Decimal totalCurrentBalance { get; set; }
    public Decimal pendingSum { get; set; }
    public Decimal totalProgramCost { get; set; }
    public Datetime dateDocument { get; set; }

    public FinancialLogController(ApexPages.StandardController stdController) {
        this.paymentRequest = (Payment_Request__c) stdController.getRecord();
        if (this.paymentRequest != null && String.isNotEmpty(this.paymentRequest.Id)) {
            this.currentPaymentRequest = [
                    SELECT Id,
                            Financial_Log__c,
                            Financial_Log__r.First__c,
                            Financial_Log__r.Second_IP_Name__c,
                            Financial_Log__r.Account_Number__c,
                            Financial_Log__r.Account_Balance__c
                    FROM Payment_Request__c
                    WHERE Id = :this.paymentRequest.Id
                    LIMIT 1
            ];
            if (String.isNotEmpty(this.currentPaymentRequest.Financial_Log__c)) {
                this.retrieveAllApprovedPlans(this.currentPaymentRequest.Financial_Log__c);
                this.retrieveAllPlans(this.currentPaymentRequest.Financial_Log__c);
            }
        }

        Datetime now = Datetime.now();
        Integer offset = UserInfo.getTimeZone().getOffset(now);
        this.dateDocument = now.addSeconds(offset / 1000);

    }

    private void retrieveAllPlans(Id logId) {
        List<Payment_Request__c> allPayments = new List<Payment_Request__c>();
        List<TableRow> tableRows = new List<FinancialLogController.TableRow>();
        allPayments = [
                SELECT Id,
                        Financial_Log__c,
                        Payment_Status__c,
                        Sent_for_Approval__c,
                        Amount__c,
                        Name,
                        Bank_Account__c,
                        Discount__c,
                        CreatedDate

                FROM Payment_Request__c
                WHERE Financial_Log__c = :logId
                ORDER BY CreatedDate ASC
        ];
        Integer counter = 0;
        Decimal programSum = 0;
        for (Payment_Request__c payment : allPayments) {
            Boolean hasDiscount = (payment.Discount__c != null && payment.Discount__c != 0) ? true : false;
            TableRow currentRow = new TableRow();
            currentRow.nrRow = ++counter;
            currentRow.nameRecord = payment.Name;
            currentRow.bankAccount = payment.Bank_Account__c;
            currentRow.isPositive = true;
            currentRow.amountToDisplayUSD = payment.Amount__c == null ? 0 : payment.Amount__c;
            tableRows.add(currentRow);
            if (!currentRow.isDiscount && payment.Amount__c != null) {
                programSum += currentRow.amountToDisplayUSD = payment.Amount__c;
            }
            if (hasDiscount && currentRow.amountToDisplayUSD != null) {
                TableRow discountRow = createDiscountRow(currentRow, ++counter, payment.Discount__c);
                discountRow.isPositive = false;
                tableRows.add(discountRow);
            }

        }
        this.totalProgramCost = programSum;
        this.programRows = tableRows;
    }

    private void retrieveAllApprovedPlans(Id logId) {
        List<Payment_Request__c> allPayments = new List<Payment_Request__c>();
        List<TableRow> tableRows = new List<FinancialLogController.TableRow>();
        Map<String, Schema.SObjectType> schemaMap = Schema.getGlobalDescribe();
        Schema.SObjectType workOrderSchema = schemaMap.get('Payment_Request__c');
        Map<String, Schema.SObjectField> fieldMap = workOrderSchema.getDescribe().fields.getMap();

        allPayments = [
                SELECT Id,
                        Financial_Log__c,
                        Payment_Status__c,
                        Sent_for_Approval__c,
                        Cost_Escrow_Num__c,
                        Cost_Expenses_Num__c,
                        Cost_SP_1647_Num__c,
                        Cost_SP_1650_Num__c,
                        Tammuz__c,
                        Amount__c,
                        Amount_Num__c,
                        Name,
                        Bank_Account__c,
                        Currency__c,
                        Discount__c,
                        Rate__c,
                        Clinic_Num__c,
                        Agency_Num__c,
                        Agency_Before_Discount__c,
                        Amount_Before_Discount__c,
                        Clinic_Before_Discount__c,
                        Cost_Escrow_Before_Discount__c,
                        Cost_Expenses_Before_Discount__c,
                        Cost_SP_1647_Before_Discount__c,
                        Cost_SP_1650_Before_Discount__c,
                        Tammuz_Before_Discount__c,
                        Tammuz_Brazil_Before_Discount__c,
                        Tammuz_USD__c,
                        Financial_Log__r.Program__c
                FROM Payment_Request__c
                WHERE Financial_Log__c = :logId AND Payment_Status__c IN ('Sent for Approval', 'Sent Request', 'Paid')
                ORDER BY Sent_for_Approval__c ASC
        ];
        Integer counter = 0;
        CustomerWrapper wrapper = retrieveAllCustomerPayments(logId);

        for (Payment_Request__c payment : allPayments) {
            Boolean showAmount = false;
            Boolean hasDiscount = false;
            TableRow currentRow = new TableRow();
            currentRow.nameRecord = payment.Name;
            currentRow.datePayment = payment.Sent_for_Approval__c;
            currentRow.bankAccount = payment.Bank_Account__c;
            if (payment.Discount__c != null && payment.Discount__c != 0) {
                hasDiscount = true;
            }
            if (payment.Currency__c == 'USD' || payment.Currency__c == null) {
                currentRow.isUSD = true;
            } else {
                currentRow.symbolCur = SYMBOL_CURRENCY.get(payment.Currency__c);
                currentRow.isEuro = true;
                //showAmount = (payment.Clinic_Num__c != null && payment.Agency_Num__c != null) || (payment.Agency_Before_Discount__c != null && payment.Clinic_Before_Discount__c != null) ? true : false;
            }
            showAmount = (HIDE_AMOUNT_COUNTRIES.contains(payment.Financial_Log__r.Program__c)) ? false : true;
            if (!showAmount) {
                for (String fieldName : PAYMENT_FIELDS_USD) {
                    if (payment.get(fieldName) != null) {
                        TableRow newRow = currentRow.duplicate();
                        if (PAYMENT_FIELDS_EUR.contains(fieldName)) {
                            newRow.isEuro = (currentRow.isEuro == true) ? true : false;
                            newRow.isUSD = !newRow.isEuro;
                        } else {
                            newRow.isEuro = false;
                            newRow.isUSD = true;
                        }
                        addCorrectAmount(newRow, (Decimal) payment.get(fieldName), payment.Rate__c);
                        if(fieldName == 'Tammuz_Before_Discount__c'){
                            newRow.isEuro = true;
                            newRow.amountToDisplayUSD = payment.Tammuz_USD__c;
                            newRow.amountToDisplay = payment.Tammuz_Before_Discount__c;
                            newRow.symbolCur = SYMBOL_CURRENCY.get('ILS');
                        }
                        if (newRow.amountToDisplayUSD != null && newRow.amountToDisplayUSD != 0) {
                            String valueToShow = PAYMENT_LABELS_USD.get(fieldName) != null ? PAYMENT_LABELS_USD.get(fieldName) : fieldName;
                            newRow.bankAccount = fieldMap.get(valueToShow).getDescribe().getLabel();
                            newRow.nrRow = ++counter;

                            tableRows.add(newRow);
                            if (hasDiscount) {
                                tableRows.add(createDiscountRow(newRow, ++counter, payment.Discount__c));
                            }

                        }

                    }
                }
            } else{
                currentRow.nrRow = ++counter;
                Decimal currentAmount = currentRow.isEuro ? payment.Amount_Num__c : payment.Amount__c;
                addCorrectAmount(currentRow, currentAmount, payment.Rate__c);
                tableRows.add(currentRow);
                if (hasDiscount && (currentRow.amountToDisplay != null || currentRow.amountToDisplayUSD != null)) {
                    tableRows.add(createDiscountRow(currentRow, ++counter, payment.Discount__c));
                }
            }

            if (wrapper.parentIdToChild.get(payment.Id) != null) {
                List<TableRow> customerPayments = wrapper.parentIdToChild.get(payment.Id);
                for (TableRow paymentCustomerRow : customerPayments) {
                    paymentCustomerRow.nrRow = ++counter;
                    tableRows.add(paymentCustomerRow);
                }
            }

        }

        if (!wrapper.orphanChildren.isEmpty()) {
            for (TableRow row : wrapper.orphanChildren) {
                row.nrRow = ++counter;
            }
            tableRows.addAll(wrapper.orphanChildren);
        }

        //tableRows.addAll(retrieveAllCustomerPayments(logId, counter));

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
            if (row.amountToDisplayUSD != null || row.amountToDisplay != null) {
                addCorrectBalance(row, tableRows);

                if (row.nameRecord != null && !row.nameRecord.contains('Bank Fee')) {
                    if (!row.isPositive) {
                        if (row.amountToDisplayUSD != null) {
                            sumCharges += row.amountToDisplayUSD;
                        }

                    } else {
                        if (row.amountToDisplayUSD != null) {
                            paidSum += row.amountToDisplayUSD;
                        }
                    }
                } else {
                    bankFees += row.amountToDisplayUSD;
                }
            }
            lastBalance = row.balance;
        }
        this.totalCurrentBalance = paidSum - bankFees - sumCharges;
        this.paidSum = paidSum;
        this.bankFeesSum = bankFees;
        this.programChargesSum = sumCharges;
        this.accountStatementRows = tableRows;
        this.getAllPendingPayments(logId);
    }

    private static TableRow createDiscountRow(TableRow row, Integer counter, Decimal discount) {
        TableRow duplicate = row.duplicate();
        duplicate.isDiscount = true;
        duplicate.isPositive = true;
        duplicate.nameRecord = 'Discount - ' + row.nameRecord;
        duplicate.nrRow = counter;
        if (duplicate.isEuro) {
            duplicate.amountToDisplay = duplicate.amountToDisplay * discount / 100;
            duplicate.amountToDisplayUSD = duplicate.amountToDisplayUSD * discount / 100;
        } else {
            duplicate.amountToDisplayUSD = duplicate.amountToDisplayUSD * discount / 100;
        }
        return duplicate;
    }
    private void getAllPendingPayments(Id logId) {
        List<Payment_Request__c> allPendingPayments = new List<Payment_Request__c>();
        allPendingPayments = [
                SELECT Id,
                        Financial_Log__c,
                        Payment_Status__c,
                        Sent_for_Approval__c,
                        Amount__c
                FROM Payment_Request__c
                WHERE Financial_Log__c = :logId AND Payment_Status__c IN ('Pending')
                ORDER BY Sent_for_Approval__c DESC
        ];
        Decimal pendingSum = 0;
        for (Payment_Request__c pendingRequest : allPendingPayments) {
            if (pendingRequest.Amount__c != null) {
                pendingSum += pendingRequest.Amount__c;
            }
        }
        this.pendingSum = pendingSum;
    }

    private static void addCorrectBalance(TableRow currentRow, List<TableRow> tableRows) {
        Decimal currentValue = (currentRow.amountToDisplayUSD != null) ? currentRow.amountToDisplayUSD : currentRow.amountToDisplay;
        Decimal correctBalance = (currentRow.isPositive) ? currentValue : (-1) * currentValue;
        if (currentRow.nrRow == 1) {
            currentRow.balance = correctBalance;
        } else {
            currentRow.balance = tableRows[currentRow.nrRow - 2].balance + correctBalance;
        }
    }
    private static CustomerWrapper retrieveAllCustomerPayments(Id logId) {
        CustomerWrapper wrapper = new CustomerWrapper();
        List<TableRow> tableRows = new List<FinancialLogController.TableRow>();
        List<Customer_Payment__c> allCustomerPayments = new List<Customer_Payment__c>();
        List<TableRow> withoutParent = new List<TableRow>();
        Map<String, List<TableRow>> parentIdToChild = new Map<String, List<TableRow>>();
        allCustomerPayments = [
                SELECT Id,
                        Financial_Log__c,
                        Name,
                        Payment_Date__c,
                        Bank_Account__c,
                        Bank_Account__r.Name,
                        Amount_Num__c,
                        Amount__c, Payment_Request__c, Currency__c
                FROM Customer_Payment__c
                WHERE Financial_Log__c = :logId /*AND Payment_Request__c != NULL*/
                ORDER BY Payment_Date__c ASC
        ];
        for (Customer_Payment__c customerPayment : allCustomerPayments) {
            TableRow currentRow = new TableRow();
            currentRow.nameRecord = customerPayment.Name;
            currentRow.datePayment = customerPayment.Payment_Date__c;
            currentRow.bankAccount = (customerPayment.Bank_Account__c != null) ? customerPayment.Bank_Account__r.Name : null;
            //currentRow.nrRow = ++count;
            currentRow.amountToDisplay = customerPayment.Amount_Num__c;
            currentRow.amountToDisplayUSD = customerPayment.Amount__c;
            currentRow.isPositive = true;
            if (customerPayment.Currency__c == 'USD' || customerPayment.Currency__c == null) {
                currentRow.isUSD = true;
            } else {
                currentRow.symbolCur = SYMBOL_CURRENCY.get(customerPayment.Currency__c);
                currentRow.isEuro = true;
            }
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
    private static void addCorrectAmount(TableRow row, Decimal amount, Decimal rate) {
        if (row.isUSD) {
            row.amountToDisplayUSD = amount;
        } else {
            row.amountToDisplay = amount;
            if (rate != null && rate != 0) {
                row.amountToDisplayUSD = amount / rate;
            }

        }
    }

    public static Attachment generateVFasPdf(Payment_Request__c record, Integer currentCounter) {

        List<String> params = new List<String>{
                URL.getSalesforceBaseUrl().toExternalForm(), 'c__FinancialLogTemplate', record.Id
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
        att.Name = String.format(PDF_NAME, new List<String>{
                String.valueOf(currentCounter)
        });
        //record.PDFLogNumber__c = currentCounter;
        att.IsPrivate = false;
        att.ParentId = record.Financial_Log__c;
        att.Description = String.format(PDF_DESCRIPTION, new List<String>{
                record.Name
        });


        return att;
    }

    public class CustomerWrapper {
        public List<TableRow> allRows;
        public Map<String, List<TableRow>> parentIdToChild;
        public List<TableRow> orphanChildren;
    }

    public class TableRow {
        public String nameRecord { get; set; }
        public Date datePayment { get; set; }
        public String bankAccount { get; set; }
        public String symbolCur { get; set; }
        public Boolean isDiscount { get; set; }
        public Boolean isPositive { get; set; }
        public Boolean isEuro { get; set; }
        public Boolean isUSD { get; set; }
        public Decimal amountToDisplay { get; set; }
        public Decimal amountToDisplayUSD { get; set; }
        public Decimal balance { get; set; }
        public Integer nrRow { get; set; }

        public TableRow() {
            this.isUSD = false;
            this.isEuro = false;
            this.isDiscount = false;
            this.isPositive = false;
        }

        public TableRow duplicate() {
            TableRow row = this;
            TableRow currentRow = new TableRow();
            currentRow.amountToDisplay = row.amountToDisplay;
            currentRow.isUSD = row.isUSD;
            currentRow.isEuro = row.isEuro;
            currentRow.isDiscount = row.isDiscount;
            currentRow.bankAccount = row.bankAccount;
            currentRow.datePayment = row.datePayment;
            currentRow.nameRecord = row.nameRecord;
            currentRow.symbolCur = row.symbolCur;
            currentRow.amountToDisplayUSD = row.amountToDisplayUSD;
            return currentRow;
        }
    }
}