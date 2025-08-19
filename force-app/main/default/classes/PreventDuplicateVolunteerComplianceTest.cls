/*********************************************************************************************************************************************
* @Name         PreventDuplicateVolunteerComplianceTest
* @Author       Daniel Reyes
* @Date         12/11/2024
* @Description  Tests the "PreventDuplicateVolunteerCompliance" Trigger
* 				
* 				1. Provides a test for detecting duplicate insertion.
* 				2. Provides a test for allowing unique insertion.
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes         12/11/2024       Initial Creation
*  1.1             Daniel Reyes         18/11/2024       Fix duplicate insertion test  
*********************************************************************************************************************************************/

@isTest
public class PreventDuplicateVolunteerComplianceTest {
    @testSetup
    static void setupTestData() {
        // Create Accounts.
        Account testAccount1 = new Account(Name = 'Test Account 1');
        insert new List<Account>{testAccount1}; 
        
        // Create sample data to be used in tests
        Contact testContact = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            AccountId = testAccount1.Id
        );
        insert testContact;

        Volunteer_Criteria__c testCriteria = new Volunteer_Criteria__c(
            Name = 'Sample Criteria',
            Criteria_Type__c = 'Online Learning',
            Criteria_Status__c = 'Active',
            Display_Order__c = 1            
        );
        insert testCriteria;

        // Insert a record to establish a duplicate combination
        Volunteer_Compliance__c existingRecord = new Volunteer_Compliance__c(
            Volunteer_Criteria__c = testCriteria.Id,
            Volunteer_Name__c = testContact.Id
        );
        insert existingRecord;
    }
    
    @isTest
    static void testPreventDuplicateInsertion() {
        // Retrieve test data
        Contact testContact = [SELECT Id FROM Contact WHERE LastName = 'Doe' LIMIT 1];
        Volunteer_Criteria__c testCriteria = [SELECT Id FROM Volunteer_Criteria__c WHERE Name = 'Sample Criteria' LIMIT 1];

        // Attempt to insert a duplicate record with the same criteria and volunteer name
        Volunteer_Compliance__c duplicateRecord = new Volunteer_Compliance__c(
            Volunteer_Criteria__c = testCriteria.Id,
            Volunteer_Name__c = testContact.Id
        );

        Test.startTest();
        // Attempt to insert the duplicate record and catch the expected error
        try {
            insert duplicateRecord;
            // If no error occurs, fail the test
            System.assert(false, 'Expected an exception due to duplicate criteria and volunteer name');
        } catch (DmlException e) {
            // Verify that the error is related to the uniqueness constraint
            System.assert(e.getMessage().contains('A record with the same Volunteer Criteria and Volunteer already exists'));
                                                   
        }
        Test.stopTest();
    }
    
    @isTest
    static void testAllowUniqueInsertion() {
        // Retrieve test data
        Contact testContact = [SELECT Id FROM Contact WHERE LastName = 'Doe' LIMIT 1];
        Volunteer_Criteria__c testCriteria = [SELECT Id FROM Volunteer_Criteria__c WHERE Name = 'Sample Criteria' LIMIT 1];

        // Create a unique record with a different Volunteer_Criteria__c value
        Volunteer_Criteria__c newCriteria = new Volunteer_Criteria__c(
            Name = 'Unique Criteria',
            Criteria_Type__c = 'Online Learning',
            Criteria_Status__c = 'Active',
            Display_Order__c = 1  
        );
        insert newCriteria;

        Volunteer_Compliance__c uniqueRecord = new Volunteer_Compliance__c(
            Volunteer_Criteria__c = newCriteria.Id,
            Volunteer_Name__c = testContact.Id
        );

        Test.startTest();
        // Insert the unique record
        insert uniqueRecord;
        Test.stopTest();

        // Verify that the record was inserted
        System.assertNotEquals(null, uniqueRecord.Id, 'The unique record should have been inserted successfully.');
    }
}