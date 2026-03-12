trigger FinancialLogTrigger on Financial_Log__c (after update) {

    if(Trigger.isAfter && Trigger.isUpdate){
        FinancialLogTriggerController.triggerIsAfterUpdate(Trigger.newMap,Trigger.oldMap);
    }
}