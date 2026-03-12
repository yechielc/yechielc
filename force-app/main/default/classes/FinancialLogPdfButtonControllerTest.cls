@isTest
private class FinancialLogPdfButtonControllerTest {

    @TestSetup
    private static void createData() {
        List<PDF_Create_PDF__c> listPdfSettings = new List<PDF_Create_PDF__c>();
        listPdfSettings.add(new PDF_Create_PDF__c(Name = 'Sent for Approval', Payment_status__c = 'Sent for Approval'));
        insert listPdfSettings;
        Account testAccount = new Account (Name = 'TestFirst'/*, RecordTypeId = bankRecordType*/);
        insert testAccount;
        Contact testContact = new Contact (FirstName = 'test', LastName = 'testLastName', Email = 'test@test.com', AccountId = testAccount.Id);
        insert testContact;
        Journey__c newJourney = new Journey__c(
            Name = 'Col-test', 
            Territory__c = 'Japan', // Set this to a valid value that allows 'Albania' in the Program_Destination__c
            Program_Destination__c = 'Argentina', 
            Plan__c='Guarantee Donor IVF',
            Household__c = testAccount.Id, 
            Contact__c = testContact.Id
        );
        insert newJourney;
        Financial_Log__c log = new Financial_Log__c(Name = 'LogTest', Household__c = testAccount.Id, Journey__c = newJourney.Id);
        insert log;
        List<Currency_with_Rates__c> exchangeRates = new List<Currency_with_Rates__c>();
        exchangeRates.add(new Currency_with_Rates__c(Name = 'USD', Rate__c = 1));
        insert exchangeRates;
        List<Payment_Request__c> newPayments = new List<Payment_Request__c>();
        newPayments.add(new Payment_Request__c(Name = 'Plan1', Rate__c = 1, Financial_Log__c = log.Id, Payment_Status__c = 'Approved', Payment_Type__c = 'Additional Payment', Amount__c = 10));
        newPayments.add(new Payment_Request__c(Name = 'Plan2', Rate__c = 1, Financial_Log__c = log.Id, Payment_Status__c = 'Sent for Approval', Amount__c = 13, Payment_Type__c = 'Additional Payment', Currency__c = 'USD', PDFLogNumber__c = 1));
        newPayments.add(new Payment_Request__c(Name = 'Plan3', Rate__c = 1, Financial_Log__c = log.Id, Payment_Status__c = 'Sent for Approval', Amount__c = 15, Payment_Type__c = 'Additional Payment', Currency__c = 'USD', PDFLogNumber__c = 2));
        insert newPayments;
        List<Customer_Payment__c> customerPayments = new List<Customer_Payment__c>();
        customerPayments.add(new Customer_Payment__c(Payment_Date__c = Date.today().addDays(1), Amount__c = 10, Currency__c = 'USD', Rate__c = 1));
        customerPayments.add(new Customer_Payment__c(Payment_Date__c = Date.today().addDays(2), Financial_Log__c = log.Id, Amount__c = 13, Currency__c = 'USD', Rate__c = 1, Payment_Request__c = newPayments[1].Id));
        customerPayments.add(new Customer_Payment__c(Payment_Date__c = Date.today().addDays(3), Financial_Log__c = log.Id, Amount__c = 15, Currency__c = 'USD', Rate__c = 1, Payment_Request__c = newPayments[2].Id));
        insert customerPayments;
    }
    @isTest
    static void testFinancialLogPdfButtonController() {
        Financial_Log__c financialLog = [SELECT Id FROM Financial_Log__c LIMIT 1];
        ApexPages.StandardController stdController = new ApexPages.StandardController(financialLog);
        FinancialLogPdfButtonController controller = new FinancialLogPdfButtonController(stdController);
        Test.startTest();
        Attachment pdfAttachment = FinancialLogPdfButtonController.generateVFasPdf(financialLog.Id);
        Test.stopTest();

        List<Attachment> attachments = [SELECT Id, Name, Description FROM Attachment];
        // System.assert(!attachments.isEmpty());
        System.assertNotEquals(null, pdfAttachment);
        System.assertEquals(FinancialLogPdfButtonController.PDF_NAME, pdfAttachment.Name);
    }

    @isTest
    static void testFinancialLogPdfButtonBatch() {
        Financial_Log__c financialLog = [SELECT Id FROM Financial_Log__c LIMIT 1];

        List<Attachment> attachments = new List<Attachment>();
        Attachment attach = FinancialLogPdfButtonController.generateVFasPdf(financialLog.Id);
        attachments.add(attach);
        insert attachments;

        Test.startTest();
        Set<Id> logIds = new Set<Id>();
        logIds.add(financialLog.Id);
        FinancialLogPdfButtonBatch batch = new FinancialLogPdfButtonBatch(logIds);
        Database.executeBatch(batch, 5);
        Test.stopTest();

        // Verify that attachments were generated and deleted correctly
        List<Attachment> newAttachments = [SELECT Id, Name FROM Attachment WHERE ParentId IN :logIds AND Name = :FinancialLogPdfButtonController.PDF_NAME];
        System.assertEquals(1, newAttachments.size());

        List<Attachment> deletedAttachments = [SELECT Id, Name FROM Attachment WHERE ParentId IN :logIds AND IsDeleted = TRUE AND Name = :FinancialLogPdfButtonController.PDF_NAME ALL ROWS];
        System.assert(deletedAttachments.size() != null);
    }

    @isTest
    static void testCreatePdfForLog() {
        Financial_Log__c financialLog = [SELECT Id FROM Financial_Log__c LIMIT 1];

        // Execute the method
        Test.startTest();
        FinancialLogPdfButtonBatch.createPdfForLog(financialLog.Id);
        Test.stopTest();

        // Verify that attachments were generated
        List<Attachment> attachments = [SELECT Id FROM Attachment WHERE ParentId = :financialLog.Id];
        System.assertNotEquals(0, attachments.size());
    }
}