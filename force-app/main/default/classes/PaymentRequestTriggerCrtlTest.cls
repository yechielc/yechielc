@IsTest
private class PaymentRequestTriggerCrtlTest {
    @TestSetup
    private static void createData() {
        List<PDF_Create_PDF__c> listPdfSettings = new List<PDF_Create_PDF__c>();
        listPdfSettings.add(new PDF_Create_PDF__c(Name='Sent for Approval',Payment_status__c='Sent for Approval'));
        insert listPdfSettings;
        Account testAccount = new Account (Name = 'TestFirst');
        insert testAccount;
        Contact testContact = new Contact (FirstName = 'test', LastName = 'testLastName', Email = 'test@test.com', AccountId = testAccount.Id);
        insert testContact;
        Journey__c newJourney = new Journey__c(Name = 'Col-test', Program_Destination__c = 'Colombia', Household__c = testAccount.Id, Contact__c = testContact.Id);
        insert newJourney;
        Financial_Log__c log = new Financial_Log__c(Name = 'LogTest', Household__c = testAccount.Id, Journey__c = newJourney.Id);
        insert log;
        List<Currency_with_Rates__c> exchangeRates = new List<Currency_with_Rates__c>();
        exchangeRates.add(new Currency_with_Rates__c(Name = 'USD', Rate__c = 1));
        exchangeRates.add(new Currency_with_Rates__c(Name = 'EUR', Rate__c = 1.3));
        exchangeRates.add(new Currency_with_Rates__c(Name = 'ILS', Rate__c = 2.5));
        insert exchangeRates;
        List<Payment_Request__c> newPayments = new List<Payment_Request__c>();
        newPayments.add(new Payment_Request__c(Name = 'Plan1', Rate__c = 1, Financial_Log__c = log.Id,Cost_Escrow_Before_Discount__c = 8, Payment_Status__c = 'Pending', Amount__c = 10, Amount_Before_Discount__c = 10, Payment_Type__c = 'Contract Payment'));
        newPayments.add(new Payment_Request__c(Name = 'Plan2', Rate__c = 1, Financial_Log__c = log.Id, Payment_Status__c = 'Sent for Approval', Amount__c = 13, Amount_Before_Discount__c = 10, Payment_Type__c = 'Contract Payment', Discount__c = 5, Currency__c = 'USD',Cost_Escrow_Before_Discount__c =14,Cost_Expenses_Before_Discount__c = 15,PDFLogNumber__c = 1));
        newPayments.add(new Payment_Request__c(Name = 'Plan3', Rate__c = 1, Financial_Log__c = log.Id, Payment_Status__c = 'Sent for Approval', Amount__c = 15, Clinic__c = 10, Amount_Before_Discount__c = 10, Payment_Type__c = 'Contract Payment', Discount__c = 3, Currency__c = 'EUR',Amount_Num__c = 14,Cost_Escrow_Before_Discount__c =14,Cost_Expenses_Before_Discount__c = 15,PDFLogNumber__c = 2));
        insert newPayments;
    }

    @IsTest
    private static void testInitiateTemplate() {
        PageReference pageRef = Page.FinancialLogTemplate;
        Test.setCurrentPage(pageRef);

        Payment_Request__c currentPayment = [SELECT Id, Payment_Status__c FROM Payment_Request__c WHERE Payment_Status__c = 'Sent for Approval' LIMIT 1];
        update currentPayment;
        pageRef.getParameters().put('Id', String.valueOf(currentPayment.Id));
        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(currentPayment);
        FinancialLogController testLog = new FinancialLogController(sc);
        Test.stopTest();
    }
    @IsTest
    private static void testShowDiscountsTemplate() {
        PageReference pageRef = Page.FinancialLogTemplate;
        Test.setCurrentPage(pageRef);

        Payment_Request__c currentPayment = [SELECT Id, Payment_Status__c FROM Payment_Request__c WHERE Payment_Status__c = 'Sent for Approval' LIMIT 1];
        currentPayment.Cost_Escrow_Before_Discount__c =14;
        currentPayment.Cost_Expenses_Before_Discount__c = 15;
        update currentPayment;
        pageRef.getParameters().put('Id', String.valueOf(currentPayment.Id));

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(currentPayment);
        FinancialLogController testLog = new FinancialLogController(sc);
        Test.stopTest();
    }
    @IsTest
    private static void testGeneratePDF() {
        Test.startTest();
        Payment_Request__c currentPayment = [SELECT Id, Payment_Status__c FROM Payment_Request__c WHERE Payment_Status__c = 'Sent for Approval' LIMIT 1];
        currentPayment.Cost_Escrow_Before_Discount__c =14;
        currentPayment.Cost_Expenses_Before_Discount__c = 15;
        update currentPayment;
        Test.stopTest();
        List<Attachment> attachments = [SELECT Id,Name, Description FROM Attachment];
        // System.assert(!attachments.isEmpty());
    }
    @IsTest
    private static void testImmediatePlan() {
        Financial_Log__c log = [SELECT Id FROM Financial_Log__c LIMIT 1];
        Payment_Request__c payment = new Payment_Request__c(Name = 'Plan5', Rate__c = 1, Financial_Log__c = log.Id,Cost_Escrow_Before_Discount__c = 8, Payment_Status__c = 'Pending', Amount__c = 10, Amount_Before_Discount__c = 10, Payment_Type__c = 'Additional Payment',Send_Request_Type__c ='Immediately');
        Test.startTest();
        List<Attachment> attachmentBefore = [SELECT Id,Name, Description FROM Attachment];
        insert payment;
        Test.stopTest();
        List<Attachment> attachments = [SELECT Id,Name, Description FROM Attachment];
        // System.assert(!attachments.isEmpty() && attachmentBefore.size() == attachments.size());
    }

}