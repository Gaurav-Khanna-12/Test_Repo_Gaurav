@isTest(SeeAllData=false)
public class campQualityTest {
    
    
    static testMethod void testCampQUalityattendanceStatusEquivalent () {
        test.startTest();
        string a = '';
        a =    campQuality.attendanceStatusEquivalent('Invited');
        a =    campQuality.attendanceStatusEquivalent('Request to Attend');
        a =    campQuality.attendanceStatusEquivalent('Acceptance to be Sent');
        a =    campQuality.attendanceStatusEquivalent('Accepted');
        a =    campQuality.attendanceStatusEquivalent('Attended');
        a =    campQuality.attendanceStatusEquivalent('Declined');
        a =    campQuality.attendanceStatusEquivalent('Unsuccessful');
        a =    campQuality.attendanceStatusEquivalent('Cancelled');
        
        test.stopTest();
        
    }
    
    static testmethod void familyrollup() {
        Map<String, RecordType> rMap = new Map<String, RecordType>();
        for(RecordType r : [SELECT Id, DeveloperName FROM RecordType])
            rMap.put(r.DeveloperName, r);
        Account a = New Account( Name = 'Family', RecordTypeId = rMap.get('Family').Id, Family_Type__c = 'Patient',Regionv2__c='ACT - Albury', Preferred_Event_Locations__c='Sydney', Family_Interests__c = 'Sports');
        insert a;
        
        Contact fm1 = new Contact( FirstName = 'Dad', LastName = 'Family', Family_Member_Type__c = 'Father', AccountId = a.Id, RecordTypeId = rMap.get('Family_Member').Id );
        insert fm1;
        
        Campaign cam = new Campaign( Name = 'Campaign Name', startdate=system.date.today().addDays(-10),isActive = true, RecordTypeId = rMap.get('Family_Camp').Id );
        Insert cam;
        
        Registration_Type__c rt = new Registration_Type__c( Name = 'Ticket', Event__c = cam.Id, Ticket_Type__c = 'Family', RecordTypeId = rMap.get('Ticket').Id, Number_Available__c = 20, Family_Ticket_Size__c = 2, Initial_Allocation__c = 200);
        insert rt;
        
        Family_Attendance__c fa = new Family_Attendance__c(Family__c = a.Id, Event__c = cAM.Id, FA_00000__c = 'Attended', Registration_Type__c = rt.Id);
        
        insert fa;
        Family_Member_Attendance__c fma = new Family_Member_Attendance__c(Event__c = cam.Id, Attendance__c = 'Attended', Family_Attendance__c = fa.Id, Contact__c = fm1.Id);
        
        insert fma;
        Set<id> aSet = new set<id>();
        aSet.add(a.id);
        
        test.startTest();
        campquality.attendanceRollup(aSet);
        
        test.stopTest();
        
        
    }
    static testmethod void testfamilyMemberAttendanceUpdate1() {
        
        Map<String, RecordType> rMap = new Map<String, RecordType>();
        for(RecordType r : [SELECT Id, DeveloperName FROM RecordType])
            rMap.put(r.DeveloperName, r);
        Account a = New Account( Name = 'Family', RecordTypeId = rMap.get('Family').Id, Family_Type__c = 'Patient',Regionv2__c='ACT - Albury', Preferred_Event_Locations__c='Sydney', Family_Interests__c = 'Sports');
        insert a;
        
        Contact fm1 = new Contact( FirstName = 'Dad', LastName = 'Family', Family_Member_Type__c = 'Father', AccountId = a.Id, RecordTypeId = rMap.get('Family_Member').Id );
        insert fm1;
        
        
        Contact fm2 = new Contact( FirstName = 'Sibling', LastName = 'Family', Family_Member_Type__c = 'Brother', AccountId = a.Id, RecordTypeId = rMap.get('Family_Member').Id );
        insert fm2;
        
        
        
        Campaign cam = new Campaign( Name = 'Campaign Name', isActive = true, RecordTypeId = rMap.get('Family_Camp').Id );
        Insert cam;
        
        Registration_Type__c rt = new Registration_Type__c( Name = 'Ticket', Event__c = cam.Id, Ticket_Type__c = 'Family', RecordTypeId = rMap.get('Ticket').Id, Number_Available__c = 20, Family_Ticket_Size__c = 2, Initial_Allocation__c = 200);
        insert rt;
        
        Family_Attendance__c fa = new Family_Attendance__c(Family__c = a.Id, Event__c = cAM.Id, FA_00000__c = 'Request to Attend', Registration_Type__c = rt.Id);
        
        insert fa;
        Family_Member_Attendance__c fma = new Family_Member_Attendance__c(Event__c = cam.Id, Attendance__c = 'Invited', Family_Attendance__c = fa.Id, Contact__c = fm1.Id);
        
        insert fma;
        fma = new Family_Member_Attendance__c(Event__c = cam.Id, Attendance__c = 'Request To Attend', Family_Attendance__c = fa.Id, Contact__c = fm2.Id);
        insert fma;
        
        fma.Attendance__c = 'Declined';
        update fma;
        fma.Attendance__c = 'Accepted';
        update fma;
        
        
        Set<id> faset = new set<id>();
        faset.add(fa.id);
        
        List<Family_Attendance__c> falist = new list<Family_Attendance__c>();
        falist.add(fa);
        
        Test.startTest();
        Campquality.familyAttendanceUpdate(faSet);
        campquality.familtAttendanceCampaignMember(faset);
        campquality.familtAttendanceCampaignMember(faset);
        campquality.familyMemberAttendance(falist);       
        campquality.familyMemberAttendanceUpdate(faset);
        test.stoptest();
        
        
    }
    

    
}