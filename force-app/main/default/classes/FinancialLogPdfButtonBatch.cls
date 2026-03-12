public without sharing class FinancialLogPdfButtonBatch implements Database.Batchable<sObject>, Database.AllowsCallouts {
    private Set<Id> logIds;
    public FinancialLogPdfButtonBatch(Set<Id> currentIDs){
        this.logIds = currentIDs;
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {
        String queryString = 'SELECT ID FROM Financial_Log__c WHERE Id IN:logIds';
        return Database.getQueryLocator(queryString);
    }

    public void execute(Database.BatchableContext bc, List<Financial_Log__c> scope) {

        List<Attachment> currentAttachments = new List<Attachment>();
        Set<String> namesAttachs = new Set<String>();
        Map<String, String> mapIdToName = new Map<String, String>();
        for (Financial_Log__c log : scope) {
            Attachment attach = FinancialLogPdfButtonController.generateVFasPdf(log.Id);
            mapIdToName.put(attach.ParentId + attach.Name, attach.Name);
            namesAttachs.add(attach.Name);
            currentAttachments.add(attach);
        }
        List<Attachment> attachToBeDeleted = [SELECT Id, Name, ParentId FROM Attachment WHERE Name IN :namesAttachs AND ParentId IN :scope];
        List<Attachment> deletedAtt = new List<Attachment>();

        for (Attachment att : attachToBeDeleted) {
            if (mapIdToName.get(att.ParentId + att.Name) != null) {
                deletedAtt.add(att);
            }
        }
        if (deletedAtt != null && !deletedAtt.isEmpty()) {
            delete deletedAtt;
        }

        insert currentAttachments;

    }
    @AuraEnabled
    public static void createPdfForLog(String recordId){
        Database.executeBatch(new FinancialLogPdfButtonBatch(new Set<Id>{recordId}),5);
    }
    @AuraEnabled
    public static Boolean checkIfRunningJobs(String recordId){
		List <AsyncApexJob> runningJobs = [SELECT Id, Status FROM AsyncApexJob WHERE JobType = 'BatchApex' AND ApexClass.Name = 'FinancialLogPdfButtonBatch' and Status!='Completed' and Status!='Failed' and Status!='Aborted'];
    	return runningJobs.size()>0?true:false;
    }
    public void finish(Database.BatchableContext bc) {
    }
}