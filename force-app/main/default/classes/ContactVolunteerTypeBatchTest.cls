/*********************************************************************************************************************************************
* @Name         ContactVolunteerTypeBatchTest
* @Author       Daniel Reyes
* @Date         6/11/2024
* @Description  The ContactVolunteerTypeBatchTest class validates the functionality of the ContactVolunteerTypeBatch class. It ensures that 
*               Contact records are correctly updated with active and non-inactive volunteer types in Volunteer_Types__c and 
*               Volunteer_Types_Training__c fields based on associated Volunteer_Type__c records. The test class includes setup data for 
*               contacts and volunteer types to simulate both active and inactive volunteer statuses, and it uses the Test.isRunningTest 
*               check in the batch class to limit the data scope during testing.
*
* @Test         Yes
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       6/11/2024          Initial Creation                                                      
*********************************************************************************************************************************************/


@isTest
public class ContactVolunteerTypeBatchTest {

    @testSetup
    static void setupTestData() {
        // Create a single Account for the Contact
        Account account = new Account(Name = 'Test Account');
        insert account;
        
        // Get the record type.        
        Id contactRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Contact' AND DeveloperName = 'Volunteer' LIMIT 1].Id;

        // Create a single Contact linked to the Account with Volunteer_Status__c set
        Contact contact = new Contact(
            LastName = 'Test Contact',
            AccountId = account.Id,
            Email = 'test@test.com',
            RecordTypeId = contactRecordTypeId,
            Volunteer_Status__c = 'Volunteer'  // Ensures inclusion in the batch
        );
        insert contact;

        // Add two Volunteer_Type__c records, both set to 'Active' to simulate reactivation scenario
        Volunteer_Type__c volunteerType1 = new Volunteer_Type__c(
            Volunteer__c = contact.Id,
            Volunteer_Type__c = 'Camp Leader',
            Volunteer_Status__c = 'Active',
            Start_Date__c = Date.today().addDays(-10)
        );

        Volunteer_Type__c volunteerType2 = new Volunteer_Type__c(
            Volunteer__c = contact.Id,
            Volunteer_Type__c = 'Companion Support',
            Volunteer_Status__c = 'Active',  // Simulates an active, reactivated state
            Start_Date__c = Date.today().addDays(-10)
        );

        insert new List<Volunteer_Type__c>{ volunteerType1, volunteerType2 };
    }

    @isTest
    static void testBatchProcessWithSimulatedReactivation() {
        Test.startTest();
        ContactVolunteerTypeBatch batchJob = new ContactVolunteerTypeBatch();
        Database.executeBatch(batchJob, 1); // Ensure the batch size aligns with the scope
        Test.stopTest();

        // Verify that Contact fields are updated to include both active volunteer types
        Contact contact = [SELECT Volunteer_Types__c, Volunteer_Types_Training__c 
                           FROM Contact 
                           WHERE LastName = 'Test Contact' and Email = 'test@test.com'];

        System.assertEquals('Camp Leader;Companion Support', contact.Volunteer_Types__c, 
                            'Volunteer_Types__c should include both active types (Camp Leader and Companion Support)');
        System.assertEquals('Camp Leader;Companion Support', contact.Volunteer_Types_Training__c, 
                            'Volunteer_Types_Training__c should include both types when active');
    }
}