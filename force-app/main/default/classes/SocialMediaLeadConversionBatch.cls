/********************************************************************************************************************************
* @Name         SocialMediaLeadConversionBatch
* @Author       Daniel Reyes
* @Date         6/3/2025
* @Description  A batch class to convert leads which have a record type "Social_Media_Leads" which are inserted by Lead Capture
*               from Meta. The leads are automatically converted so that they are available as contacts for journeys within
*               marketing cloud.
********************************************************************************************************************************* 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.1             Daniel Reyes       6/3/2025           Initial version
********************************************************************************************************************************/

global class SocialMediaLeadConversionBatch implements Database.Batchable<SObject>, Schedulable {

    // Schedulable entry point
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new SocialMediaLeadConversionBatch(), 100);
    }
    
    // The start method queries unconverted leads of record type Social_Media_Leads created in the last day.
    global Database.QueryLocator start(Database.BatchableContext BC) {
        // Get the RecordTypeId for Social_Media_Leads
        Id recTypeId = [SELECT Id FROM RecordType 
                        WHERE SObjectType = 'Lead' 
                          AND DeveloperName = 'Social_Media_Leads' 
                        LIMIT 1].Id;
                        
        // Query Leads that are not yet converted and created in the last 1 day.
        return Database.getQueryLocator([
            SELECT Id, FirstName, LastName, Email, Phone, LeadSource,
                   Street, City, State, PostalCode, Country,
                   Lead_Variable_1__c, Lead_Variable_2__c, Lead_Variable_3__c
            FROM Lead
            WHERE RecordTypeId = :recTypeId
              AND IsConverted = false
              AND CreatedDate = LAST_N_DAYS:1
        ]);
    }
    
    // The execute method loops through each lead in the batch,
    // converts it using Database.convertLead, updates the Contact with proper field mappings,
    // and then updates the CampaignMember records.
    global void execute(Database.BatchableContext BC, List<Lead> scope) {
        // Get the conversion status value (the MasterLabel on a LeadStatus record where IsConverted=true)
        LeadStatus convStatus = [SELECT MasterLabel FROM LeadStatus WHERE IsConverted = true and MasterLabel = 'Converted' LIMIT 1];
        
        // Lists to gather Contact and CampaignMember records for DML
        List<Contact> contactsToUpdate = new List<Contact>();
        List<CampaignMember> campaignMembersToUpdate = new List<CampaignMember>();
        
        // For each lead, perform conversion and then update related records
        for (Lead ld : scope) {
            try {
                
                ld.Company = ld.LastName + ' Household';
                update ld;
                
                // Create and configure the LeadConvert instance
                Database.LeadConvert lc = new Database.LeadConvert();
                lc.setLeadId(ld.Id);
                lc.setConvertedStatus(convStatus.MasterLabel);
                lc.setDoNotCreateOpportunity(true);
                
                // Convert the lead
                Database.LeadConvertResult lcr = Database.convertLead(lc);
                
                if (lcr.isSuccess()) {
                    Id newContactId = lcr.getContactId();
                    
                    // Update the Contact with the mapped fields
                    Contact cUpdate = new Contact(
                        Id = newContactId,
                        LeadSource = ld.LeadSource
                    );
            
                    contactsToUpdate.add(cUpdate);
                    
                    // Query existing CampaignMember records for this Lead.
                    // When a lead is converted, Salesforce can automatically update campaign membership,
                    // but to map additional custom fields we retrieve and update them manually.
                    List<CampaignMember> cms = [
                        SELECT Id, CampaignId, LeadId, ContactId, 
                               Variable_1__c, Variable_2__c, Variable_3__c
                        FROM CampaignMember
                        WHERE ContactId = :newContactId
                    ];
                    
                    for (CampaignMember cm : cms) {                        
                        // Map the lead’s custom variables to the campaign member.
                        cm.Variable_1__c = ld.Lead_Variable_1__c;
                        cm.Variable_2__c = ld.Lead_Variable_2__c;
                        cm.Variable_3__c = ld.Lead_Variable_3__c;
                        
                        campaignMembersToUpdate.add(cm);
                    }
                }
            } catch (Exception ex) {
                // Log the exception.
                System.debug('Error converting Lead Id ' + ld.Id + ': ' + ex.getMessage());
            }
        }
        
        // Perform DML updates outside the loop to stay within governor limits.
        if (!contactsToUpdate.isEmpty()) {
            update contactsToUpdate;
        }
        if (!campaignMembersToUpdate.isEmpty()) {
            update campaignMembersToUpdate;
        }
    }
    
    global void finish(Database.BatchableContext BC) {
        System.debug('SocialMediaLeadConversionBatch finished.');
    }
}