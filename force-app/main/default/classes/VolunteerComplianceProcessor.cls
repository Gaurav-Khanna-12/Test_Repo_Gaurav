/*********************************************************************************************************************************************
* @Name         VolunteerComplianceProcessor
* @Author       Amit Yadav
* @Date         21/05/2024
* @Description  The VolunteerComplianceProcessor class is a batch Apex job that processes volunteer compliance records. It queries records
                from the Volunteer_Compliance__c object, makes an HTTP callout to retrieve course completion data from an external API, 
                and updates the records with the latest completion status and details. Additionally, it implements the Schedulable interface 
                to allow scheduling the batch job

********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Amit Yadav         21/05/2024       Initial Creation                                                      
*  1.1			   Daniel Reyes       30/10/2024       Ensure we handle paging of courses api to get all courses.
*  1.2             Daniel Reyes       4/11/2024        Added logic to handle rate limit of Litmos API, retrieves Litmos Account ID if not 
													   already existing in Contact.
*  1.3             Daniel Reyes       5/11/2024        Added another flag "Not Found on API" to cover scenarios where the litmos course for the
                                                       user is not found on the Litmos API. These get exluded now until manually reviewed.
                                                       Refactor the class so its now more efficient.
*********************************************************************************************************************************************/

public class VolunteerComplianceProcessor implements Database.Batchable<sObject>, Database.AllowsCallouts, Schedulable {
	
    private Boolean rateLimitReached = false; // Track if rate limit was hit
    
