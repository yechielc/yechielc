@IsTest
private class FinancialLogControllerTest {
    @TestSetup
    private static void createData() {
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
        newPayments.add(new Payment_Request__c(Name = 'Plan1', Rate__c = 1, Financial_Log__c = log.Id,Cost_Escrow_Before_Discount__c = 8, Payment_Status__c = 'Pending', Amount__c = 10, Amount_Before_Discount__c = 10, Payment_Type__c = 'Contract Payment',Currency__c = 'USD'));
        newPayments.add(new Payment_Request__c(Name = 'Plan2', Rate__c = 1, Financial_Log__c = log.Id, Payment_Status__c = 'Sent for Approval', Amount__c = 13, Amount_Before_Discount__c = 10, Payment_Type__c = 'Contract Payment', Discount__c = 5, Currency__c = 'USD',Cost_Escrow_Before_Discount__c =14,Cost_Expenses_Before_Discount__c = 15,PDFLogNumber__c = 1));
        newPayments.add(new Payment_Request__c(Name = 'Plan3', Rate__c = 1, Financial_Log__c = log.Id, Payment_Status__c = 'Sent for Approval', Amount__c = 15, Clinic__c = 10, Amount_Before_Discount__c = 10, Payment_Type__c = 'Contract Payment', Discount__c = 3, Currency__c = 'EUR',Cost_Escrow_Before_Discount__c =14,Cost_Expenses_Before_Discount__c = 15,PDFLogNumber__c = 2));
        insert newPayments;
    }

    @IsTest
    private static void testUpdatePdfFieldSet() {
        Financial_Log__c log = [SELECT Id,Account_Balance__c,Payment_Requests_Sent__c  FROM Financial_Log__c LIMIT 1];
        log.Payment_Requests_Sent__c  = 10;
        Test.startTest();
        update log;
        Test.stopTest();
    }

    @IsTest
    private static void testGenerateVFasPdf() {
        Payment_Request__c pr = [SELECT Id, Financial_Log__c, Name  FROM Payment_Request__c LIMIT 1];
        Test.startTest();
        FinancialLogController.generateVFasPdf(pr, 1);
        Test.stopTest();
    }



}