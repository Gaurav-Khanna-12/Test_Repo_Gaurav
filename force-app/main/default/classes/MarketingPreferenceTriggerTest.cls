@isTest
private class MarketingPreferenceTriggerTest {
    @testSetup
    static void setupTestData() {
        Test.setMock(HttpCalloutMock.class, new MockMarketingCloudCallout());

        Account testAccount = new Account(
            Name = 'Test Account',
            RecordTypeId = '012280000007dCgAAI'
        );
        insert testAccount;

        Contact testContact = new Contact(
            FirstName = 'Test', 
            LastName = 'User', 
            Email = 'test@example.com',
            AccountId = testAccount.Id
        );
        insert testContact;
        
        Contact testContact2 = new Contact(
            FirstName = 'Test', 
            LastName = 'User', 
            Email = 'test2@example.com',
            AccountId = testAccount.Id
        );
        insert testContact2;

        Id emailPrefRecordTypeId = Schema.SObjectType.Marketing_Preference__c.getRecordTypeInfosByDeveloperName().get('Email_Preferences').getRecordTypeId();
        Marketing_Preference__c mp = new Marketing_Preference__c(
            Contact__c = testContact.Id,
            family_edm_opt_in__c = false,
            unsubscribed_edm__c = false,
            RecordTypeId = emailPrefRecordTypeId
        );
        insert mp;
    }

    private class MockMarketingCloudCallout implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            System.debug(req.getEndpoint());
            if (req.getBody().contains('<RetrieveRequestMsg')) {
                res.setBody('<?xml version="1.0" encoding="UTF-8"?>'
                    + '<Envelope xmlns="http://schemas.xmlsoap.org/soap/envelope/">'
                    + '<Body>'
                    + '<RetrieveResponseMsg xmlns="http://exacttarget.com/wsdl/partnerAPI">'
                    + '<Results>' 
                    + '<ID>123456</ID>'
                    + '<ListName>Test List</ListName>'
                    + '</Results>'
                    + '</RetrieveResponseMsg>'
                    + '</Body>'
                    + '</Envelope>'
                );
            } else if (req.getBody().contains('<CreateRequestMsg')) {
                res.setBody('<?xml version="1.0" encoding="UTF-8"?>'
                    + '<Envelope xmlns="http://schemas.xmlsoap.org/soap/envelope/">'
                    + '<Body>'
                    + '<CreateResponseMsg xmlns="http://exacttarget.com/wsdl/partnerAPI">'
                    + '<OverallStatus>OK</OverallStatus>'
                    + '</CreateResponseMsg>'
                    + '</Body>'
                    + '</Envelope>'
                );
            } else {
                res.setBody('{"status": "success"}');
            }
            return res;
        }
    }
    
    @isTest
    static void testAfterInsertTrigger() {
        Test.setMock(HttpCalloutMock.class, new MockMarketingCloudCallout());
        Test.startTest();
        
        Contact testContact = [SELECT Id, Email FROM Contact WHERE Email = 'test2@example.com' LIMIT 1];
        Id emailPrefRecordTypeId = Schema.SObjectType.Marketing_Preference__c.getRecordTypeInfosByDeveloperName().get('Email_Preferences').getRecordTypeId();
        Marketing_Preference__c newMP = new Marketing_Preference__c(
            Contact__c = testContact.Id,
            Unsubscribed_EDM__c = true,
            RecordTypeId = emailPrefRecordTypeId
        );
        insert newMP;
        
        Test.stopTest();
        
        System.assertEquals(1, [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable' AND ApexClass.Name = 'MarketingPreferenceSyncHandler']);
    }

    @isTest
    static void testAfterUpdateTrigger() {
        Test.setMock(HttpCalloutMock.class, new MockMarketingCloudCallout());
        
        Contact testContact = [SELECT Id, Email FROM Contact WHERE Email = 'test@example.com' LIMIT 1];
        Marketing_Preference__c mp = [SELECT Id, Fundraising_and_Appeal_EDM_Opt_In__c FROM Marketing_Preference__c WHERE Contact__c = :testContact.Id LIMIT 1];
        
        Test.startTest();
        
        mp.Fundraising_and_Appeal_EDM_Opt_In__c	 = true;
        update mp;
        
        Test.stopTest();
        
        System.assertEquals(1, [SELECT COUNT() FROM AsyncApexJob WHERE JobType = 'Queueable' AND ApexClass.Name = 'MarketingPreferenceSyncHandler']);
    }

    @isTest
    static void testRetrieveListIDs() {
        Test.setMock(HttpCalloutMock.class, new MockMarketingCloudCallout());

        MarketingPreferenceSyncHandler handler = new MarketingPreferenceSyncHandler(new Map<Marketing_Preference__c, List<String>>());

        Test.startTest();
        Map<String, String> listIDs = handler.retrieveListIDs();
        Test.stopTest();

        System.assertEquals(1, listIDs.size(), 'One list ID should be retrieved');
        System.assertEquals('123456', listIDs.get('Test List'), 'The ID for "Test List" should be 1');
    }

    @isTest
    static void testFormatListName() {
        String formattedName = MarketingPreferenceSyncHandler.formatListName('fundraising_and_appeal');
        System.assertEquals('Fundraising and Appeals', formattedName, 'The formatted list name should be correct');
    }
}