    public Database.QueryLocator start(Database.BatchableContext BC) {
        // Query records not processed in the last 8 hours
        // Calculate the datetime 8 hours ago
        DateTime hoursAgo = DateTime.now().addHours(-8);
        
        // Use the variable in the query
        String query = 'SELECT Id, Volunteer_Criteria__r.Name, Status__c, Volunteer_Criteria__r.Display_Order__c, Volunteer_Criteria__r.Litmos_Course_Code__c, Criteria_Type__c, Volunteer_Name__c, Volunteer_Name__r.Litmos_Account_ID__c ' +
               'FROM Volunteer_Compliance__c WHERE Volunteer_Criteria__r.Litmos_Course_Code__c != null AND CreatedDate = LAST_N_DAYS:180 ' +
               'AND (Status__c = \'Assigned\' OR Status__c = \'In Progress\') ' +
               'AND (Last_Processed_Date__c = null OR Last_Processed_Date__c < :hoursAgo) ' +
               'AND (Volunteer_Name__r.Litmos_Account_ID__c != null) ' +
               'AND (Not_Found_On_API__c = false OR Not_Found_On_API__c = null) ' + // Exclude records marked as not found
               'ORDER BY Volunteer_Name__c LIMIT 20';
                
        System.debug('VolunteerComplianceProcessor: Running query:' + query);
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Volunteer_Compliance__c> volList) {
        System.debug('VolunteerComplianceProcessor: volList.isEmpty(): ' + volList.isEmpty());
        if(volList.isEmpty()) return; // Exit if no records to process
        
        Integer requestCount = 0;
        Integer maxRequestsPerMinute = 100; // Litmos rate limit
        
        Map<String, List<Volunteer_Compliance__c>> accountToComplianceMap = new Map<String, List<Volunteer_Compliance__c>>();
        
        // Build a map of Litmos account IDs to compliance records
        for (Volunteer_Compliance__c volCom : volList) {
            String accountId = volCom.Volunteer_Name__r.Litmos_Account_ID__c;
            if (accountId != null) {
                if (!accountToComplianceMap.containsKey(accountId)) {
                    accountToComplianceMap.put(accountId, new List<Volunteer_Compliance__c>());
                }
                accountToComplianceMap.get(accountId).add(volCom);
            }
        }
    
        // Process each unique Litmos account ID
        for (String accountId : accountToComplianceMap.keySet()) {
            if (requestCount >= maxRequestsPerMinute) {
                System.debug('VolunteerComplianceProcessor: Rate limit reached for this batch execution. Deferring remaining records.');
                rateLimitReached = true;
                break;
            }
    
            Boolean moreCourses = true;
            Integer start = 0;
            Integer pageLimit = 30;
            Map<String, RefreshResponse> refMap = new Map<String, RefreshResponse>();
    
            // Fetch all courses for the current account using pagination
            while (moreCourses) {
                if (requestCount >= maxRequestsPerMinute) {
                    rateLimitReached = true;
                    moreCourses = false;
                    break;
                }
    
                String baseUrl = 'callout:LitmusApiCre/users/' + accountId + '/courses?source=cqportal&format=json&limit=' + pageLimit + '&start=' + start;
                HttpRequest req = new HttpRequest();                 
                req.setMethod('GET');
                req.setEndpoint(baseUrl);
                req.setHeader('Accept', 'application/json');
                req.setHeader('Content-Type', 'application/json');
                Http http = new Http();
            
                try {
                    HTTPResponse res = http.send(req);
                    
                    // Handle rate limiting
                    requestCount++;
    
                    if (res.getStatusCode() == 503) {
                        rateLimitReached = true;
                        System.debug('VolunteerComplianceProcessor: Rate limit exceeded by the server. Stopping further requests.');
                        moreCourses = false;
                        break;
                    }
                    
                    List<RefreshResponse> courses = (List<RefreshResponse>) System.JSON.deserialize(res.getBody(), List<RefreshResponse>.class);
            
                    System.debug('VolunteerComplianceProcessor: Courses fetched: ' + courses);
                    if (courses.isEmpty()) {
                        moreCourses = false;
                    } else {
                        // Populate refMap with course data
                        for (RefreshResponse course : courses) {
                            refMap.put(course.OriginalId, course);
                        }
    
                        // Check if more courses are available
                        if (courses.size() < pageLimit) {
                            moreCourses = false;
                        } else {
                            start += pageLimit;
                        }
                    }
                } catch (Exception e) {
                    System.debug('VolunteerComplianceProcessor: Error in HTTP callout: ' + e.getMessage());
                    moreCourses = false;
                }
            }
    
            // Update compliance records for the current account using fetched course data
            for (Volunteer_Compliance__c volCom : accountToComplianceMap.get(accountId)) {
                System.debug('VolunteerComplianceProcessor: Processing Compliance Record for Course: ' + volCom.Volunteer_Criteria__r.Litmos_Course_Code__c);
    
                if (refMap.containsKey(volCom.Volunteer_Criteria__r.Litmos_Course_Code__c)) {
                    RefreshResponse refRes = refMap.get(volCom.Volunteer_Criteria__r.Litmos_Course_Code__c);
    
                    volCom.PercentageComplete__c = refRes.PercentageComplete;
                    System.debug('VolunteerComplianceProcessor: LITMOS %% COMPLETE: ' + volCom.PercentageComplete__c);
    
                    if (refRes.PercentageComplete == 0 && !refRes.Complete){
                        volCom.Status__c = 'Assigned';  
                    } else if (refRes.PercentageComplete > 0 && refRes.PercentageComplete < 100 && !refRes.Complete) {
                        volCom.Status__c = 'In Progress';
                    } else if (refRes.Complete) {
                        volCom.Status__c = 'Active';
                    }
    
                    volCom.Litmos_Course_Overdue__C = refRes.Overdue;
    
                    if (refRes.DateCompleted != null) {
                        String timestampStr = refRes.DateCompleted.substring(6, refRes.DateCompleted.indexOf('+'));
                        Long timestampMillis = Long.valueOf(timestampStr);
                        DateTime dateTimes = DateTime.newInstance(timestampMillis);
                        volCom.Date_Completed__c = Date.newInstance(dateTimes.year(), dateTimes.month(), dateTimes.day());
                    }
                        
                    volCom.Last_Processed_Date__c = DateTime.now();
                } else {
                    System.debug('VolunteerComplianceProcessor: Compliance course not found on API, marking as processed.');
                    volCom.Last_Processed_Date__c = DateTime.now();
                    volCom.Not_Found_On_API__c = true;
                }
            }
        }    
        try {
            update volList;
            System.debug('VolunteerComplianceProcessor: Volunteer Compliance records updated successfully.');
        } catch (Exception e) {
            System.debug('VolunteerComplianceProcessor: Error while updating records: ' + e.getMessage());
        }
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

    public void finish(Database.BatchableContext BC) {
        // Any post-processing logic if needed
    }

    public void execute(SchedulableContext sc) {
        VolunteerComplianceProcessor batchToExe = new VolunteerComplianceProcessor(); // Your batch class
        Database.executeBatch(batchToExe, 25);
    }

    // Wrapper class to store the API response
    public class RefreshResponse {
        public String Id;
        public Boolean Active;
        public Boolean Complete;
        public Double PercentageComplete;
        public String DateCompleted;
        public Boolean Overdue;
        public String OriginalId;
    }
}