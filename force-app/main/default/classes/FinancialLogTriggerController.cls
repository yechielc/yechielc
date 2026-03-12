public with sharing class FinancialLogTriggerController {
    public static void triggerIsAfterUpdate(Map<Id, Financial_Log__c> newMap, Map<Id, Financial_Log__c> oldMap) {
        Set<Id> listIds = new Set<Id>();

        for (Financial_Log__c log : newMap.values()) {
            Financial_Log__c newObj = newMap.get(log.Id);
            Financial_Log__c oldObj = oldMap.get(log.Id);

            List<Schema.FieldSetMember> fieldSetMemberList = readFieldSet('PDF', 'Financial_Log__c');
            for (Schema.FieldSetMember fieldSetMemberObj : fieldSetMemberList) {
                if (newObj.get(fieldSetMemberObj.getFieldPath()) != oldObj.get(fieldSetMemberObj.getFieldPath())) {
                    listIds.add(newObj.Id);
                }
            }

        }
        if (!listIds.isEmpty()) {
           /* List<Payment_Request__c> paymentRequests = [SELECT Id,Related_Payment_Plan__c  FROM Payment_Request__c WHERE Financial_Log__c IN :listIds AND Payment_Status__c ='Sent for Approval' AND Related_Payment_Plan__c = NULL];
            if (paymentRequests != null && !paymentRequests.isEmpty()) {
                Map<Id, Payment_Request__c> mapIdToRecord = new Map<Id, Payment_Request__c>(paymentRequests);*/
                Database.executeBatch(new FinancialLogPdfButtonBatch(listIds), 5);
            //}

        }

    }

    public static List<Schema.FieldSetMember> readFieldSet(String fieldSetName, String ObjectName) {
        Map<String, Schema.SObjectType> GlobalDescribeMap = Schema.getGlobalDescribe();
        Schema.SObjectType SObjectTypeObj = GlobalDescribeMap.get(ObjectName);
        Schema.DescribeSObjectResult DescribeSObjectResultObj = SObjectTypeObj.getDescribe();
        Schema.FieldSet fieldSetObj = DescribeSObjectResultObj.FieldSets.getMap().get(fieldSetName);
        return fieldSetObj.getFields();
    }
}