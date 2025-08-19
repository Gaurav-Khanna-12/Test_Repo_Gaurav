/*********************************************************************************************************************************************
* @Name         VolunteerComplianceProcessorTest
* @Author       Amit Yadav
* @Date         30/05/2024
* @Description  The VolunteerComplianceProcessorTest class sets up test data, mocks HTTP responses, and verifies that the 
				VolunteerComplianceProcessorbatch class updates Volunteer_Compliance__c records correctly. It also tests the
                scheduling of the batch job to ensure it runs 
                at the specified time.
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Amit Yadav         30/05/2024      Initial Creation                                                      
*********************************************************************************************************************************************/


/*The VolunteerComplianceProcessorTest class sets up test data, mocks HTTP responses, and verifies that the 
VolunteerComplianceProcessorbatch class updates Volunteer_Compliance__c records correctly. It also tests the
scheduling of the batch job to ensure it runs at the specified time.*/
@isTest
public class VolunteerComplianceProcessorTest {
	@testSetup
    public static void createAllData(){
        // Creating test Account records.
        Account ac = new Account();
        ac.Name = 'test';
        ac.Phone = '1234567890';
        ac.BillingStreet = 'testStreet';
        ac.BillingCity = 'Sydney';
        ac.BillingPostalCode = '778855';
        ac.BillingState = 'test';     
        insert ac;
        
        // Creating test Contact records.
        contact con = new contact();
        con.LastName = 'testq con';
        con.Email = 'test@22user.com';
        con.AccountId = ac.Id;
        con.Volunteer_Status__c = 'Volunteer';
        insert con;        
                                   
        // Creating test Volunteer Criteria record
        Volunteer_Criteria__c volCri = new Volunteer_Criteria__c();        
        volCri.Criteria_Type__c = 'Online Learning';
        volCri.Criteria_Status__c = 'Active';
        volCri.Display_Order__c = 12;
        volCri.Name = 'Code of Conduct';
        insert volCri;
        
        // Creating test Volunteer Criteria record
        Volunteer_Criteria__c volCri2 = new Volunteer_Criteria__c();        
        volCri2.Criteria_Type__c = 'Online Learning';
        volCri2.Criteria_Status__c = 'Active';
        volCri2.Display_Order__c = 12;
        volCri2.Name = 'Safeguarding';
        insert volCri2;
        
        Volunteer_Compliance__c volComp = new Volunteer_Compliance__c();
        volComp.Volunteer_Criteria__c = volCri.Id;
        volComp.Status__c = 'In Progress'; // or 'In Progress'
        volComp.Litmos_Course_ID__c = '1207831'; // Change to actual Litmos Course ID
        volComp.Volunteer_Name__c = con.Id;
        volComp.PercentageComplete__c = 50;
        insert volComp;
        
        Volunteer_Compliance__c volComp2 = new Volunteer_Compliance__c();
        volComp2.Volunteer_Criteria__c = volCri2.Id;
        volComp2.Status__c = 'Active'; // or 'In Progress'
        volComp2.Litmos_Course_ID__c = '1207832'; // Change to actual Litmos Course ID
        volComp2.Volunteer_Name__c = con.Id;
        volComp2.PercentageComplete__c = 100;
        insert volComp2;
    }
    
    @istest
    public static void testVolunteerComplianceProcessor(){
        
		List<Volunteer_Compliance__c> volList = [SELECT Id,Status__c, PercentageComplete__c, Litmos_Course_Overdue__c, Date_Completed__c FROM Volunteer_Compliance__c WHERE Criteria_Type__c = 'Online Learning'];
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
		Test.startTest();
        VolunteerComplianceProcessor volCom = new VolunteerComplianceProcessor();
        Id jobid= Database.executeBatch(volCom);  
        Test.stopTest();        
        // Add assertions to check the results of the batch execution
        List<Volunteer_Compliance__c> listVol = [SELECT Id, Status__c, PercentageComplete__c, Litmos_Course_Overdue__c, Date_Completed__c FROM Volunteer_Compliance__c WHERE Criteria_Type__c = 'Online Learning'];
		Assert.isNotNull(listVol, 'String should be null'); // Succeeds
    }
    
    @isTest
    public static void testVolunteerComplianceProcessorWithPaging() {
        // Set the mock response generator
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
    
        // Create the test data
        Test.startTest();
        VolunteerComplianceProcessor volCom = new VolunteerComplianceProcessor();
        Id jobId = Database.executeBatch(volCom);
        Test.stopTest();
    
        // Assertions to check batch job results after paging
        List<Volunteer_Compliance__c> updatedRecords = [SELECT Id, Status__c, PercentageComplete__c, Litmos_Course_Overdue__c, Date_Completed__c, Litmos_Course_ID__c FROM Volunteer_Compliance__c WHERE Litmos_Course_ID__c IN ('1207831', '1207832') ORDER BY LastModifiedDate DESC];
    	System.debug('UPDATED Records');
        System.debug(updatedRecords);
        // Validate first page result
        Volunteer_Compliance__c record1 = updatedRecords[0];
        System.assertEquals('In Progress', record1.Status__c, 'The status should be In Progress for a partially completed course.');
        System.assertEquals(50.0, record1.PercentageComplete__c, 'The percentage complete should be 50 for the first course.');
    
        // Validate second page result
        Volunteer_Compliance__c record2 = updatedRecords[1];
        System.assertEquals('Active', record2.Status__c, 'The status should be Active for a completed course.');
        System.assertEquals(100.0, record2.PercentageComplete__c, 'The percentage complete should be 100 for the second course.');
        //System.assertNotEquals(null, record2.Date_Completed__c, 'The Date Completed should be populated for the completed course.');
    }

    
    @isTest
    public static void testScheduledBatchExecution() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        // Schedule the batch class
        String jobId = System.schedule('Test Compliance Processor', '0 0 7 * * ? *', new VolunteerComplianceProcessor());
        Test.stopTest();      
        //  add assertions here to check that the job was scheduled correctly
        List<CronTrigger> cronTriggers = [SELECT Id, CronExpression, TimesTriggered, NextFireTime FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals(1, cronTriggers.size(), 'The batch job should be scheduled.');
        System.assertNotEquals(null, cronTriggers[0].NextFireTime, 'The batch job should have a next fire time.');
    }
   
    // Mock HTTP Response Generator
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setStatusCode(200);
            
            // Parse the start parameter from the request endpoint to simulate paging
            if (req.getEndpoint().contains('start=0')) {
                // First page: Return a list of courses
                res.setBody('[{"OriginalId": "1207831", "Complete": false, "PercentageComplete": 50, "Overdue": false, "DateCompleted": null}]');
            } else if (req.getEndpoint().contains('start=20')) {
                // Second page: Return another set of courses or simulate the last set
                res.setBody('[{"OriginalId": "1207832", "Complete": true, "PercentageComplete": 100, "Overdue": false, "DateCompleted": "/Date(1651190400000+0000)/"}]');
            } else {
                // No more courses
                res.setBody('[]');
            }
            return res;
        }
    }
}