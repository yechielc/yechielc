@isTest(seealldata=true)
public class Party_Payment_3rdZedRollTest{
static testMethod void tes(){
update [select id from Party_Payment_3rd__c limit 1];
}
}