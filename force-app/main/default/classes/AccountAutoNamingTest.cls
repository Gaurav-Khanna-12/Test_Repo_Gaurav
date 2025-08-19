/*********************************************************************************************************************************************
* @Name         AccountAutoNamingTest
* @Author       Daniel Reyes
* @Date         10/12/2024
* @Description  This test class verifies the functionality of the AccountAutoNaming trigger, ensuring that the npo02__SYSTEM_CUSTOM_NAMING__c 
				field is cleared for accounts with the 'Family' record type during updates, while other record types remain unaffected.
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       10/12/2024         Initial Creation   
*********************************************************************************************************************************************/

@isTest
public class AccountAutoNamingTest {
    @isTest
    static void testAccountAutoNaming() {
        // Fetch an existing Family RecordType
        RecordType familyRecordType = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'Family' LIMIT 1];

        // Create a test Account with the Family RecordType and a non-blank SYSTEM_CUSTOM_NAMING field
        Account testAccount = new Account(
            Name = 'Test Family Account',
            RecordTypeId = familyRecordType.Id,
            npo02__SYSTEM_CUSTOM_NAMING__c = 'Custom Naming'
        );
        insert testAccount;

        // Update the Account to trigger the logic
        testAccount.Name = 'Updated Family Account';
        update testAccount;

        // Verify that the SYSTEM_CUSTOM_NAMING field was cleared
        Account updatedAccount = [SELECT npo02__SYSTEM_CUSTOM_NAMING__c FROM Account WHERE Id = :testAccount.Id];
        System.assertEquals(null, updatedAccount.npo02__SYSTEM_CUSTOM_NAMING__c, 'SYSTEM_CUSTOM_NAMING should be null');
    }

    @isTest
    static void testNoActionForOtherRecordType() {
        // Fetch an existing non-Family RecordType
        RecordType otherRecordType = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'School' LIMIT 1];

        // Create a test Account with a different RecordType
        Account testAccount = new Account(
            Name = 'Test Corporate Account',
            RecordTypeId = otherRecordType.Id,
            npo02__SYSTEM_CUSTOM_NAMING__c = 'Custom Naming'
        );
        insert testAccount;

        // Update the Account to trigger the logic
        testAccount.Name = 'Updated Corporate Account';
        update testAccount;

        // Verify that SYSTEM_CUSTOM_NAMING field was not cleared
        Account updatedAccount = [SELECT npo02__SYSTEM_CUSTOM_NAMING__c FROM Account WHERE Id = :testAccount.Id];
        System.assertNotEquals(null, updatedAccount.npo02__SYSTEM_CUSTOM_NAMING__c, 'SYSTEM_CUSTOM_NAMING should not be null for non-Family RecordTypes');
    }

    @isTest
    static void testTriggerWithNoSystemCustomNaming() {
        // Fetch an existing Family RecordType
        RecordType familyRecordType = [SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = 'Family' LIMIT 1];

        // Create a test Account with the Family RecordType but blank SYSTEM_CUSTOM_NAMING field
        Account testAccount = new Account(
            Name = 'Test Family Account',
            RecordTypeId = familyRecordType.Id
        );
        insert testAccount;

        // Update the Account to trigger the logic
        testAccount.Name = 'Updated Family Account';
        update testAccount;

        // Verify that the SYSTEM_CUSTOM_NAMING field remains null
        Account updatedAccount = [SELECT npo02__SYSTEM_CUSTOM_NAMING__c FROM Account WHERE Id = :testAccount.Id];
        System.assertEquals(null, updatedAccount.npo02__SYSTEM_CUSTOM_NAMING__c, 'SYSTEM_CUSTOM_NAMING should remain null if it was initially null');
    }
}