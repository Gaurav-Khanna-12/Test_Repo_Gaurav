/*********************************************************************************************************************************************
* @Name         LitmosAccountIdUpdaterTest 
* @Author       Daniel Reyes
* @Date         29/01/2025
* @Description  The LitmosAccountIdUpdaterTest class sets up test data, mocks HTTP responses, and verifies that the 
				LitmosAccountIdUpdater class updates Contacts records correctly when the Litmos Account Id field is not set for volunteers. 
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes        29/01/2025      Initial Creation                                                      
*********************************************************************************************************************************************/

@isTest
private class LitmosAccountIdUpdaterTest {
    // Mock HTTP response class
    private class MockLitmosResponse implements HttpCalloutMock {
        private String responseBody;
        private Integer statusCode;
        
        public MockLitmosResponse(String responseBody, Integer statusCode) {
            this.responseBody = responseBody;
            this.statusCode = statusCode;
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(responseBody);
            res.setStatusCode(statusCode);
            return res;
        }
    }

    // Helper method to create test Account
    private static Account createTestAccount() {
        return new Account(Name = 'Test Volunteer Account');
    }

    // Helper method to create Contacts with Account and Record Type
    private static List<Contact> createTestContacts(Id accountId, Id recordTypeId, Integer count, Boolean hasEmail) {
        List<Contact> contacts = new List<Contact>();
        for (Integer i = 0; i < count; i++) {
            contacts.add(new Contact(
                FirstName = 'Test',
                LastName = 'Volunteer' + i,
                Email = hasEmail ? 'volunteer' + i + '@test.com' : null,
                RecordTypeId = recordTypeId,
                AccountId = accountId
            ));
        }
        return contacts;
    }

    @TestSetup
    static void setupTestData() {
        // Create test Account
        Account testAccount = createTestAccount();
        insert testAccount;

        // Get "Volunteer" Record Type ID
        Id volunteerRecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName()
            .get('Volunteer')
            .getRecordTypeId();

        // Create valid Volunteers (with Account, Record Type, and Email)
        List<Contact> volunteers = createTestContacts(testAccount.Id, volunteerRecordTypeId, 3, true);
        insert volunteers;

        // Create Volunteer Criteria records (REQUIRED for Volunteer_Compliance__c)
        Volunteer_Criteria__c criteria1 = new Volunteer_Criteria__c(
            Name = 'Code of Conduct',
            Criteria_Type__c = 'Online Learning',
            Criteria_Status__c = 'Active',
            Display_Order__c = 1
        );
        Volunteer_Criteria__c criteria2 = new Volunteer_Criteria__c(
            Name = 'Safeguarding',
            Criteria_Type__c = 'Online Learning',
            Criteria_Status__c = 'Active',
            Display_Order__c = 2
        );
        insert new List<Volunteer_Criteria__c>{criteria1, criteria2};

        // Create Volunteer Compliance records (with Volunteer_Criteria__c)
        List<Volunteer_Compliance__c> compliances = new List<Volunteer_Compliance__c>();
        for (Contact volunteer : volunteers) {
            compliances.add(new Volunteer_Compliance__c(
                Volunteer_Name__c = volunteer.Id,
                Volunteer_Criteria__c = criteria1.Id, // Populate required field
                Status__c = 'Assigned'
            ));
            compliances.add(new Volunteer_Compliance__c(
                Volunteer_Name__c = volunteer.Id,
                Volunteer_Criteria__c = criteria2.Id, // Populate required field
                Status__c = 'Assigned'
            ));
        }
        insert compliances;
    }
    
    // Test 1: Verify valid Volunteers are processed
    @isTest
    static void testValidVolunteersProcessed() {
        // Mock successful API response
        Test.setMock(HttpCalloutMock.class, new MockLitmosResponse('[{"Id":"LITMOS_123","UserName":"volunteer0@test.com"}]', 200));

        Test.startTest();
        LitmosAccountIdUpdater batch = new LitmosAccountIdUpdater();
        Database.executeBatch(batch, 100);
        Test.stopTest();

        // Verify the Contact was updated
        Contact updatedContact = [SELECT Litmos_Account_ID__c FROM Contact WHERE Email = 'volunteer0@test.com'];
        System.assertEquals('LITMOS_123', updatedContact.Litmos_Account_ID__c, 'Valid Volunteer should have Litmos ID');
    }

    // Handle API errors (e.g., 503 Service Unavailable)
    @isTest
    static void testApiErrorHandling() {
        Test.setMock(HttpCalloutMock.class, new MockLitmosResponse('Service Unavailable', 503));

        Test.startTest();
        LitmosAccountIdUpdater batch = new LitmosAccountIdUpdater();
        Database.executeBatch(batch, 100);
        Test.stopTest();

        // Verify no updates occurred
        List<Contact> contacts = [SELECT Litmos_Account_ID__c FROM Contact WHERE Email LIKE 'volunteer%@test.com'];
        for (Contact c : contacts) {
            System.assertEquals(null, c.Litmos_Account_ID__c, 'No updates on API failure');
        }
    }

    // Rate limiting (max 100 requests/minute)
    @isTest
    static void testRateLimitEnforcement() {
        // Create 105 Contacts (exceeding limit)
        Account testAccount = [SELECT Id FROM Account LIMIT 1];
        Id volunteerRecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName()
            .get('Volunteer')
            .getRecordTypeId();
        List<Contact> testContacts = createTestContacts(testAccount.Id, volunteerRecordTypeId, 105, true);
        insert testContacts;

        Volunteer_Criteria__c volunteerCriteria = [SELECT Id FROM Volunteer_Criteria__c LIMIT 1];
        
        // Create compliance records
        List<Volunteer_Compliance__c> compliances = new List<Volunteer_Compliance__c>();
        for (Contact c : testContacts) {
            compliances.add(new Volunteer_Compliance__c(
                Volunteer_Name__c = c.Id,
                Status__c = 'Assigned',
                Volunteer_Criteria__c = volunteerCriteria.Id
            ));
        }
        insert compliances;

        // Mock response
        Test.setMock(HttpCalloutMock.class, new MockLitmosResponse('[{"Id":"LIMIT_TEST","UserName":"test@test.com"}]', 200));

        Test.startTest();
        LitmosAccountIdUpdater batch = new LitmosAccountIdUpdater();
        Database.executeBatch(batch, 150); // Batch size > rate limit
        Test.stopTest();

        // Verify only 100 processed
        List<Contact> updatedContacts = [SELECT Id FROM Contact WHERE Litmos_Account_ID__c = 'LIMIT_TEST'];
        System.assertEquals(100, updatedContacts.size(), 'Rate limit should cap processing at 100');
    }
    
    @isTest
    public static void testScheduledBatchExecution() {
        
        Test.setMock(HttpCalloutMock.class, new MockLitmosResponse('[{"Id":"LITMOS_123","UserName":"volunteer0@test.com"}]', 200));
        
        Test.startTest();
        // Schedule the batch class
        String jobId = System.schedule('Test Litmos Account Id Updater Processor', '0 0 7 * * ? *', new LitmosAccountIdUpdater());
        Test.stopTest();      
        //  add assertions here to check that the job was scheduled correctly
        List<CronTrigger> cronTriggers = [SELECT Id, CronExpression, TimesTriggered, NextFireTime FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals(1, cronTriggers.size(), 'The batch job should be scheduled.');
        System.assertNotEquals(null, cronTriggers[0].NextFireTime, 'The batch job should have a next fire time.');
    }

}