/*********************************************************************************************************************************************
* @Name         ContactVolunteerTypeHandler
* @Author       Daniel Reyes
* @Date         5/11/2024
* @Description  The ContactVolunteerTypeHandler class processes updates to the Volunteer_Types__c and Volunteer_Types_Training__c fields on 
*               Contact records based on changes to associated Volunteer_Type__c records. It updates the Contact to reflect active volunteer 
*               types in Volunteer_Types__c and all non-inactive types in Volunteer_Types_Training__c. 
*               The class is designed to be called from a trigger on Volunteer_Type__c for after-insert, after-update, and after-delete events.
*
* @Implements   None
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       5/11/2024          Initial Creation                                                      
*********************************************************************************************************************************************/

public class ContactVolunteerTypeHandler {
    public static Boolean wasHandlerExecuted = false;

    public static void updateVolunteerTypes(Set<Id> contactIds) {
        wasHandlerExecuted = false;

        if (contactIds.isEmpty()) return;

        List<Contact> contactsToUpdate = new List<Contact>();

        for (Contact contact : [SELECT Id, Email, Volunteer_Types__c, Volunteer_Types_Training__c,
                                (SELECT Id, Volunteer_Type__c, Volunteer_Status__c, Start_Date__c, End_Date__c
                                 FROM Volunteers_Type__r 
                                 //WHERE Start_Date__c <= :Date.today() 
                                 //  AND (End_Date__c = NULL OR End_Date__c >= :Date.today())
                                 )
                                FROM Contact
                                WHERE Id IN :contactIds]) {
			
                                    
            Set<String> activeVolunteerTypes = new Set<String>();
            Set<String> allNonInactiveTypes = new Set<String>();

            for (Volunteer_Type__c volunteerType : contact.Volunteers_Type__r) {
                // Add all non-Inactive types to allNonInactiveTypes
                if (volunteerType.Volunteer_Status__c != 'Inactive') {
                    allNonInactiveTypes.add(volunteerType.Volunteer_Type__c);
                }

                // Only add 'Active' types to activeVolunteerTypes
                if (volunteerType.Volunteer_Status__c == 'Active') {
                    activeVolunteerTypes.add(volunteerType.Volunteer_Type__c);
                }
            }
                                    
            System.debug('Volunteer Types: '+ contact.Volunteer_Types__c);
            System.debug('Volunteer Training Types: '+ contact.Volunteer_Types_Training__c);

            // Assign the collected values to the Contact fields
            contact.Volunteer_Types__c = activeVolunteerTypes.isEmpty() ? '' : String.join(new List<String>(activeVolunteerTypes), ';');
            contact.Volunteer_Types_Training__c = allNonInactiveTypes.isEmpty() ? '' : String.join(new List<String>(allNonInactiveTypes), ';');
            
            System.debug('Volunteer Types: '+ contact.Volunteer_Types__c);
            System.debug('Volunteer Training Types: '+ contact.Volunteer_Types_Training__c);

            contactsToUpdate.add(contact);
        }

        if (!contactsToUpdate.isEmpty()) {
            try {
                update contactsToUpdate;
                wasHandlerExecuted = true;
            } catch (DmlException ex) {
                System.debug('DML Exception: ' + ex.getMessage());
            }
        }
    }
}



