@isTest(seealldata=true)
public class Payment_RequestZedRollTest{
static testMethod void tes(){
update [select id from Payment_Request__c limit 1];
}
}