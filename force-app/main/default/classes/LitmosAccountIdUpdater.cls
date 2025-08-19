/*********************************************************************************************************************************************
* @Name         LitmosAccountIdUpdater
* @Author       Daniel Reyes
* @Date         29/01/2025
* @Description  The LitmosAccountIdUpdater class updates Contacts records when the Litmos Account Id field is not set for volunteers. The
                Litmos Account Id is retrieved from the Litmos APi by searching for the email address on the contact record. If found, the
                Litmos Account Id is saved to the contact record. This can then be used by the VolunteerCompliance class.
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes        29/01/2025      Initial Creation                                                      
*********************************************************************************************************************************************/


global class LitmosAccountIdUpdater implements Database.Batchable<sObject>, Database.AllowsCallouts, Schedulable {
	public Database.QueryLocator start(Database.BatchableContext BC) {
		// Query Contacts without Litmos IDs
        return Database.getQueryLocator([
            SELECT Id, Email
            FROM Contact
            WHERE Id IN (
                SELECT Volunteer_Name__c
                FROM Volunteer_Compliance__c
                WHERE CreatedDate = LAST_N_DAYS:180
            )
            AND RecordType.DeveloperName = 'Volunteer' // Restricted to volunteers.
            AND AccountId != null
            AND Litmos_Account_ID__c = null
            AND Email != null
        ]);
	}

    // For a list of contacts, perform a search on the Litmos API
	public void execute(Database.BatchableContext BC, List<Contact> contacts) {
		Integer requestCount = 0;
		Integer maxRequestsPerMinute = 100; // Align with Litmos rate limit
        
        List<Contact> contactsToUpdate = new List<Contact>();

		for (Contact con : contacts) {
			if (requestCount >= maxRequestsPerMinute) break;

			String litmosId = fetchLitmosAccountId(con.Email);
			requestCount++;

			if (litmosId != null) {
				con.Litmos_Account_ID__c = litmosId;
                contactsToUpdate.add(con);
			}
		}
		
        // Update contacts.
        if (!contactsToUpdate.isEmpty()) {
            update contactsToUpdate;
        }
	}

	public void finish(Database.BatchableContext BC) {
		//Database.executeBatch(new VolunteerComplianceProcessor(), 25);
	}

	// Helper method to fetch Litmos Account ID by email
	private String fetchLitmosAccountId(String email) {
		String searchUrl = 'callout:LitmusApiCre/users?source=cqportal&search=' + EncodingUtil.urlEncode(email, 'UTF-8') + '&format=json';
		HttpRequest req = new HttpRequest();
		req.setEndpoint(searchUrl);
		req.setMethod('GET');
		req.setHeader('Accept', 'application/json');
	
		Http http = new Http();
		try {
			HttpResponse res = http.send(req);
			if (res.getStatusCode() == 200) {
				List<Object> users = (List<Object>) JSON.deserializeUntyped(res.getBody());
				if (!users.isEmpty()) {
					Map<String, Object> user = (Map<String, Object>) users[0];
					return (String) user.get('Id');
				}
			} else {
				System.debug('VolunteerComplianceProcessor: Failed to fetch Litmos Account ID: ' + res.getStatusCode() + ' - ' + res.getBody());
			}
		} catch (Exception e) {
			System.debug('VolunteerComplianceProcessor: Error in fetchLitmosAccountId: ' + e.getMessage());
		}
		return null;
	}
    
    //Implement schedulable interface
    global void execute(SchedulableContext sc){
        Database.executeBatch(new LitmosAccountIdUpdater(), 100);
    }
}