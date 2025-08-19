/*********************************************************************************************************************************************
* @Name         FunraisinEventProfileUpdateBatch
* @Author       Daniel Reyes
* @Date         30/10/2024
* @Description  The FunraisinEventProfileUpdateBatch class is a batch Apex job that processes participant event records for active funraisin events.
*               It queries records from the Active_Events__c custom object, performs an HTTP callout to an external API to retrieve participant 
*               and fundraising data, and creates or updates Event_Profile__c records with the latest participant information.
*               The class also implements the Schedulable interface to allow scheduling the batch job for regular execution.
*
* @Implements   Database.Batchable<SObject>, Database.AllowsCallouts, Schedulable
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       30/10/2024         Initial Creation   
*  1.1             Daniel Reyes       1/11/2024          Bug fixes for related contact and campaign fetching. Temporary limit for live testing.
*  1.2             Daniel Reyes       14/11/2024         Updated start method to include participant data for more efficient processing.
*  1.3             Daniel Reyes       18/11/2024         Optimisations to allow the class to be run frequently instead of once per day.
															- Track last update date in active events to only retrieve created/modified since that date.
															- Locking mechanism in active event to prevent concurrent classes processing the same event.
															- Start method now checks if a concurrent class is running, and effectively does not provide data
																to run in execute() if already running.
*********************************************************************************************************************************************/

