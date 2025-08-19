/*********************************************************************************************************************************************
* @Name         AccountPrimaryContactTriggerTest
* @Author       Daniel Reyes
* @Date         26/5/2025
* @Description  This trigger test checks if the Primary Contact on the Account has changed, if it has, sets the 
*               Contact.Check_Marketing_Preference__c = true.
* 
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       26/5/2025          Initial Creation   
*********************************************************************************************************************************************/

@IsTest
private class AccountPrimaryContactTriggerTest {
    
    @IsTest static void testInsertSetsContactFlag() {
        // 1) Create a "holding" Account and Contact
        Account holder = new Account(Name='Holder');
        insert holder;
        Contact c = new Contact(
            FirstName = 'Ada',
            LastName  = 'Lovelace',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Family_Member').getRecordTypeId(),
            AccountId = holder.Id
        );
        insert c;
        
        // 2) Insert a NEW Account with that Contact as the one-to-one lookup
        Account a2 = new Account(
            Name = 'NewAccount',
            npe01__One2OneContact__c = c.Id
        );
        insert a2;
        
        // 3) Re-query and assert the Contact’s flag was set
        c = [SELECT Check_Marketing_Preference__c
               FROM Contact
              WHERE Id = :c.Id];
        System.assert(
            c.Check_Marketing_Preference__c,
            'Contact.Check_Marketing_Preference__c should be true after insert'
        );
    }
    
    @IsTest static void testUpdateSetsContactFlag() {
        // 1) Base Account + two Contacts
        Account base = new Account(Name='Base');
        insert base;
        Contact c1 = new Contact(
            FirstName = 'Ada C1',
            LastName  = 'Lovelace',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Family_Member').getRecordTypeId(),
            AccountId=base.Id
        );

        Contact c2 = new Contact(
            FirstName = 'Ada C2',
            LastName  = 'Lovelace',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Family_Member').getRecordTypeId(),
            AccountId=base.Id
        );
        insert new List<Contact>{c1, c2};
        
        // 2) Create another Account with no lookup initially
        Account a2 = new Account(Name='Acc2');
        insert a2;
        
        // 3) Update to set c1 → should set flag on c1
        a2.npe01__One2OneContact__c = c1.Id;
        update a2;
        c1 = [SELECT Check_Marketing_Preference__c FROM Contact WHERE Id = :c1.Id];
        System.assert(
            c1.Check_Marketing_Preference__c,
            'Flag should be true on c1 when first set'
        );
        
        // 4) Update to switch to c2 → should set flag on c2 as well
        a2.npe01__One2OneContact__c = c2.Id;
        update a2;
        c2 = [SELECT Check_Marketing_Preference__c FROM Contact WHERE Id = :c2.Id];
        System.assert(
            c2.Check_Marketing_Preference__c,
            'Flag should be true on c2 when changed'
        );
    }
}