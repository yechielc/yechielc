trigger Payment_RequestZedRoll on Payment_Request__c (after insert,after update,after delete,after undelete) {

    if(PaymentRequestTriggerController.InPDFGeneration == true) return;

   // ITmyWay_ZR.Queue.checkChanges((List <sobject>)Trigger.new, (Map <Id,sobject>)Trigger.oldmap, Trigger.isInsert||Trigger.isUndelete,Trigger.isDelete);

    if(Trigger.isAfter && Trigger.isInsert){
        PaymentRequestTriggerController.triggerIsAfterInsert(Trigger.newMap);
    }
    if(Trigger.isAfter && Trigger.isUpdate){
        PaymentRequestTriggerController.triggerIsAfterUpdate(Trigger.newMap,Trigger.oldMap);
    }
}