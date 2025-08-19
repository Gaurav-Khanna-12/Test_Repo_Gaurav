/*********************************************************************************************************************************************
* @Name         ContactVolunteerTypeBatch
* @Author       Daniel Reyes
* @Date         6/11/2024
* @Description  The ContactVolunteerTypeBatch class processes Contact records in batches to update volunteer-related fields based on 
*               associated Volunteer_Type__c records. The batch retrieves eligible Contact records where Volunteer_Eligible__c is not 'Former', 
*               and for each contact, updates Volunteer_Types__c with active volunteer types and Volunteer_Types_Training__c with all non-inactive types.
*               This class is particularly useful for large data sets to ensure Contact records accurately reflect the latest volunteer statuses 
*               in a scalable manner.
*
* @Implements   Database.Batchable<SObject>
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes        6/11/2024         Initial version                                                    
*********************************************************************************************************************************************/

global class ContactVolunteerTypeBatch implements Database.Batchable<SObject>, Schedulable {

    global Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 'SELECT Id, Volunteer_Types__c, Volunteer_Types_Training__c FROM Contact WHERE Volunteer_Eligible__c != \'Former\' AND Volunteer_Eligible__c != \'Not a volunteer\' ';

        // Add LIMIT for testing in sandbox if needed
        if (Test.isRunningTest()) {
            query += ' LIMIT 1';
        }

        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext bc, List<Contact> scope) {
        Set<Id> contactIds = new Set<Id>();
        for (Contact c : scope) {
            contactIds.add(c.Id);
        }

        Map<Id, List<Volunteer_Type__c>> volunteerTypesByContact = new Map<Id, List<Volunteer_Type__c>>();
        for (Volunteer_Type__c vt : [
            SELECT Volunteer__c, Volunteer_Type__c, Volunteer_Status__c, Start_Date__c, End_Date__c 
            FROM Volunteer_Type__c 
            WHERE Volunteer__c IN :contactIds
        ]) {
            if (!volunteerTypesByContact.containsKey(vt.Volunteer__c)) {
                volunteerTypesByContact.put(vt.Volunteer__c, new List<Volunteer_Type__c>());
            }
            volunteerTypesByContact.get(vt.Volunteer__c).add(vt);
        }

        List<Contact> contactsToUpdate = new List<Contact>();
        for (Contact contact : scope) {
            Set<String> activeVolunteerTypes = new Set<String>();
            Set<String> allNonInactiveTypes = new Set<String>();

            if (volunteerTypesByContact.containsKey(contact.Id)) {
                for (Volunteer_Type__c volunteerType : volunteerTypesByContact.get(contact.Id)) {
                    if (volunteerType.Volunteer_Status__c != 'Inactive') {
                        allNonInactiveTypes.add(volunteerType.Volunteer_Type__c);
                    }
                    if (volunteerType.Volunteer_Status__c == 'Active') {
                        activeVolunteerTypes.add(volunteerType.Volunteer_Type__c);
                    }
                }
            }

            contact.Volunteer_Types__c = activeVolunteerTypes.isEmpty() ? '' : String.join(new List<String>(activeVolunteerTypes), ';');
            contact.Volunteer_Types_Training__c = allNonInactiveTypes.isEmpty() ? '' : String.join(new List<String>(allNonInactiveTypes), ';');
            System.debug(contact);
            System.debug('Volunteer Types: ' + contact.Volunteer_Types__c);
            System.debug('Volunteer Types Training: ' + contact.Volunteer_Types_Training__c);
			
            contactsToUpdate.add(contact);
        }

        if (!contactsToUpdate.isEmpty()) {
            try {
                update contactsToUpdate;
            } catch (DmlException ex) {
                System.debug('DML Exception: ' + ex.getMessage());
            }
        }
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('Batch process completed for ContactVolunteerTypeBatch.');
    }

    // Schedulable interface method to schedule the batch
    global void execute(SchedulableContext sc) {
        // Execute the batch with a specified batch size
        Database.executeBatch(new ContactVolunteerTypeBatch(), 200);
    }
}