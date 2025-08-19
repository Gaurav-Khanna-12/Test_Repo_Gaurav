/********************************************************************************************************************************
* @Name         SocialMediaLeadConversionBatchTest
* @Author       Daniel Reyes
* @Date         6/3/2025
* @Description  A test class to test SocialMediaLeadConversionBatchTest.
********************************************************************************************************************************* 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.1             Daniel Reyes       6/3/2025           Initial version
********************************************************************************************************************************/

@isTest
private class SocialMediaLeadConversionBatchTest {
    
    static testMethod void testBatchConversion() {
        // Retrieve the record type Id for Social_Media_Leads.
        Map<String, Schema.RecordTypeInfo> rtMap = Schema.SObjectType.Lead.getRecordTypeInfosByDeveloperName();
        System.assert(rtMap.containsKey('Social_Media_Leads'), 'RecordType Social_Media_Leads not found.');
        Id socialMediaRTId = rtMap.get('Social_Media_Leads').getRecordTypeId();
        
        // Create a test Campaign.
        Campaign testCampaign = new Campaign(
            Name = 'Test Campaign',
            IsActive = true
        );
        insert testCampaign;
        
        // Create a test Lead with the required fields and Social_Media_Leads record type.
        Lead testLead = new Lead(
            FirstName = 'Ada',
            LastName  = 'Lovelace',
            Company   = 'Acme Inc.', // Required field for Lead
            Email     = 'ada.lovelace@email.com',
            Phone     = '+5551234567',
            MobilePhone = '+5551234568',
            Street    = '123 Main St',
            City      = 'Metropolis',
            State     = 'NSW',
            PostalCode = '2000',
            Country   = 'Australia',
            LeadSource = 'Facebook',
            RecordTypeId = socialMediaRTId,
            Lead_Variable_1__c = 'Value1',
            Lead_Variable_2__c = 'Value2',
            Lead_Variable_3__c = 'Value3'
        );
        insert testLead;
        
        // Create a CampaignMember linking the Lead to the Campaign.
        CampaignMember cm = new CampaignMember(
            CampaignId = testCampaign.Id,
            LeadId     = testLead.Id
        );
        insert cm;
        
        // Run the batch job.
        Test.startTest();
            // You can execute the batch directly.
            SocialMediaLeadConversionBatch batchJob = new SocialMediaLeadConversionBatch();
            Database.executeBatch(batchJob, 100);
        Test.stopTest();
        
        // Verify that the lead was converted and a Contact was created with the proper mappings.
        Contact convContact = [SELECT Id, FirstName, LastName, Email, Phone, MobilePhone,
                                      MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry,
                                      LeadSource
                               FROM Contact
                               WHERE Email = :testLead.Email
                               LIMIT 1];
        
        System.assertEquals(testLead.FirstName, convContact.FirstName, 'FirstName should match.');
        System.assertEquals(testLead.LastName, convContact.LastName, 'LastName should match.');
        System.assertEquals(testLead.Email, convContact.Email, 'Email should match.');
        System.assertEquals(testLead.Phone, convContact.Phone, 'Phone should be mapped to ePhone.');
        System.assertEquals(testLead.MobilePhone, convContact.MobilePhone, 'Phone should be mapped to ePhone.');
        System.assertEquals(testLead.LeadSource, convContact.LeadSource, 'LeadSource should match.');
        System.assertEquals(testLead.Street, convContact.MailingStreet, 'MailingStreet should match.');
        System.assertEquals(testLead.City, convContact.MailingCity, 'MailingCity should match.');
        System.assertEquals(testLead.State, convContact.MailingState, 'MailingState should match.');
        System.assertEquals(testLead.PostalCode, convContact.MailingPostalCode, 'MailingPostalCode should match.');
        System.assertEquals(testLead.Country, convContact.MailingCountry, 'MailingCountry should match.');
        
        // Verify that the CampaignMember has been updated: LeadId should be cleared and ContactId populated.
        CampaignMember updatedCM = [SELECT Id, LeadId, ContactId, Variable_1__c, Variable_2__c, Variable_3__c
                                    FROM CampaignMember
                                    WHERE ContactId = :convContact.Id
                                    LIMIT 1];
        
        System.assertNotEquals(null, updatedCM.ContactId, 'CampaignMember ContactId should be set after conversion.');
        System.assertEquals(testLead.Lead_Variable_1__c, updatedCM.Variable_1__c, 'CampaignMember Variable_1__c should match.');
        System.assertEquals(testLead.Lead_Variable_2__c, updatedCM.Variable_2__c, 'CampaignMember Variable_2__c should match.');
        System.assertEquals(testLead.Lead_Variable_3__c, updatedCM.Variable_3__c, 'CampaignMember Variable_3__c should match.');
    }
}