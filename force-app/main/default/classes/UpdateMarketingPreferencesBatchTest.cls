/*********************************************************************************************************************************************
* @Name         UpdateMarketingPreferencesBatchTest
* @Author       Daniel Reyes
* @Date         9/12/2024
* @Description  This test class thoroughly tests multiple scenarios:

                - Validates creation of new preferences for Funraisin participants, Volunteers, and Family Members.
                - Ensures existing preferences are updated correctly (no duplicates).
                - Tests handling of no participants, no volunteers, and no family members.
                - Checks behavior under non-200 error responses and empty event lists.
                - Confirms that time-based logic (new event registrations) works.
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       9/12/2024         Initial Creation   
*********************************************************************************************************************************************/

@isTest
public class UpdateMarketingPreferencesBatchTest {
    
    // Default Mock: Returns 1 participant and 1 event
    private class DefaultMockHttpResponse implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            String endpoint = req.getEndpoint();
            
            if (endpoint.contains('api/participants/?format=json')) {
                // Use today's date/time for participant creation time
                DateTime nowTime = DateTime.now().addMinutes(-30);
                String dateString = nowTime.format('yyyy-MM-dd HH:mm:ss');
                
                res.setBody('{"total_records": "1", "data": [{"member_id": "67001", "m_fname": "Ada", "m_lname": "Lovelace", "m_email": "ada.lovelace@test.com", "date_created": "'+ dateString +'"}]}');
            } else if (endpoint.contains('api/participantsevents')) {
                // Use a recent date/time for event creation
                DateTime eventTime = DateTime.now().addMinutes(-20);
                String eventDateString = eventTime.format('yyyy-MM-dd HH:mm:ss');
                
                res.setBody('{"total_records": "1", "data": [{"history_id": "70066", "member_id": "67001", "event_id": "1288", "is_active": "Y", "is_archived": "N", "last_updated": "2024-09-30 09:55:30", "date_created": "'+ eventDateString +'"}]}');
            }
            
