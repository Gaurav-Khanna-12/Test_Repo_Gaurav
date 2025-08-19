global class CleanMarketingPreferencesBatch implements Database.Batchable<AggregateResult>, Schedulable {
    
    // Start method
    global Iterable<AggregateResult> start(Database.BatchableContext bc) {
        return [SELECT Contact__c 
                FROM Marketing_Preference__c 
                GROUP BY Contact__c 
                HAVING COUNT(Id) > 1];
    }
    
    // Process each result (each representing one Contact with duplicate records)
    global void execute(Database.BatchableContext bc, List<AggregateResult> scope) {
        List<Marketing_Preference__c> prefsToUpdate = new List<Marketing_Preference__c>();
        List<Marketing_Preference__c> prefsToDelete = new List<Marketing_Preference__c>();
        
        // Retrieve the RecordTypeId for Email_Preferences
        Id emailPrefRecordTypeId = Schema.SObjectType.Marketing_Preference__c
            .getRecordTypeInfosByDeveloperName()
            .get('Email_Preferences').getRecordTypeId();
        
        for (AggregateResult ar : scope) {
            Id contactId = (Id) ar.get('Contact__c');
            
            System.debug('Processing contact: ' + contactId);
            
            // Query all Marketing Preferences for this Contact
            List<Marketing_Preference__c> prefs = [SELECT Id, RecordTypeId, CreatedDate 
                                                   FROM Marketing_Preference__c 
                                                   WHERE Contact__c = :contactId 
                                                   ORDER BY CreatedDate ASC];
            
            System.debug('Prefs: ' + prefs);
            
            if (prefs.size() > 1) {
                Marketing_Preference__c keeper;
                
                // Prefer a record with a null RecordTypeId (assumed to be the original)
                keeper = null;
                for (Marketing_Preference__c mp : prefs) {
                    if (mp.RecordTypeId == null) {
                        if (keeper == null || mp.CreatedDate < keeper.CreatedDate) {
                            keeper = mp;
                            System.debug('Keeper: ' + keeper);
                        }
                    }
                }
                
                // If none have a null RecordTypeId, pick the oldest record as keeper.
                if (keeper == null) {
                    keeper = prefs[0];
                }
                
                // If the keeper doesn't have the correct record type, update it.
                if (keeper.RecordTypeId != emailPrefRecordTypeId) {
                    keeper.RecordTypeId = emailPrefRecordTypeId;
                    prefsToUpdate.add(keeper);
                    System.debug('Keeper with updated record type: ' + keeper);
                }
                
                // Mark all other records for deletion.
                for (Marketing_Preference__c mp : prefs) {
                    if (mp.Id != keeper.Id) {
                        prefsToDelete.add(mp); 
                        System.debug('Delete: ' + mp);
                    }
                }
            }
        }
        
        if (!prefsToUpdate.isEmpty()) {
            update prefsToUpdate;
        }
        if (!prefsToDelete.isEmpty()) {
            delete prefsToDelete;
        }
    }
    
    global void finish(Database.BatchableContext bc) {
        System.debug('Duplicate Marketing Preference cleanup complete.');
    }
    
    // Schedulable interface method to allow scheduling this cleanup if desired.
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new CleanMarketingPreferencesBatch());
    }
}