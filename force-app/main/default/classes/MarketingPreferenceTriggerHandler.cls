public class MarketingPreferenceTriggerHandler {

    private static final String MCC = '005Ob000002WMyjIAG';
    List<String> optFields = retrieveOptFields();

    public static void run() {
        switch on Trigger.operationType {
            when AFTER_INSERT {
                MarketingPreferenceTriggerHandler.checkOptChanges();
            }
            when AFTER_UPDATE {
                MarketingPreferenceTriggerHandler.checkOptChanges();
            }
            when else {
                return;
            }
        }
    }

    /**
     *  @description given a list of Marketing Preferences, check for any changes to sync to Marketing Cloud
     */
    public static void checkOptChanges() {
        List<String> optFields = retrieveOptFields();
        Map<Id, Marketing_Preference__c> oldMPs = Trigger.oldMap != null ? (Map<Id, Marketing_Preference__c>)Trigger.oldMap : new Map<Id, Marketing_Preference__c>();

        Map<Marketing_Preference__c, List<String>> updateSubscription = new Map<Marketing_Preference__c, List<String>>();
        for (Marketing_Preference__c mp : (List<Marketing_Preference__c>)Trigger.new) {
            Marketing_Preference__c oldMP = oldMPs.get(mp.Id);
            for (String f : optFields) {
                if (((oldMP == null && mp.get(f) == true) || (oldMP != null && oldMP.get(f) != mp.get(f))) && mp.LastModifiedById != MCC) {
                    // add or update to the dictionary
                    if (!updateSubscription.containsKey(mp)) {
                        List<String> optedOut = new List<String>{f};
                        updateSubscription.put(mp, optedOut);
                    }

                    else {
                        List<String> existingOptedOut = updateSubscription.get(mp);
                        existingOptedOut.add(f);
                        updateSubscription.put(mp, existingOptedOut);
                    }
                }
            }
        }

        if (updateSubscription.size() != 0) {
            System.enqueueJob(new MarketingPreferenceSyncHandler(updateSubscription));
        }
    }

    /**
     *  @description retrieve all opt fields associated with Marketing Preference
     */
    public static List<String> retrieveOptFields() {
        List<String> optFields = new List<String>();
        Set<String> fieldSet = Schema.getGlobalDescribe().get('Marketing_Preference__c').getDescribe().fields.getMap().keySet();
        for (String f : fieldSet) {
            if (f.contains('opt_in__c') || f == 'unsubscribed_edm__c') {
                optFields.add(f);
            }
        }

        return optFields;
    }
}