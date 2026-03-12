@isTest(seealldata=true)
public class Customer_PaymentZedRollTest{
static testMethod void tes(){
update [select id from Customer_Payment__c limit 1];
}
}