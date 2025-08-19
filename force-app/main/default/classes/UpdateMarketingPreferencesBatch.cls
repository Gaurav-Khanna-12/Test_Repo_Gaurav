/*********************************************************************************************************************************************
* @Name         UpdateMarketingPreferencesBatch
* @Author       Daniel Reyes
* @Date         9/12/2024
* @Description  This batch class retrieves newly registered Funraisin participants, eligible volunteers, and qualifying family members. For each 
                matching Contact, it checks if an "Email_preferences" Marketing Preference record already exists. If so, it updates it when there’s
                a new event registration; if not, it creates a new one with the appropriate opt-in fields set. 
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       9/12/2024         Initial Creation   
*  1.1             Daniel Reyes       27/02/2025        Refactor to handle salesforce SQL limits. 
*  1.2             Daniel Reyes       03/03/2025        Move callouts to execute method so they can be batched.
*  1.3 			   Daniel Reyes       26/05/2025        Add support for Check_Marketing_Preference__c = true flag on contact.
*********************************************************************************************************************************************/
global class UpdateMarketingPreferencesBatch implements Database.Batchable<UpdateMarketingPreferencesBatch.MarketingPrefWrapper>, Database.AllowsCallouts, Schedulable {

    // Wrapper class for Funraisin API participant data
    global class FunraisinParticipantWrapper {
        public String memberId;
        public String email;
        public String firstName;
        public String lastName;

        public FunraisinParticipantWrapper(Map<String, Object> dataMap) {
            this.memberId = (String)dataMap.get('member_id');
            this.email = (String)dataMap.get('m_email');
            this.firstName = (String)dataMap.get('m_fname');
            this.lastName = (String)dataMap.get('m_lname');
        }
    }

    // Wrapper for records we’ll process in the batch execute.
    global class MarketingPrefWrapper {
        public Marketing_Preference__c pref;
        public String sourceType;      // 'Funraisin', 'Volunteer', 'Family', 'General'
        public String memberId;        // Only applicable for Funraisin records that need callout check.
        public String constituentTypes; // To pass along constituent type info if needed.

        public MarketingPrefWrapper(Marketing_Preference__c pref, String sourceType, String memberId, String constituentTypes) {
            this.pref = pref;
            this.sourceType = sourceType;
            this.memberId = memberId;
            this.constituentTypes = constituentTypes;
        }
    }

    // The start method now gathers all the data and builds a list of MarketingPrefWrapper instances.
    global Iterable<MarketingPrefWrapper> start(Database.BatchableContext bc) {
        List<MarketingPrefWrapper> wrapperList = new List<MarketingPrefWrapper>();

        // Retrieve Funraisin participants from API
        List<FunraisinParticipantWrapper> funraisinParticipants = getFunraisinParticipants();

        // Build a set of external IDs from Funraisin participants (ExternalId = firstName+lastName+email)
        Set<String> funraisinExternalIds = new Set<String>();
        for (FunraisinParticipantWrapper participant : funraisinParticipants) {
            funraisinExternalIds.add(participant.firstName + participant.lastName + participant.email);
        }

        // Bulk query contacts matching Funraisin participants by External_ID__c
        Map<String, Contact> funraisinContactsByExternalId = new Map<String, Contact>();
        if (!funraisinExternalIds.isEmpty()) {
            for (Contact c : [
                SELECT Id, External_ID__c, Constituent_Types__c
                FROM Contact
                WHERE External_ID__c IN :funraisinExternalIds
            ]) {
                funraisinContactsByExternalId.put(c.External_ID__c, c);
            }
        }

        // Query other groups of contacts
        List<Contact> volunteerContacts = [
            SELECT Id, RecordType.Name, Volunteer_Eligible__c, Constituent_Types__c  
            FROM Contact 
            WHERE RecordType.Name = 'Volunteer' 
              AND (Volunteer_Eligible__c != 'Not a volunteer' OR Constituent_Types__c INCLUDES ('Corporate Volunteer')) 
              AND (CreatedDate = LAST_N_DAYS:2 OR Check_Marketing_Preference__c = true)
        ];

        List<Contact> familyContacts = [
            SELECT Id, RecordType.Name, FamilyMemberStatus__c, Account.Start_Date__c, HasOptedOutOfEmail 
            FROM Contact 
            WHERE RecordType.Name = 'Family Member' 
              AND FamilyMemberStatus__c LIKE '%Adult%' 
              AND HasOptedOutOfEmail = false 
              AND (Account.Start_Date__c = LAST_N_DAYS:2 OR Check_Marketing_Preference__c = true)
        ];

        List<Contact> generalContacts = [
            SELECT Id, RecordType.Name, FamilyMemberStatus__c, Account.Start_Date__c, HasOptedOutOfEmail, Constituent_Types__c 
            FROM Contact 
            WHERE RecordType.Name = 'General Contact' 
              AND Constituent_Types__c INCLUDES('Health Professional','School Contact') 
              AND HasOptedOutOfEmail = false 
              AND (CreatedDate = LAST_N_DAYS:2 OR Check_Marketing_Preference__c = true)
        ];

        // Collect all Contact IDs from the above queries (including Funraisin matches)
        Set<Id> allContactIds = new Set<Id>();
        for (Contact vol : volunteerContacts) { allContactIds.add(vol.Id); }
        for (Contact fam : familyContacts) { allContactIds.add(fam.Id); }
        for (Contact gen : generalContacts) { allContactIds.add(gen.Id); }
        for (String extId : funraisinExternalIds) {
            if (funraisinContactsByExternalId.containsKey(extId)) {
                allContactIds.add(funraisinContactsByExternalId.get(extId).Id);
            }
        }

        // Bulk query any existing marketing preferences for these contacts
        Map<Id, Marketing_Preference__c> existingPrefsMap = new Map<Id, Marketing_Preference__c>();
        if (!allContactIds.isEmpty()) {
            for (Marketing_Preference__c pref : [
                SELECT Id, Contact__c, Regular_Giving_EDM_Opt_In__c
                FROM Marketing_Preference__c
                WHERE Contact__c IN :allContactIds 
                  AND (RecordType.DeveloperName = 'Email_Preferences' OR RecordTypeId = null)
            ]) {
                existingPrefsMap.put(pref.Contact__c, pref);
            }
        }

        // Process Funraisin participants
        for (FunraisinParticipantWrapper participant : funraisinParticipants) {
            String extId = participant.firstName + participant.lastName + participant.email;
            Contact c = funraisinContactsByExternalId.get(extId);
            if (c != null) {
                Marketing_Preference__c existingPref = existingPrefsMap.get(c.Id);
                if (existingPref != null) {
                    // For existing marketing preference, require callout check.
                    wrapperList.add(new MarketingPrefWrapper(existingPref, 'Funraisin', participant.memberId, c.Constituent_Types__c));
                } else {
                    // Create new marketing preference without a callout.
                    Marketing_Preference__c newPref = createMarketingPreference(c.Id, 'Funraisin', c.Constituent_Types__c);
                    wrapperList.add(new MarketingPrefWrapper(newPref, 'Funraisin', null, c.Constituent_Types__c));
                }
            }
        }

        // Process Volunteer contacts
        for (Contact volunteer : volunteerContacts) {
            if (existingPrefsMap.get(volunteer.Id) == null) {
                Marketing_Preference__c newPref = createMarketingPreference(volunteer.Id, 'Volunteer', volunteer.Constituent_Types__c);
                wrapperList.add(new MarketingPrefWrapper(newPref, 'Volunteer', null, volunteer.Constituent_Types__c));
            }
        }

        // Process Family Member contacts
        for (Contact family : familyContacts) {
            if (existingPrefsMap.get(family.Id) == null) {
                Marketing_Preference__c newPref = createMarketingPreference(family.Id, 'Family', null);
                wrapperList.add(new MarketingPrefWrapper(newPref, 'Family', null, null));
            }
        }

        // Process General contacts
        for (Contact general : generalContacts) {
            if (existingPrefsMap.get(general.Id) == null) {
                Marketing_Preference__c newPref = createMarketingPreference(general.Id, 'General', general.Constituent_Types__c);
                wrapperList.add(new MarketingPrefWrapper(newPref, 'General', null, general.Constituent_Types__c));
            }
        }

        return wrapperList;
    }

    // The execute method now processes each record in its own transaction.
    global void execute(Database.BatchableContext bc, List<MarketingPrefWrapper> scope) {
        List<Marketing_Preference__c> prefsToUpsert = new List<Marketing_Preference__c>();
        Set<Id> processedContactIds = new Set<Id>();

        for (MarketingPrefWrapper mpw : scope) {
            // Add contact to list for later processing.
            processedContactIds.add(mpw.pref.Contact__c);
            // For Funraisin records with an existing preference, perform the callout check.
            if (mpw.sourceType == 'Funraisin' && mpw.memberId != null) {
                if (isNewlyRegisteredToEvent(mpw.memberId)) {
                    mpw.pref = updateMarketingPreference(mpw.pref, 'Funraisin', mpw.constituentTypes);
                    prefsToUpsert.add(mpw.pref);
                }
                // If the callout returns false, we don't update that record.
            } else {
                // For all other records (including new Funraisin preferences and non-Funraisin records), just add them.
                prefsToUpsert.add(mpw.pref);
            }
        }
        if (!prefsToUpsert.isEmpty()) {
            upsert prefsToUpsert;
        }
        
        //Clear the Check_Marketing_Preference__c flag on every Contact we just processed
        if (!processedContactIds.isEmpty()) {
            List<Contact> contactsToClear = [
                SELECT Id, Check_Marketing_Preference__c
                FROM Contact
                WHERE Check_Marketing_Preference__c = true AND Id IN :processedContactIds
            ];
            for (Contact c : contactsToClear) {
                c.Check_Marketing_Preference__c = false;
            }
            update contactsToClear;
        }
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('**** Batch job completed.');
    }

    global void execute(SchedulableContext sc) {
        Database.executeBatch(new UpdateMarketingPreferencesBatch(), 50);
    }

    // -------------------------
    // API call and helper methods
    // -------------------------

    private List<FunraisinParticipantWrapper> getFunraisinParticipants() {
        List<FunraisinParticipantWrapper> participantsList = new List<FunraisinParticipantWrapper>();
        DateTime dt = DateTime.newInstance(Date.today().addDays(-2), Time.newInstance(0, 0, 0, 0));
        String dateFrom = dt.formatGmt('yyyy-MM-dd');

        String funraisinApiUrl = 'callout:FunraisinAPI/api/participants/?format=json&date_from=' + dateFrom;
        HttpRequest req = new HttpRequest();
        req.setEndpoint(funraisinApiUrl);
        req.setMethod('GET');
        try {
            HttpResponse res = new Http().send(req);
            if (res.getStatusCode() == 200) {
                Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                List<Object> participants = (List<Object>) jsonResponse.get('data');
                for (Object obj : participants) {
                    Map<String, Object> participantData = (Map<String, Object>) obj;
                    FunraisinParticipantWrapper participant = new FunraisinParticipantWrapper(participantData);
                    participantsList.add(participant);
                }
            }
        } catch (Exception e) {
            System.debug('Error during Funraisin API call: ' + e.getMessage());
        }
        return participantsList;
    }

    private Marketing_Preference__c createMarketingPreference(Id contactId, String sourceType, String constituentTypes) {
        Id emailPrefRecordTypeId = Schema.SObjectType.Marketing_Preference__c.getRecordTypeInfosByDeveloperName()
            .get('Email_Preferences').getRecordTypeId();

        Marketing_Preference__c preference = new Marketing_Preference__c(
            Contact__c = contactId,
            RecordTypeId = emailPrefRecordTypeId
        );
        
        boolean isCorporate = false;

        // Set Cancer Support EDM for general contacts if constituent types indicate so
        if (constituentTypes != null) {
            List<String> constituentValues = constituentTypes.split(';');
            if (constituentValues.contains('Health Professional') || constituentValues.contains('School Contact')) {
                preference.Cancer_Support_EDM_Opt_In__c = true;
            }
            
            if (constituentValues.contains('Corporate Volunteer')) {
                isCorporate = true;
            }
        }
        
        // If a Corporate Volunteer
        if (isCorporate) {
            preference.Volunteer_EDM_Opt_In__c = true;
            return preference;
        }

        // Set general marketing preferences
        preference.Regular_Giving_EDM_Opt_In__c = true;
        preference.Fundraising_and_Appeal_EDM_Opt_In__c = true;
        preference.Motoring_Events_EDM_Opt_In__c = true;
        preference.Newsletter_EDM_Opt_In__c = true;
        preference.Physical_Challenges_EDM_Opt_In__c = true;
        preference.Raffles_and_Competitions_EDM_Opt_In__c = true;
        preference.Bequests_EDM_Opt_In__c = true;

        // Additional settings for Volunteer or Family contacts
        if (sourceType == 'Volunteer') {
            preference.Volunteer_EDM_Opt_In__c = true;
            preference.Cancer_Support_EDM_Opt_In__c = true;
        } else if (sourceType == 'Family') {
            preference.Cancer_Support_EDM_Opt_In__c = true;
            preference.Family_EDM_Opt_In__c = true;
        }
        
        return preference;
    }

    private Marketing_Preference__c updateMarketingPreference(Marketing_Preference__c preference, String sourceType, String constituentTypes) {
        Id emailPrefRecordTypeId = Schema.SObjectType.Marketing_Preference__c.getRecordTypeInfosByDeveloperName()
            .get('Email_Preferences').getRecordTypeId();
        
        // Update Cancer Support EDM preference based on constituent types
        if (constituentTypes != null) {
            List<String> constituentValues = constituentTypes.split(';');
            if (constituentValues.contains('Health Professional') || constituentValues.contains('School Contact')) {
                preference.Cancer_Support_EDM_Opt_In__c = true;
            }
        }

        // Update general marketing preferences
        preference.Regular_Giving_EDM_Opt_In__c = true;
        preference.Fundraising_and_Appeal_EDM_Opt_In__c = true;
        preference.Motoring_Events_EDM_Opt_In__c = true;
        preference.Newsletter_EDM_Opt_In__c = true;
        preference.Physical_Challenges_EDM_Opt_In__c = true;
        preference.Raffles_and_Competitions_EDM_Opt_In__c = true;
        preference.Bequests_EDM_Opt_In__c = true;

        if (sourceType == 'Volunteer') {
            preference.Volunteer_EDM_Opt_In__c = true;
            preference.Cancer_Support_EDM_Opt_In__c = true;
        } else if (sourceType == 'Family') {
            preference.Cancer_Support_EDM_Opt_In__c = true;
            preference.Family_EDM_Opt_In__c = true;
        }
        preference.RecordTypeId = emailPrefRecordTypeId;
        return preference;
    }

    global Boolean isNewlyRegisteredToEvent(String memberId) {
        String funraisinApiUrl = 'callout:FunraisinAPI/api/participantsevents?member_id=' + memberId + '&format=json';
        HttpRequest req = new HttpRequest();
        req.setEndpoint(funraisinApiUrl);
        req.setMethod('GET');
        try {
            HttpResponse res = new Http().send(req);
            if (res.getStatusCode() == 200) {
                Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                List<Object> events = (List<Object>) jsonResponse.get('data');

                if (events != null && !events.isEmpty()) {
                    for (Object obj : events) {
                        Map<String, Object> eventData = (Map<String, Object>) obj;
                        String dateCreatedString = (String) eventData.get('date_created');
                        if (dateCreatedString != null) {
                            DateTime dateCreatedAEDT = DateTime.valueOf(dateCreatedString);
                            DateTime dateCreatedUTC = dateCreatedAEDT.addHours(-11);
                            if (dateCreatedUTC >= DateTime.now().addDays(-1)) {
                                return true;
                            }
                        }
                    }
                }
            }
        } catch (Exception e) {
            System.debug('Error during Funraisin API call: ' + e.getMessage());
        }
        return false;
    }
}