/*********************************************************************************************************************************************
* @Name         FunraisinEventProfileUpdateBatchTest
* @Author       Daniel Reyes
* @Date         30/10/2024
* @Description  The ParticipantUpdateBatchTest class is a test class for the ParticipantUpdateBatch batch Apex job. It validates 
*               the functionality of retrieving, processing, and updating participant event records for active fundraising events 
*               from the Active_Events__c custom object. The test class includes mock HTTP responses to simulate external API 
*               calls, verifying that Event_Profile__c records are correctly created or updated with the latest participant data.
*
* @TestMethods   testBatchProcessing
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes         30/10/2024       Initial Creation       
*  1.1             Daniel Reyes         14/11/2024       Added additional tests.   
*********************************************************************************************************************************************/


@isTest
public class FunraisinEventProfileUpdateBatchTest {
    private class CombinedParticipantMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            String endpoint = req.getEndpoint();
    
            if (endpoint.contains('participantsevents?format=json')) {
                // Mock response for the participant events API
                System.debug('****CALLING API: ParticipantEventMock is being called');
                String jsonResponse = '{"data":[' +
                    '{"member_id":"55934","total_raised":"500.00","total_distance":"10","m_target_distance":"50","m_target":"1000"},' +
                    '{"member_id":"55935","total_raised":"600.00","total_distance":"15","m_target_distance":"50","m_target":"1200"}]}';
                res.setBody(jsonResponse);
            
            } else if (endpoint.contains('/participants/')) {
                // Mock response for the individual participant details API
                // Sample url: api/participants/55934/?format=json
                String memberId = endpoint.substring(endpoint.lastIndexOf('/api/participants/') + 18, endpoint.lastIndexOf('/?format=json'));
                System.debug('****CALLING API: ParticipantDetailsMock is being called for memberId: ' + memberId);
                
                String jsonResponse;
                if (memberId == '55934') {
                    jsonResponse = '{"data":[{"m_fname":"Jane","m_lname":"Doe","m_email":"jane.doe@test.com","m_username":"janedoe55934", "member_id":"55934","total_raised":"500.00","total_distance":"10","m_target_distance":"50","m_target":"1000"}]}';
                } else if (memberId == '55935') {
                    jsonResponse = '{"data":[{"m_fname":"John","m_lname":"Smith","m_email":"john.smith@test.com","m_username":"johnsmith55935", "member_id":"55935","total_raised":"600.00","total_distance":"15","m_target_distance":"50","m_target":"1200"}]}';
                } else {
                    System.debug('ParticipantDetailsMock: No member found, asked for: ' + memberId);
                    jsonResponse = '{"data":[]}';
                }
                res.setBody(jsonResponse);
            } else {
                System.debug('No matching endpoint found for: ' + endpoint);
                res.setBody('{"data":[]}');  // Default response if no endpoint matches
            }
    