            return res;
        }
    }

    // Mock that returns no participants
    private class NoParticipantsMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            
            if (req.getEndpoint().contains('api/participants/?format=json')) {
                // Return empty data
                res.setBody('{"total_records": "0", "data": []}');
            } else if (req.getEndpoint().contains('api/participantsevents')) {
                // Still return something minimal here, won’t be called if no participants
                res.setBody('{"total_records": "0", "data": []}');
            }
            return res;
        }
    }

    // Mock that returns a non-200 error response
    private class ErrorResponseMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('Internal Server Error');
            return res;
        }
    }

    // Mock that returns no recent events (empty data array)
    private class NoEventsMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            
            if (req.getEndpoint().contains('api/participants/?format=json')) {
                // Return one participant
                DateTime nowTime = DateTime.now().addMinutes(-30);
                String dateString = nowTime.format('yyyy-MM-dd HH:mm:ss');
                res.setBody('{"total_records": "1", "data": [{"member_id": "67001", "m_fname": "Ada", "m_lname": "Lovelace", "m_email": "ada.lovelace@test.com", "date_created": "'+ dateString +'"}]}');
            } else if (req.getEndpoint().contains('api/participantsevents')) {
                // Return no events
                res.setBody('{"total_records": "0", "data": []}');
            }
            return res;
        }
    }

    @isTest
    static void testBatchProcessing() {
        // Mock HTTP response for Funraisin API
        Test.setMock(HttpCalloutMock.class, new DefaultMockHttpResponse());
        
        // Get the Account record type ID for "Family"
        Id familyRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Family').getRecordTypeId();
        
        // Create test Accounts
        Account familyAccount = new Account(Name = 'Test Family Account', Start_Date__c = Date.today().addDays(-1), RecordTypeId = familyRecordTypeId);
        insert familyAccount;
        
        Account volunteerAccount = new Account(Name = 'Test Volunteer Account', RecordTypeId = familyRecordTypeId);
        insert volunteerAccount;
        
        // Create volunteer contact
        Contact volunteerContact = new Contact(
            FirstName = 'John',
            LastName = 'Volunteer',
            Email = 'john.volunteer@test.com',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Volunteer').getRecordTypeId(),
            Volunteer_Status__c = 'Volunteer',
            Volunteer_Types__c = 'Camp Leader',
            AccountId = volunteerAccount.Id
        );
        insert volunteerContact;
        
        // Create family contact
        Contact familyContact = new Contact(
            FirstName = 'Jane',
            LastName = 'Family',
            Email = 'jane.family@test.com',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Family_Member').getRecordTypeId(),
            Birthdate = Date.newInstance(2000, 12, 8),
            HasOptedOutOfEmail = false,
            AccountId = familyAccount.Id
        );
        insert familyContact;
        
        // Create Ada Lovelace for Funraisin participant
        Contact adaContact = new Contact(
            FirstName = 'Ada',
            LastName = 'Lovelace',
            Email = 'ada.lovelace@test.com',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Family_Member').getRecordTypeId(),
            HasOptedOutOfEmail = true,
            AccountId = familyAccount.Id
        );
        insert adaContact;
        
        // Create a general contact for testing constituent types
        Contact generalContact = new Contact(
        	FirstName = 'Edward',
            LastName = 'Jenner',
            Email = 'dr.edward.jenner@test.com',
            HasOptedOutOfEmail = false,
            AccountId = familyAccount.Id,
            Constituent_Types__c = 'Health Professional',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('General_Contact').getRecordTypeId()
        );
        insert generalContact;
        
        // Re-query the contact to ensure formula fields are updated
        volunteerContact = [SELECT Id, Volunteer_Eligible__c 
                            FROM Contact 
                            WHERE Id = :volunteerContact.Id 
                            LIMIT 1];
        
        familyContact = [SELECT Id, FamilyMemberStatus__c 
                         FROM Contact 
                         WHERE Id = :familyContact.Id 
                         LIMIT 1];
        
        // Assertions for formula fields
        System.assertEquals('Eligible', volunteerContact.Volunteer_Eligible__c,'Volunteer is not Eligible');
        System.assertEquals('Adult', familyContact.FamilyMemberStatus__c,'Family Contact is not adult');
        
        // Execute the batch job
        Test.startTest();
        UpdateMarketingPreferencesBatch batch = new UpdateMarketingPreferencesBatch();
        Database.executeBatch(batch, 50);
        Test.stopTest();
        
        // Verify that Marketing Preferences were created (4 total)
        List<Marketing_Preference__c> marketingPreferences = [
            SELECT Id, Contact__c 
            FROM Marketing_Preference__c
        ];
        System.assertEquals(4, marketingPreferences.size(), 'There should be 4 marketing preferences records created.');
        
        Marketing_Preference__c updatedPref = [SELECT Id, Cancer_Support_EDM_Opt_In__c FROM Marketing_Preference__c WHERE Contact__c = :generalContact.Id LIMIT 1];
        System.assertEquals(true, updatedPref.Cancer_Support_EDM_Opt_In__c, 'Preference should be created for Cancer Support EDM.');
    }

    @isTest
    static void testIsNewlyRegisteredToEvent() {
        // Mock HTTP response for Funraisin API
        Test.setMock(HttpCalloutMock.class, new DefaultMockHttpResponse());
        
        Test.startTest();
        UpdateMarketingPreferencesBatch batch = new UpdateMarketingPreferencesBatch();
        Boolean isNewEvent = batch.isNewlyRegisteredToEvent('67001');
        Test.stopTest();
        
        System.assertEquals(true, isNewEvent, 'Should be newly registered for an event.');
    }

    @isTest
    static void testNoFunraisinParticipants() {
        // Mock returns no participants
        Test.setMock(HttpCalloutMock.class, new NoParticipantsMock());
        
        // Minimal setup: no contacts needed for Funraisin since none returned
        Test.startTest();
        UpdateMarketingPreferencesBatch batch = new UpdateMarketingPreferencesBatch();
        Database.executeBatch(batch, 50);
        Test.stopTest();
        
        // No participants, so no marketing preferences from that source
        System.assertEquals(0, [SELECT COUNT() FROM Marketing_Preference__c], 'No marketing preferences should be created.');
    }
    
    @isTest
    static void testNoVolunteers() {
        // Using default mock (still returns participant)
        Test.setMock(HttpCalloutMock.class, new DefaultMockHttpResponse());

        Id familyRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Family').getRecordTypeId();
        Account familyAccount = new Account(Name = 'Test Family Account', Start_Date__c = Date.today().addDays(-1), RecordTypeId = familyRecordTypeId);
        insert familyAccount;
        
        // Create only a family contact, no volunteer that meets criteria
        Contact familyContact = new Contact(
            FirstName = 'Jane',
            LastName = 'Family',
            Email = 'jane.family@test.com',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Family_Member').getRecordTypeId(),
            Birthdate = Date.newInstance(2000, 12, 8),
            HasOptedOutOfEmail = false,
            AccountId = familyAccount.Id
        );
        insert familyContact;
        
        Contact adaContact = new Contact(
            FirstName = 'Ada',
            LastName = 'Lovelace',
            Email = 'ada.lovelace@test.com',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Family_Member').getRecordTypeId(),
            HasOptedOutOfEmail = true,
            AccountId = familyAccount.Id
        );
        insert adaContact;
        
        Test.startTest();
        UpdateMarketingPreferencesBatch batch = new UpdateMarketingPreferencesBatch();
        Database.executeBatch(batch, 50);
        Test.stopTest();
        
        // Should have 2 prefs: 1 from family, 1 from Funraisin (Ada)
        System.assertEquals(2, [SELECT COUNT() FROM Marketing_Preference__c], 'There should be 2 marketing preferences (no volunteers).');
    }

    @isTest
    static void testNoFamilyMembers() {
        // Using default mock
        Test.setMock(HttpCalloutMock.class, new DefaultMockHttpResponse());

        Id familyRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Family').getRecordTypeId();
        
        // Change Start_Date__c so family won't qualify
        Account familyAccount = new Account(Name = 'Test Family Account', Start_Date__c = Date.today().addDays(-200), RecordTypeId = familyRecordTypeId);
        insert familyAccount;
        
        Account volunteerAccount = new Account(Name = 'Test Volunteer Account', RecordTypeId = familyRecordTypeId);
        insert volunteerAccount;
        
        Contact volunteerContact = new Contact(
            FirstName = 'John',
            LastName = 'Volunteer',
            Email = 'john.volunteer@test.com',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Volunteer').getRecordTypeId(),
            Volunteer_Status__c = 'Volunteer',
            Volunteer_Types__c = 'Camp Leader',
            AccountId = volunteerAccount.Id
        );
        insert volunteerContact;
        
        // Create Ada for Funraisin
        Contact adaContact = new Contact(
            FirstName = 'Ada',
            LastName = 'Lovelace',
            Email = 'ada.lovelace@test.com',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Family_Member').getRecordTypeId(),
            HasOptedOutOfEmail = true,
            AccountId = familyAccount.Id
        );
        insert adaContact;

        Test.startTest();
        UpdateMarketingPreferencesBatch batch = new UpdateMarketingPreferencesBatch();
        Database.executeBatch(batch, 50);
        Test.stopTest();

        // Should have 2 prefs: 1 from volunteer, 1 from Funraisin
        System.assertEquals(2, [SELECT COUNT() FROM Marketing_Preference__c], 'There should be 2 marketing preferences (no family).');
    }

    @isTest
    static void testExistingPreference() {
        // Using default mock
        Test.setMock(HttpCalloutMock.class, new DefaultMockHttpResponse());

        Id familyRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Family').getRecordTypeId();
        Account familyAccount = new Account(Name = 'Test Family Account', Start_Date__c = Date.today().addDays(-1), RecordTypeId = familyRecordTypeId);
        insert familyAccount;
        
        // Create a contact matching Funraisin participant
        Contact adaContact = new Contact(
            FirstName = 'Ada',
            LastName = 'Lovelace',
            Email = 'ada.lovelace@test.com',
            RecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Family_Member').getRecordTypeId(),
            HasOptedOutOfEmail = true,
            AccountId = familyAccount.Id
        );
        insert adaContact;

        // Insert existing preference for Ada
        Id emailPrefRecordTypeId = Schema.SObjectType.Marketing_Preference__c.getRecordTypeInfosByDeveloperName().get('Email_Preferences').getRecordTypeId();
        Marketing_Preference__c existingPref = new Marketing_Preference__c(Contact__c = adaContact.Id, RecordTypeId = emailPrefRecordTypeId);
        insert existingPref;
        
        Test.startTest();
        UpdateMarketingPreferencesBatch batch = new UpdateMarketingPreferencesBatch();
        Database.executeBatch(batch, 50);
        Test.stopTest();

        // Still should have only 1 preference but updated
        Marketing_Preference__c updatedPref = [SELECT Id, Regular_Giving_EDM_Opt_In__c FROM Marketing_Preference__c WHERE Contact__c = :adaContact.Id LIMIT 1];
        System.assertEquals(1, [SELECT COUNT() FROM Marketing_Preference__c], 'Should not create a new pref, only update existing.');
        System.assertEquals(true, updatedPref.Regular_Giving_EDM_Opt_In__c, 'Preference should be updated.');
    }

    @isTest
    static void testNon200Response() {
        // Mock returns an error response
        Test.setMock(HttpCalloutMock.class, new ErrorResponseMock());
        
        Test.startTest();
        UpdateMarketingPreferencesBatch batch = new UpdateMarketingPreferencesBatch();
        // This should not throw an exception, just log an error and proceed
        Database.executeBatch(batch, 50);
        Test.stopTest();
        
        // No participants = no marketing preferences
        System.assertEquals(0, [SELECT COUNT() FROM Marketing_Preference__c], 'No records should be created due to error.');
    }

    @isTest
    static void testEmptyEventsResponse() {
        // Mock returns no events for isNewlyRegisteredToEvent
        Test.setMock(HttpCalloutMock.class, new NoEventsMock());
        
        Test.startTest();
        UpdateMarketingPreferencesBatch batch = new UpdateMarketingPreferencesBatch();
        Boolean isNewEvent = batch.isNewlyRegisteredToEvent('67001');
        Test.stopTest();
        
        // Should be false as no recent events
        System.assertEquals(false, isNewEvent, 'No recent events should return false.');
    }
}