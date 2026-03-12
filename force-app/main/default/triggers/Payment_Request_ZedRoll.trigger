trigger Payment_Request_ZedRoll on Payment_Request__c (after insert,after update,after delete,after undelete) {

   // if(PaymentRequestTriggerController.InPDFGeneration == true) return;

    ITmyWay_ZR.Queue.checkChanges((List <sobject>)Trigger.new, (Map <Id,sobject>)Trigger.oldmap, Trigger.isInsert||Trigger.isUndelete,Trigger.isDelete);

}