            return res;
        }
    }

    @isTest
    static void testBatchProcessing() {
        // Create Accounts for Contacts
        Account testAccount1 = new Account(Name = 'Test Account 1');
        Account testAccount2 = new Account(Name = 'Test Account 2');
        insert new List<Account>{testAccount1, testAccount2};

        // Create Contacts with different details
        Contact testContact1 = new Contact(
            FirstName = 'Jane',
            LastName = 'Doe',
            Email = 'jane.doe@test.com',
            AccountId = testAccount1.Id
        );
        Contact testContact2 = new Contact(
            FirstName = 'John',
            LastName = 'Smith',
            Email = 'john.smith@test.com',
            AccountId = testAccount2.Id
        );
        insert new List<Contact>{testContact1, testContact2};

        // Verify Contacts for debug
        System.debug('Inserted Contact 1: ' + testContact1.Id + ' - External_ID__c: ' + testContact1.FirstName + testContact1.LastName + testContact1.Email);
        System.debug('Inserted Contact 2: ' + testContact2.Id + ' - External_ID__c: ' + testContact2.FirstName + testContact2.LastName + testContact2.Email);

        // Create Campaign with appropriate custom field for lookups
        Campaign testCampaign = new Campaign(Name = 'Test Campaign', Funraisin_Id__c = 'funraisin:event:1000');
        insert testCampaign;

        // Debug to verify Campaign ID and Funraisin_Id__c
        System.debug('Inserted Campaign: ' + testCampaign.Id + ' - Funraisin_Id__c: ' + testCampaign.Funraisin_Id__c);

        // Create test data for Active_Events__c
        Active_Events__c testEvent = new Active_Events__c(
            Funraisin_Event_ID__c = 1000,
            Start_Date__c = Date.today().addDays(-1),
            End_Date__c = Date.today().addDays(1),
            Last_Update_Date__c = Date.today().addDays(-1)
        );
        insert testEvent;

        // Use the combined mock for all HTTP calls
    	Test.setMock(HttpCalloutMock.class, new CombinedParticipantMock());

        // Execute the batch with the mock data
        Test.startTest();
        Database.executeBatch(new FunraisinEventProfileUpdateBatch(), 2);
        Test.stopTest();

        // Assertions to verify batch processing
        List<Event_Profile__c> profiles = [SELECT Id, Fundraising_Total__c, Distance_Total__c, Participation_Type__c FROM Event_Profile__c];
        System.assertEquals(2, profiles.size(), 'There should be 2 Event Profile records created/updated.');

        // Additional assertions for the first profile
        Event_Profile__c profile1 = profiles[0];
        System.assertEquals(500, profile1.Fundraising_Total__c, 'Fundraising total for profile1 should match.');
        System.assertEquals(10, profile1.Distance_Total__c, 'Total distance for profile1 should match.');

        // Additional assertions for the second profile
        Event_Profile__c profile2 = profiles[1];
        System.assertEquals(600, profile2.Fundraising_Total__c, 'Fundraising total for profile2 should match.');
        System.assertEquals(15, profile2.Distance_Total__c, 'Total distance for profile2 should match.');
    }
    
    @isTest
    static void testUpdateExistingEventProfile() {
        // Create Accounts for Contacts
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        // Create Contact
        Contact testContact = new Contact(
            FirstName = 'Jane',
            LastName = 'Doe',
            Email = 'jane.doe@test.com',
            AccountId = testAccount.Id
        );
        insert testContact;

        // Create Campaign
        Campaign testCampaign = new Campaign(Name = 'Test Campaign', Funraisin_Id__c = 'funraisin:event:1000');
        insert testCampaign;

        // Create an existing Event_Profile__c for the contact and campaign
        Event_Profile__c existingProfile = new Event_Profile__c(
            Name = 'Event Profile - Test Campaign - Jane Doe',
            Contact__c = testContact.Id,
            Campaign__c = testCampaign.Id,
            Fundraising_Total__c = 100,
            Distance_Total__c = 5
        );
        insert existingProfile;

        // Create test data for Active_Events__c
        Active_Events__c testEvent = new Active_Events__c(
            Funraisin_Event_ID__c = 1000,
            Start_Date__c = Date.today().addDays(-1),
            End_Date__c = Date.today().addDays(1),
            Last_Update_Date__c = Date.today().addDays(-1)
        );
        insert testEvent;

        // Use the combined mock for all HTTP calls
        Test.setMock(HttpCalloutMock.class, new CombinedParticipantMock());

        // Execute the batch
        Test.startTest();
        Database.executeBatch(new FunraisinEventProfileUpdateBatch(), 2);
        Test.stopTest();

        // Assertions to verify that the existing Event_Profile__c record was updated
        Event_Profile__c updatedProfile = [SELECT Id, Fundraising_Total__c, Distance_Total__c FROM Event_Profile__c WHERE Id = :existingProfile.Id];
        System.assertEquals(500, updatedProfile.Fundraising_Total__c, 'Fundraising total for updated profile should match the new value.');
        System.assertEquals(10, updatedProfile.Distance_Total__c, 'Total distance for updated profile should match the new value.');
    }
    
    @isTest
    static void testResetOffset() {
        // Create test data for Active_Events__c
        Active_Events__c testEvent = new Active_Events__c(
            Funraisin_Event_ID__c = 1000,
            Start_Date__c = Date.today().addDays(-1),
            End_Date__c = Date.today().addDays(1),
            Last_Update_Date__c = Date.today().addDays(-1),
            Last_Offset__c = 100  // Set an arbitrary offset
        );
        insert testEvent;
    
        // Mock the HTTP callouts
        Test.setMock(HttpCalloutMock.class, new CombinedParticipantMock());
    
        // Execute the batch
        Test.startTest();
        Database.executeBatch(new FunraisinEventProfileUpdateBatch(), 2);
        Test.stopTest();
    
        // Verify that Last_Offset__c is reset to 0
        testEvent = [SELECT Last_Offset__c FROM Active_Events__c WHERE Id = :testEvent.Id];
        System.assertEquals(0, testEvent.Last_Offset__c, 'Last Offset should be reset to 0 after processing is complete.');
    }
    
	@isTest
    static void testCpuLimitHandling() {
        // Create test data for Active_Events__c
        Active_Events__c testEvent = new Active_Events__c(
            Funraisin_Event_ID__c = 1000,
            Start_Date__c = Date.today().addDays(-1),
            End_Date__c = Date.today().addDays(1),
            Last_Update_Date__c = Date.today().addDays(-1),
            Last_Offset__c = 10
        );
        insert testEvent;
    
        // Mock the HTTP callouts
        Test.setMock(HttpCalloutMock.class, new CombinedParticipantMock());
    
        // Execute the batch with a loop to force CPU usage
        Test.startTest();
        Database.executeBatch(new FunraisinEventProfileUpdateBatch(), 2);
        
        // Artificially consume CPU time by adding an unnecessary loop
        for (Integer i = 0; i < 100000; i++) {
            Math.sqrt(i);  // Perform some operation to consume CPU time
        }
        
        Test.stopTest();
    
        // Verify that Last_Offset__c is not reset to 0 and is set to the expected value
        testEvent = [SELECT Last_Offset__c FROM Active_Events__c WHERE Id = :testEvent.Id];
        System.assertNotEquals(10, testEvent.Last_Offset__c, 'Last Offset should be updated but not reset when CPU limit is reached.');
    }

	@isTest
    static void testFailedAuthenticationHandling() {
        // Create test data for Active_Events__c
        Active_Events__c testEvent = new Active_Events__c(
            Funraisin_Event_ID__c = 1000,
            Start_Date__c = Date.today().addDays(-1),
            End_Date__c = Date.today().addDays(1),
            Last_Update_Date__c = Date.today().addDays(-1),
            Last_Offset__c = 0
        );
        insert testEvent;
    
		// Set mock HTTP response for failed authentication
    	Test.setMock(HttpCalloutMock.class, new FailedAuthenticationMock());
    
        // Execute the batch
        Test.startTest();
        Database.executeBatch(new FunraisinEventProfileUpdateBatch(), 1);
        Test.stopTest();
    
        // Verify that the Last_Offset__c was not updated and no records were created
        testEvent = [SELECT Last_Offset__c FROM Active_Events__c WHERE Id = :testEvent.Id];
        System.assertEquals(0, testEvent.Last_Offset__c, 'Last Offset should not have changed on authentication failure.');
    
        // Verify that no Event_Profile__c records were created
        List<Event_Profile__c> profiles = [SELECT Id FROM Event_Profile__c];
        System.assertEquals(0, profiles.size(), 'No Event Profile records should be created on authentication failure.');
    }
    
    public class FailedAuthenticationMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/plain');
            res.setStatusCode(200); // HTTP 200 OK
            res.setBody('Incorrect username or password'); // Error response as plain text
            return res;
        }
	}
}