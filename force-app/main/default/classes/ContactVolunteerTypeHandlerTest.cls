/*********************************************************************************************************************************************
* @Name         ContactVolunteerTypeHandlerTest
* @Author       Daniel Reyes
* @Date         5/11/2024
* @Description  The ContactVolunteerTypeHandlerTest class tests the functionality of the ContactVolunteerTypeHandler. It verifies that 
*               Volunteer_Types__c and Volunteer_Types_Training__c fields on Contact records are updated correctly based on the status of 
*               related Volunteer_Type__c records, ensuring only active types appear in Volunteer_Types__c and all non-inactive types 
*               appear in Volunteer_Types_Training__c.
*
* @Test         Yes
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       5/11/2024          Initial Creation                                                    
*********************************************************************************************************************************************/


@isTest
public class ContactVolunteerTypeHandlerTest {
    
    @testSetup
    static void setupTestData() {
        // Create a dummy Account
        Account account = new Account(Name = 'Test Account');
        insert account;

		// Get the record type.        
        Id contactRecordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Contact' AND DeveloperName = 'Volunteer' LIMIT 1].Id;
    
        // Create a Contact associated with the dummy Account
        Contact contact = new Contact(LastName = 'Test Contact', AccountId = account.Id, Email = 'testing_class@gmail.com', RecordTypeId = contactRecordTypeId);
        insert contact;
    
        // Use valid picklist values for Volunteer_Type__c
        Volunteer_Type__c volunteerType1 = new Volunteer_Type__c(Volunteer__c = contact.Id, Volunteer_Type__c = 'Camp Leader', Volunteer_Status__c = 'Active', Start_Date__c = Date.today().addDays(-1));
        Volunteer_Type__c volunteerType2 = new Volunteer_Type__c(Volunteer__c = contact.Id, Volunteer_Type__c = 'Companion Support', Volunteer_Status__c = 'Inactive', Start_Date__c = Date.today().addDays(-1));
        
        insert new List<Volunteer_Type__c>{ volunteerType1, volunteerType2 };
    }
    
    @isTest
    static void testActiveVolunteerTypes() {
        Test.startTest();
        Test.stopTest();
    
        // Retrieve the Contact by unique email to confirm initial values
        Contact contact = [SELECT Volunteer_Types__c, Volunteer_Types_Training__c 
                           FROM Contact 
                           WHERE Email = 'testing_class@gmail.com' 
                           LIMIT 1];
    
        // Assertions to confirm fields were updated as expected
		System.assertEquals('Camp Leader', contact.Volunteer_Types__c, 'Volunteer_Types__c should be set to Camp Leader');
		System.assertEquals('Camp Leader', contact.Volunteer_Types_Training__c, 'Volunteer_Types_Training__c should only include Camp Leader initially because Companion Support is inactive');

    
        // Update the status of Volunteer_Type__c record to 'Pending' and re-test
        Volunteer_Type__c volunteerType1 = [SELECT Id FROM Volunteer_Type__c WHERE Volunteer_Type__c = 'Camp Leader' LIMIT 1];
        volunteerType1.Volunteer_Status__c = 'Pending';
        update volunteerType1;
    
        // Re-query the Contact after status update
        contact = [SELECT Volunteer_Types__c, Volunteer_Types_Training__c 
                   FROM Contact 
                   WHERE Email = 'testing_class@gmail.com' 
                   LIMIT 1];
    
        // Verify Volunteer_Types__c is cleared and Volunteer_Types_Training__c remains the same since no active types exist
        System.assert((contact.Volunteer_Types__c == null || contact.Volunteer_Types__c == ''), 
                      'Volunteer_Types__c should be empty as Camp Leader is no longer active');
        System.assertEquals('Camp Leader', contact.Volunteer_Types_Training__c, 'Volunteer_Types_Training__c should only include Camp Leader since Companion Support is inactive');
    }
}