/*
public class ContactVolunteerTypeHandler {
    public static Boolean wasHandlerExecuted = false;

    public static void updateVolunteerTypes(Set<Id> contactIds) {
        wasHandlerExecuted = false;

        System.debug('Contact IDs received: ' + contactIds);

        if (contactIds.isEmpty()) {
            System.debug('No Contact IDs found to process.');
            return;
        }

        List<Contact> contactsToUpdate = new List<Contact>();

        for (Contact contact : [SELECT Id, Volunteer_Types__c, Volunteer_Types_Training__c,
                                (SELECT Id, Volunteer_Type__c, Volunteer_Status__c, Start_Date__c, End_Date__c
                                 FROM Volunteers_Type__r 
                                 WHERE Start_Date__c <= :Date.today() 
                                   AND (End_Date__c = NULL OR End_Date__c >= :Date.today()))
                                FROM Contact
                                WHERE Id IN :contactIds]) {

            System.debug('Processing Contact ID: ' + contact.Id);

            Set<String> activeVolunteerTypes = new Set<String>();
            Set<String> allVolunteerTypes = new Set<String>();

            for (Volunteer_Type__c volunteerType : contact.Volunteers_Type__r) {
                allVolunteerTypes.add(volunteerType.Volunteer_Type__c);
                System.debug('Volunteer Type: ' + volunteerType.Volunteer_Type__c + ', Status: ' + volunteerType.Volunteer_Status__c);

                if (volunteerType.Volunteer_Status__c == 'Active') {
                    activeVolunteerTypes.add(volunteerType.Volunteer_Type__c);
                }
            }

            List<String> activeTypesList = new List<String>(activeVolunteerTypes);
            List<String> allTypesList = new List<String>(allVolunteerTypes);

            contact.Volunteer_Types__c = (activeTypesList.isEmpty()) ? '' : String.join(activeTypesList, ';');
            contact.Volunteer_Types_Training__c = (allTypesList.isEmpty()) ? '' : String.join(allTypesList, ';');

            System.debug('Final Volunteer_Types__c to update: ' + contact.Volunteer_Types__c);
            System.debug('Final Volunteer_Types_Training__c to update: ' + contact.Volunteer_Types_Training__c);

            contactsToUpdate.add(contact);
        }

        System.debug('Prepared Contacts for update: ' + contactsToUpdate.size());

        if (!contactsToUpdate.isEmpty()) {
            try {
                update contactsToUpdate;
                System.debug('Contacts updated successfully.');
                wasHandlerExecuted = true;
            } catch (DmlException ex) {
                System.debug('DML Exception during update: ' + ex.getMessage());
            }
        } else {
            System.debug('No Contacts found to update.');
        }
    }
}
*/


/*
public class ContactVolunteerTypeHandler {

    public static void updateVolunteerTypes(Set<Id> contactIds) {
        if (contactIds.isEmpty()) return;

        List<Contact> contactsToUpdate = new List<Contact>();

        for (Contact contact : [SELECT Id, Volunteer_Types__c, Volunteer_Types_Training__c,
                                (SELECT Id, Volunteer_Type__c, Volunteer_Status__c, Start_Date__c, End_Date__c
                                 FROM Volunteers_Type__r 
                                 WHERE Start_Date__c <= :Date.today() 
                                   AND (End_Date__c = NULL OR End_Date__c >= :Date.today()))
                                FROM Contact
                                WHERE Id IN :contactIds]) {

            Set<String> activeVolunteerTypes = new Set<String>();
            Set<String> allVolunteerTypes = new Set<String>();

            for (Volunteer_Type__c volunteerType : contact.Volunteers_Type__r) {
                allVolunteerTypes.add(volunteerType.Volunteer_Type__c);
                
                // Add debug logs for volunteer type status
                System.debug('Volunteer Type: ' + volunteerType.Volunteer_Type__c + ', Status: ' + volunteerType.Volunteer_Status__c);

                if (volunteerType.Volunteer_Status__c == 'Active') {
                    activeVolunteerTypes.add(volunteerType.Volunteer_Type__c);
                }
            }

            // Add debug logs for both sets
            System.debug('Active Volunteer Types: ' + activeVolunteerTypes);
            System.debug('All Volunteer Types: ' + allVolunteerTypes);

            // Set values to the multi-select picklist fields as semicolon-separated strings
            contact.Volunteer_Types__c = (activeVolunteerTypes.isEmpty()) ? '' : String.join(new List<String>(activeVolunteerTypes), ';');
            contact.Volunteer_Types_Training__c = (allVolunteerTypes.isEmpty()) ? '' : String.join(new List<String>(allVolunteerTypes), ';');

            System.debug('Setting Volunteer_Types__c to: ' + contact.Volunteer_Types__c);
            System.debug('Setting Volunteer_Types_Training__c to: ' + contact.Volunteer_Types_Training__c);

            contactsToUpdate.add(contact);
        }

        if (!contactsToUpdate.isEmpty()) {
            try {
                update contactsToUpdate;
                System.debug('Contacts updated successfully.');
            } catch(DmlException ex) {
                System.debug('DML Exception: ' + ex.getMessage());
            }
        }
    }
}
*/