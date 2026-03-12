public with sharing class PaymentRequestTriggerController {
    public static Boolean InPDFGeneration = false;
    public static void triggerIsAfterInsert(Map<Id, Payment_Request__c> newMap) {
        //Set<Id> listPaymentIds = new Set<Id>();
        Set<Id> listFinancialIds = new Set<Id>();
        for (Payment_Request__c payment : newMap.values()) {
            Payment_Request__c newObj = newMap.get(payment.Id);
            if (newObj.Send_Request_Type__c == 'Immediately') {
                //listPaymentIds.add(payment.Id);
                listFinancialIds.add(payment.Financial_Log__c);
            }
        }

        listFinancialIds.addAll(createPdfonFinancialLog(newMap));
        if (!listFinancialIds.isEmpty()) {
            //Database.executeBatch(new FinancialPdfGeneratorBatch(listPaymentIds), 5);
            Database.executeBatch(new FinancialLogPdfButtonBatch(listFinancialIds), 5);
        }
    }
    public static void triggerIsAfterUpdate(Map<Id, Payment_Request__c> newMap, Map<Id, Payment_Request__c> oldMap) {
        //Set<Id> listPaymentIds = new Set<Id>();
        Set<Id> listFinancialIds = new Set<Id>();
        for (Payment_Request__c payment : newMap.values()) {
            Payment_Request__c newObj = newMap.get(payment.Id);
            Payment_Request__c oldObj = oldMap.get(payment.Id);
            if (newObj.Payment_Status__c == 'Sent for Approval' && oldObj.Payment_Status__c != 'Sent for Approval' && newObj.Related_Payment_Plan__c == null) {
                if (newObj.Send_Request_Type__c != 'Immediately' || (newObj.Send_Request_Type__c == 'Immediately' && newObj.PDFLogNumber__c == null)) {
                    //listPaymentIds.add(payment.Id);
                    listFinancialIds.add(payment.Financial_Log__c);
                }

            }
            if (newObj.Financial_Log__c == oldObj.Financial_Log__c && oldObj.Financial_Log__c != null && newObj.Payment_Status__c == 'Sent for Approval' && newObj.Related_Payment_Plan__c == null) {
                List<Schema.FieldSetMember> fieldSetMemberList = readFieldSet('Amounts_Fields', 'Payment_Request__c');
                for (Schema.FieldSetMember fieldSetMemberObj : fieldSetMemberList) {
                    if (newObj.get(fieldSetMemberObj.getFieldPath()) != oldObj.get(fieldSetMemberObj.getFieldPath())) {
                        //listPaymentIds.add(newObj.Id);
                        listFinancialIds.add(payment.Financial_Log__c);
                    }
                }
            }

        }

        listFinancialIds.addAll(createPdfonFinancialLog(newMap));
        if (!listFinancialIds.isEmpty()) {
            Database.executeBatch(new FinancialLogPdfButtonBatch(listFinancialIds), 5);
        }
    }
    public static Set<Id> createPdfonFinancialLog(Map<Id, Payment_Request__c> newMap){
        Set<Id> listFinancialIds = new Set<Id>();
        List<PDF_Create_PDF__c> pdfSettings = PDF_Create_PDF__c.getall().values();
        for (Payment_Request__c payment : newMap.values()) {
            Payment_Request__c newObj = newMap.get(payment.Id);
            for(PDF_Create_PDF__c pdfSetting: pdfSettings){
                if(pdfSetting.Payment_status__c == newObj.Payment_Status__c){
                    listFinancialIds.add(newObj.Financial_Log__c);
                    break;
                }
            }
        }
        return listFinancialIds;
      /*  if (!listFinancialIds.isEmpty()) {
            Database.executeBatch(new FinancialLogPdfButtonBatch(listFinancialIds), 5);
        }*/
    }
    public static List<Schema.FieldSetMember> readFieldSet(String fieldSetName, String ObjectName) {
        Map<String, Schema.SObjectType> GlobalDescribeMap = Schema.getGlobalDescribe();
        Schema.SObjectType SObjectTypeObj = GlobalDescribeMap.get(ObjectName);
        Schema.DescribeSObjectResult DescribeSObjectResultObj = SObjectTypeObj.getDescribe();

        Schema.FieldSet fieldSetObj = DescribeSObjectResultObj.FieldSets.getMap().get(fieldSetName);

        return fieldSetObj.getFields();
    }
}