global class FunraisinEventProfileUpdateBatch implements Database.Batchable<ParticipantWrapper>, Database.AllowsCallouts, Schedulable {

    // Funraisin.co API Endpoint for Camp Quality Dedicated Instance
    private static final String API_URL = '/api/participantsevents?format=json&event_id=';  // Using relative path with named credential
    
    // Wrapper class used to store fields retrieved from Funraisin API.
    global class ParticipantWrapper {
        public Map<String, Object> participantData = new Map<String, Object>(); // New map to store only the necessary fields 
    
        // Constructor: initialize the participantData with only relevant fields
        public ParticipantWrapper(Map<String, Object> dataMap, String eventId) {
            // Store only the relevant fields
            participantData.put('member_id', dataMap.get('member_id'));
            participantData.put('total_distance', dataMap.get('total_distance'));
            participantData.put('m_target_distance', dataMap.get('m_target_distance'));
            participantData.put('total_raised', dataMap.get('total_raised'));
            participantData.put('m_target', dataMap.get('m_target'));
            participantData.put('username', dataMap.get('username'));
            participantData.put('m_event_photo', dataMap.get('m_event_photo'));
            participantData.put('total_paid_donation', dataMap.get('total_paid_donation'));
            participantData.put('is_team', dataMap.get('is_team'));
            participantData.put('team_id', dataMap.get('team_id'));
            
            participantData.put('event_id', eventId);
        }
        
        public String getEventId() { return (String) participantData.get('event_id'); }
    }

    // Start method to fetch active events and participant data
    global Iterable<ParticipantWrapper> start(Database.BatchableContext bc) {
        
        // Check if a batch job with the same name is already running
        List<AsyncApexJob> existingJobs = [
            SELECT Id, Status
            FROM AsyncApexJob
            WHERE JobType = 'BatchApex'
            AND Status IN ('Processing', 'Queued')
            AND ApexClass.Name = 'FunraisinEventProfileUpdateBatch'
        ];
    
        if (!existingJobs.isEmpty()) {
            System.debug('Another instance of FunraisinEventProfileUpdateBatch is already running, aborting this run.');
            // Stop this batch from running since another instance is active
            return new List<ParticipantWrapper>(); // Return an empty list to effectively abort
        }
        
        List<ParticipantWrapper> participants = new List<ParticipantWrapper>();
        List<Active_Events__c> eventsToUpdate = new List<Active_Events__c>();
    
        // Fetch active events
        List<Active_Events__c> activeEvents = [SELECT Funraisin_Event_ID__c, Name, Last_Offset__c, Last_Update_Date__c, Is_Batch_Running__c FROM Active_Events__c WHERE Start_Date__c <= TODAY AND End_Date__c >= TODAY];
    
        // Loop through each event and fetch participants
        for (Active_Events__c event : activeEvents) {
            String eventId = String.valueOf(event.Funraisin_Event_ID__c);
            Integer offset = (event.Last_Offset__c != null) ? (Integer) event.Last_Offset__c : 0;
			
            // We retrieve records using the "data_from" parameter so we only get recent udpdates.
            String dateFromParam = (event.Last_Update_Date__c != null) ? '&date_from=' + DateTime.newInstance(event.Last_Update_Date__c, Time.newInstance(0, 0, 0, 0)).formatGMT('yyyy-MM-dd') : '';
    
            System.debug('Fetching participants for Active Event: ' + event.Name + ' and with date from: ' + dateFromParam );
    
            Integer batchLimit = 100;
            Integer totalRecords = 0;
            Boolean hasMoreData = true;
            Integer maxRecords = 7000;
    
            // Clone the event to avoid modifying the original record in a pending state
            Active_Events__c clonedEvent = event.clone(true);
            clonedEvent.Is_Batch_Running__c = true;
    
            while (hasMoreData) {
                if (Limits.getCpuTime() > 50000) {
                    // Stop early if we're close to exceeding the CPU limit
                    // Save the current offset so we can resume from this point in the next run
                    clonedEvent.Last_Offset__c = offset;
                    eventsToUpdate.add(clonedEvent);
                    break;
                }
    
                String apiUrl = 'callout:FunraisinAPI' + API_URL + eventId + '&limit=' + batchLimit + '&offset=' + offset + dateFromParam;
                HttpRequest req = new HttpRequest();
                req.setEndpoint(apiUrl);
                req.setMethod('GET');
    
                try {
                    HttpResponse res = new Http().send(req);
                    if (res.getStatusCode() == 200) {
                        Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
    
                        if (totalRecords == 0 && jsonResponse.containsKey('total_records')) {
                            totalRecords = Integer.valueOf((String) jsonResponse.get('total_records'));
                            System.debug('Total records to process for event ' + eventId + ': ' + totalRecords);
                        }
    
                        if (jsonResponse.containsKey('data') && jsonResponse.get('data') instanceof List<Object>) {
                            List<Object> participantData = (List<Object>) jsonResponse.get('data');
    
                            // Add each participant to the main participant list
                            for (Object p : participantData) {
                                Map<String, Object> participant = (Map<String, Object>) p;
                                participants.add(new ParticipantWrapper(participant, eventId));
                            }
    
                            // Check if there is more data to fetch
                            offset += batchLimit;
                            if (offset >= totalRecords) { // We have completely finished
                                hasMoreData = false;
                                clonedEvent.Last_Offset__c = 0;
                                clonedEvent.Last_Update_Date__c = Date.today();
                            }
    
                            if (offset >= maxRecords && offset < totalRecords) { // We haven't finished but reached an artificial limit.
                                clonedEvent.Last_Offset__c = offset; // Set the current offset so we can continue again.
                            }
    
                            // Check if we've reached the last batch
                            if (participantData.size() < batchLimit) {
                                // We've retrieved all data; reset Last_Offset__c to 0
                                clonedEvent.Last_Offset__c = 0;
                                clonedEvent.Last_Update_Date__c = Date.today();
                                break;
                            }
                        } else {
                            hasMoreData = false;  // No valid participant data
                            // No more data to process; reset Last_Offset__c to 0
                            clonedEvent.Last_Offset__c = 0;
                            clonedEvent.Last_Update_Date__c = Date.today();
                            break;
                        }
                    } else {
                        System.debug('Error fetching participants: ' + res.getStatusCode() + ' - ' + res.getStatus());
                        hasMoreData = false;
                    }
                } catch (Exception e) {
                    System.debug('Error during API call for participants: ' + e.getMessage());
                    hasMoreData = false;
                }
            }
    
            eventsToUpdate.add(clonedEvent);
        }
    
        // Perform all updates at the end to avoid uncommitted work issues
        if (!eventsToUpdate.isEmpty()) {
            update eventsToUpdate;
        }
    
        return participants;
    }
    
    // Execute method that processes each batch of participants
    global void execute(Database.BatchableContext bc, List<ParticipantWrapper> scope) {
        List<Event_Profile__c> allEventProfilesToUpsert = new List<Event_Profile__c>();

        for (ParticipantWrapper participantWrapper : scope) {
            Map<String, Object> participant = participantWrapper.participantData;
            String eventId = participantWrapper.getEventId();

            // Fetch participant details and create or update event profile
            Event_Profile__c eventProfile = fetchAndCreateEventProfile(participant, eventId);

            if (eventProfile != null) {
                allEventProfilesToUpsert.add(eventProfile);
            }
        }
		
        // Upsert all event profiles after all callouts are completed
        System.debug(allEventProfilesToUpsert.size() + ' Event Profile records to be upserted.');
        if (!allEventProfilesToUpsert.isEmpty()) {
            upsert allEventProfilesToUpsert;
        }
    }
    
    // Finish method  
    global void finish(Database.BatchableContext bc) {
        List<Active_Events__c> eventsToUpdate = [SELECT Id, Is_Batch_Running__c FROM Active_Events__c WHERE Is_Batch_Running__c = true];
        for (Active_Events__c event : eventsToUpdate) {
            event.Is_Batch_Running__c = false;
        }
        if (!eventsToUpdate.isEmpty()) {
            update eventsToUpdate;
        }
    
        System.debug('**** Batch completed');
    }


    // Scheduled method to run the batch
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new FunraisinEventProfileUpdateBatch(), 50);
    }

    // Method to fetch participant details and create the Event_Profile__c object
    public Event_Profile__c fetchAndCreateEventProfile(Map<String, Object> participant, String eventId) {
        String memberId = (String) participant.get('member_id');
        String participantDetailsUrl = 'callout:FunraisinAPI/api/participants/' + memberId + '/?format=json';
        HttpRequest detailsReq = new HttpRequest();
        detailsReq.setEndpoint(participantDetailsUrl);
        detailsReq.setMethod('GET');

        try {
            HttpResponse detailsRes = new Http().send(detailsReq);
            if (detailsRes.getStatusCode() == 200) {
                Map<String, Object> memberDetails = (Map<String, Object>) JSON.deserializeUntyped(detailsRes.getBody());

                if (memberDetails.containsKey('data') && memberDetails.get('data') instanceof List<Object>) {
                    List<Object> detailsList = (List<Object>) memberDetails.get('data');
                    if (!detailsList.isEmpty() && detailsList[0] instanceof Map<String, Object>) {
                        Map<String, Object> details = (Map<String, Object>) detailsList[0];

                        String firstName = (String) details.get('m_fname');
                        String lastName = (String) details.get('m_lname');
                        String email = (String) details.get('m_email');
                        String username = (String) details.get('m_username');

                        // Fetch related contact
                        String externalId = generateExternalId(firstName, lastName, email);
                        Contact relatedContact = getRelatedContact(externalId);

                        if (relatedContact != null) {
                            Campaign relatedCampaign = getRelatedCampaign(eventId);
                            if (relatedCampaign != null) {
                                return createEventProfile(participant, relatedContact, relatedCampaign, firstName, lastName, email, username);
                            }
                        }
                    }
                }
            } else {
                System.debug('Error fetching participant details: ' + detailsRes.getStatusCode() + ' - ' + detailsRes.getStatus());
            }
        } catch (CalloutException e) {
            System.debug('CalloutException while fetching participant details: ' + e.getMessage());
        }

        return null;
    }

    // Helper method to generate external ID for contact lookup
    public static String generateExternalId(String firstName, String lastName, String email) {
        return firstName + lastName + email;
    }

    // Helper method to get related contact
    public static Contact getRelatedContact(String externalId) {
        List<Contact> contacts = [SELECT Id FROM Contact WHERE External_ID__c = :externalId LIMIT 1];
    
        if (!contacts.isEmpty()) {
            return contacts[0];
        } else {
            return null;
        }
    }

    // Helper method to get related campaign
    public static Campaign getRelatedCampaign(String eventId) {
        String funraisinId = 'funraisin:event:' + eventId;
        List<Campaign> campaigns = [SELECT Id, Name FROM Campaign WHERE Funraisin_Id__c = :funraisinId LIMIT 1];
    
        if (!campaigns.isEmpty()) {
            return campaigns[0];
        } else {
            return null;
        }
    }

    // Helper method to create Event Profile object
    public static Event_Profile__c createEventProfile(Map<String, Object> participant, Contact contact, Campaign campaign, String firstName, String lastName, String email, String username) {
        // Check if the Event_Profile__c already exists for the given Contact and Campaign
        List<Event_Profile__c> existingProfiles = [
            SELECT Id, Distance_Total__c, Fundraising_Total__c, Participation_Type__c
            FROM Event_Profile__c
            WHERE Contact__c = :contact.Id AND Campaign__c = :campaign.Id
            LIMIT 1
        ];
    
        Event_Profile__c eventProfile;
    
        if (!existingProfiles.isEmpty()) {
            // Update the existing profile
            eventProfile = existingProfiles[0];
        } else {
            // Create a new profile if none exists
            eventProfile = new Event_Profile__c();
            eventProfile.Contact__c = contact.Id;
            eventProfile.Campaign__c = campaign.Id;
        }
        
        eventProfile.Name = 'Event Profile - ' + campaign.Name + ' - ' + firstName + ' ' + lastName;

        // Set fields from participant map
        eventProfile.Distance_Total__c = String.isNotBlank((String) participant.get('total_distance')) ? Decimal.valueOf((String) participant.get('total_distance')) : null;
        eventProfile.Distance_Target__c = String.isNotBlank((String) participant.get('m_target_distance')) ? Decimal.valueOf((String) participant.get('m_target_distance')) : null;
        eventProfile.Fundraising_Total__c = String.isNotBlank((String) participant.get('total_raised')) ? Decimal.valueOf((String) participant.get('total_raised')) : null;
        eventProfile.Fundraising_Target__c = String.isNotBlank((String) participant.get('m_target')) ? Decimal.valueOf((String) participant.get('m_target')) : null;
        eventProfile.Fundraising_Username__c = username;
        eventProfile.Fundraising_URL__c = String.isNotBlank(username) ? 'https://fundraise.campquality.org.au/fundraisers/' + username : null;
        eventProfile.Fundraising_Profile_Photo__c = (String) participant.get('m_event_photo');
        eventProfile.Is_Photo_Updated__c = String.isNotBlank((String) participant.get('m_event_photo'));
        eventProfile.Fundraiser_Total__c = String.isNotBlank((String) participant.get('total_paid_donation')) ? Decimal.valueOf((String) participant.get('total_paid_donation')) : null;
        eventProfile.Participation_Type__c = ((String) participant.get('is_team') == 'Y') ? 'Team Captain' : (String.isNotBlank((String) participant.get('team_id')) ? 'Team Member' : 'Individual');
        
        // Set calculated totals
        if (eventProfile.Fundraising_Target__c != null && eventProfile.Fundraising_Total__c !=null ){
            Decimal totalRaisedValue = eventProfile.Fundraising_Total__c;
            Decimal targetValue = eventProfile.Fundraising_Target__c;
        	eventProfile.Fundraising_Percentage__c = targetValue > 0 ? (totalRaisedValue / targetValue * 100) : null;
        }
        if (eventProfile.Distance_Target__c != null && eventProfile.Distance_Total__c !=null ){
            Decimal totalDistanceValue = eventProfile.Distance_Total__c;
            Decimal targetDistanceValue = eventProfile.Distance_Target__c;
        	eventProfile.Distance_Percentage__c = targetDistanceValue > 0 ? (totalDistanceValue / targetDistanceValue * 100) : null;
        }
        
        // Set relationships
        eventProfile.Contact__c = contact.Id;
        eventProfile.Campaign__c = campaign.Id;

        return eventProfile;
    }
}