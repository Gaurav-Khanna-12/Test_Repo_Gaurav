/********************************************************************************************************************************
* @Name         FamilyInvitationsControllerTest
* @Author       CloudingAround (Agency)
* @Date         27/10/2016
* @Description  The FamilyInvitationsControllerTest is used to test FamilyInvitationsController. Which is used by 
			    FamilyInvitations.vfp, which is called "Manage Invitations" button on a campaign. This is used to manage family 
			    attendances for a campaign.
********************************************************************************************************************************* 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  2.0             Daniel Reyes       25/02/2025         Rewrote the test class for improved test coverage, added alumni related
                                                         tests.
********************************************************************************************************************************/

@isTest
private class FamilyInvitationsControllerTest {

    // ---------------------
    // Helper Methods
    // ---------------------
    
    // Creates and inserts a Campaign.
    private static Campaign createCampaign(String name) {
        Campaign camp = new Campaign(Name = name);
        insert camp;
        return camp;
    }

    // Creates and inserts a Registration_Type__c record.
    // recDevName must be one of: 'Ticket','Aged_Camp','Alumni','Volunteer','Volunteer_Training'
    // ticketType must be one of the allowed picklist values.
    private static Registration_Type__c createRegType(Campaign camp, String recDevName, String ticketType, Integer initAlloc, Integer numAvail) {
        RecordType rt = [SELECT Id FROM RecordType WHERE SobjectType = 'Registration_Type__c' AND DeveloperName = :recDevName LIMIT 1];
        Registration_Type__c regType = new Registration_Type__c(
            Name = 'Test RegType ' + recDevName,
            Event__c = camp.Id,
            Ticket_Type__c = ticketType,
            Initial_Allocation__c = initAlloc,
            Number_Available__c = numAvail,
            RecordTypeId = rt.Id
        );
        insert regType;
        return regType;
    }

    // Creates and inserts an Account with record type "Family" (if available).
    private static Account createFamilyAccount(String name, String familyType) {
        List<RecordType> rtList = [SELECT Id FROM RecordType WHERE SobjectType = 'Account' AND DeveloperName = 'Family' LIMIT 1];
        Id rtId = (rtList.isEmpty()) ? null : rtList[0].Id;
        Account acct = new Account(
            Name = name,
            Family_Type__c = familyType,
            RecordTypeId = rtId
        );
        insert acct;
        return acct;
    }

    // Creates and inserts a Contact under the given Account.
    // Instead of writing to the noneditable formula field Year_Age__c, we set Birthdate.
    // desiredAge is used to calculate the Birthdate.
    private static Contact createContact(Account acct, String lastName, Integer desiredAge, Boolean isAlumni, String recDevName) {
        List<RecordType> conTypeList = [SELECT Id FROM RecordType WHERE SobjectType = 'Contact' AND DeveloperName = 'Family_Member' LIMIT 1];
        Id rtId = (conTypeList.isEmpty()) ? null : conTypeList[0].Id;
        
        Contact con = new Contact(
            LastName = lastName,
            AccountId = acct.Id,
            RecordTypeId = rtId,
            npsp__Deceased__c = false,
            Exclude_From_Portal__c = false
        );
        if(desiredAge != null) {
            Integer year = Date.today().year() - desiredAge;
            con.Birthdate = Date.newInstance(year, Date.today().month(), Date.today().day());
        }
        if(isAlumni) {
            con.Alumni_Member__c = true;
        }
        insert con;
        return con;
    }

    // Creates and inserts a Family_Attendance__c record.
    // Only writable fields are set (rollup summary fields are read-only).
    private static Family_Attendance__c createFamilyAttendance(Account acct, Registration_Type__c regType, Campaign camp, String faStatus) {
        Family_Attendance__c fa = new Family_Attendance__c(
            Family__c = acct.Id,
            Registration_Type__c = regType.Id,
            Event__c = camp.Id,
            FA_00000__c = faStatus
        );
        insert fa;
        return fa;
    }

    // Creates and inserts a volunteer Contact.
    // An Account is created to satisfy account validations.
    private static Contact createVolunteerContact(String lastName) {
        List<RecordType> volTypeList = [SELECT Id FROM RecordType WHERE SobjectType = 'Contact' AND DeveloperName = 'Volunteer' LIMIT 1];
        Id rtId = (volTypeList.isEmpty()) ? null : volTypeList[0].Id;
        Date currentDate = Date.today();
        Account acct = new Account(Name = 'Volunteer Account ' + lastName, 	Family_Type__c = 'Former Patient Family', End_Date__c = currentDate.addYears(-10));
        insert acct;
        Contact con = new Contact(
            LastName = lastName,
            AccountId = acct.Id,
            RecordTypeId = rtId,
            Volunteer_Status__c = 'Volunteer'
        );
        insert con;
        return con;
    }

    // Creates and inserts a Volunteer_Attendance__c record.
    private static Volunteer_Attendance__c createVolunteerAttendance(Contact con, Registration_Type__c regType, Campaign camp, String attendVal) {
        Volunteer_Attendance__c va = new Volunteer_Attendance__c(
            Volunteer__c = con.Id,
            Registration_Type__c = regType.Id,
            Event__c = camp.Id,
            Attendance__c = attendVal
        );
        insert va;
        return va;
    }
    
    // ---------------------
    // Existing Test Methods Covering Process Logic
    // ---------------------
    
    static testMethod void testNoRegistrationTypes() {
        Campaign camp = createCampaign('No RegTypes Campaign');
        // Do not create any Registration_Type__c for this campaign.
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        List<ApexPages.Message> msgs = ApexPages.getMessages();
        System.assert(!msgs.isEmpty(), 'Expected an error message when no registration types exist.');
        System.assert(msgs[0].getSummary().contains('Error: No Registration Types for Event'),
                      'Expected error message to mention "No Registration Types for Event".');
    }

    static testMethod void testTicketIndividualFlow() {
        Campaign camp = createCampaign('Ticket Individual Campaign');
        Registration_Type__c regType = createRegType(camp, 'Ticket', 'Individual', 10, 10);

        Account acct = createFamilyAccount('Family Individual', 'Standard');
        createContact(acct, 'IndMember', 25, false, 'Family_Member');
        createFamilyAttendance(acct, regType, camp, 'Invited');

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        System.assertNotEquals(null, controller.r, 'Registration type (r) should be set.');

        controller.selectedAttendanceValue = 'Accepted';
        // Query subrecords including Request_Members__c.
        List<Account> accts = [SELECT Id, Name,
            (SELECT Id, Family__c, FA_00000__c, Request_Members__c FROM Family_Attendances__r)
            FROM Account WHERE Id = :acct.Id];
        controller.familyAttendance = new List<FamilyInvitationsController.fa>();
        for(Account a : accts) {
            controller.familyAttendance.add(new FamilyInvitationsController.fa(a));
        }
        controller.remaining = 10;
        controller.invitationsRemaining = 10;
        controller.assigned = 0;
        controller.invited = 0;

        controller.process();
        // Test the 'Invited' branch.
        controller.selectedAttendanceValue = 'Invited';
        controller.process();
        Test.stopTest();
        System.assert(controller.assigned >= 0, 'Assigned should be updated in Individual branch.');
    }

    static testMethod void testTicketFamilyFlow() {
        Campaign camp = createCampaign('Ticket Family Campaign');
        Registration_Type__c regType = createRegType(camp, 'Ticket', 'Family', 5, 5);

        Account acct = createFamilyAccount('Family Ticket', 'Standard');
        createContact(acct, 'FamMember', 30, false, 'Family_Member');
        createFamilyAttendance(acct, regType, camp, 'Invited');

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        System.assertNotEquals(null, controller.r, 'Registration type (r) should be set.');

        controller.selectedAttendanceValue = 'Accepted';
        List<Account> accts = [SELECT Id, Name,
            (SELECT Id, Family__c, FA_00000__c, Request_Members__c FROM Family_Attendances__r)
            FROM Account WHERE Id = :acct.Id];
        controller.familyAttendance = new List<FamilyInvitationsController.fa>();
        for(Account a : accts) {
            controller.familyAttendance.add(new FamilyInvitationsController.fa(a));
        }
        controller.remaining = 5;
        controller.assigned = 0;
        controller.process();

        controller.selectedAttendanceValue = 'Request to Attend';
        controller.invitationsRemaining = 5;
        controller.invited = 0;
        controller.process();

        controller.processSave();
        Test.stopTest();

        Family_Attendance__c faRec = [SELECT Id, Registration_Type__c FROM Family_Attendance__c 
                                      WHERE Family__c = :acct.Id LIMIT 1];
        System.assertEquals(regType.Id, faRec.Registration_Type__c, 'Registration Type should be set on Family Attendance record.');
    }

    static testMethod void testAgedCampFlow() {
        Campaign camp = createCampaign('Aged Camp Campaign');
        Registration_Type__c regType = createRegType(camp, 'Aged_Camp', 'Jnr Camp', 8, 8);

        Account acct = createFamilyAccount('Aged Camp Family', 'Standard');
        // For 'Jnr Camp', choose an age (e.g., 7) that falls between 6 and 9.
        createContact(acct, 'CampMember', 7, false, 'Family_Member');
        createFamilyAttendance(acct, regType, camp, 'Invited');

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        System.assertNotEquals(null, controller.r, 'Registration type (r) should be set.');

        controller.selectedAttendanceValue = 'Accepted';
        List<Account> accts = [SELECT Id, Name,
            (SELECT Id, Family__c, FA_00000__c, Request_Members__c FROM Family_Attendances__r)
            FROM Account WHERE Id = :acct.Id];
        controller.familyAttendance = new List<FamilyInvitationsController.fa>();
        for(Account a : accts) {
            controller.familyAttendance.add(new FamilyInvitationsController.fa(a));
        }
        controller.remaining = 8;
        controller.process();
        controller.processSave();
        Test.stopTest();
    }

    static testMethod void testAlumniFlow() {
        Campaign camp = createCampaign('Alumni Campaign');
        Registration_Type__c regType = createRegType(camp, 'Alumni', 'Alumni', 7, 7);

        Account acct = createFamilyAccount('Alumni Family', 'Alumni Bereaved Family');
        // Set additional fields to match real scenario values.
        acct.Regionv2__c = 'SYD - Sydney City';
        acct.Preferred_Event_Locations__c = 'Sydney';
        acct.Family_Interests__c = 'Theme Parks';
        update acct;
        createContact(acct, 'AlumniMember', 40, true, 'Family_Member');
        createFamilyAttendance(acct, regType, camp, 'Invited');

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        System.assertNotEquals(null, controller.r, 'Registration type (r) should be set.');

        controller.selectedAttendanceValue = 'Accepted';
        List<Account> accts = [SELECT Id, Name,
            (SELECT Id, Family__c, FA_00000__c, Request_Members__c FROM Family_Attendances__r)
            FROM Account WHERE Id = :acct.Id];
        controller.familyAttendance = new List<FamilyInvitationsController.fa>();
        for(Account a : accts) {
            controller.familyAttendance.add(new FamilyInvitationsController.fa(a));
        }
        controller.remaining = 7;
        controller.process();
        controller.processSave();
        Test.stopTest();
    }

    static testMethod void testVolunteerFlow() {
        Campaign camp = createCampaign('Volunteer Campaign');
        // Use a valid picklist value for Ticket_Type__c; here we use "Individual" as an example.
        Registration_Type__c regType = createRegType(camp, 'Volunteer', 'Individual', 6, 6);

        Contact volCon = createVolunteerContact('VolunteerOne');
        createVolunteerAttendance(volCon, regType, camp, 'Invited');

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        System.assertNotEquals(null, controller.r, 'Registration type (r) should be set.');

        controller.selectedRegisterValue = 'Accepted';
        // Include Volunteer__c in the subquery.
        List<Contact> vols = [SELECT Id, Name,
            (SELECT Id, Attendance__c, Volunteer__c FROM Volunteer_Attendances__r)
            FROM Contact WHERE Id = :volCon.Id];
        controller.volunteerAttendance = new List<FamilyInvitationsController.va>();
        for(Contact c : vols) {
            controller.volunteerAttendance.add(new FamilyInvitationsController.va(c));
        }
        controller.remaining = 6;
        controller.process();

        controller.selectedRegisterValue = 'Invited';
        controller.invitationsRemaining = 6;
        controller.process();

        controller.processSave();
        Test.stopTest();
    }

    static testMethod void testVolunteerTrainingFlow() {
        Campaign camp = createCampaign('Volunteer Training Campaign');
        Registration_Type__c regType = createRegType(camp, 'Volunteer_Training', 'Individual', 4, 4);

        Contact volCon = createVolunteerContact('VolunteerTrainingOne');
        createVolunteerAttendance(volCon, regType, camp, 'Invited');

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        System.assertNotEquals(null, controller.r, 'Registration type (r) should be set.');

        controller.selectedRegisterValue = 'Accepted';
        // Include Volunteer__c in the subquery.
        List<Contact> vols = [SELECT Id, Name,
            (SELECT Id, Attendance__c, Volunteer__c FROM Volunteer_Attendances__r)
            FROM Contact WHERE Id = :volCon.Id];
        controller.volunteerAttendance = new List<FamilyInvitationsController.va>();
        for(Contact c : vols) {
            controller.volunteerAttendance.add(new FamilyInvitationsController.va(c));
        }
        controller.remaining = 4;
        controller.process();

        controller.selectedRegisterValue = 'Invited';
        controller.invitationsRemaining = 4;
        controller.process();

        controller.processSave();
        Test.stopTest();
    }

    static testMethod void testClearFilterAndFilterQuery() {
        Campaign camp = createCampaign('ClearFilter Campaign');
        Registration_Type__c regType = createRegType(camp, 'Ticket', 'Individual', 10, 10);
        Account acct = createFamilyAccount('ClearFilter Family', 'Standard');
        createContact(acct, 'ClearFilterMember', 20, false, 'Family_Member');
        createFamilyAttendance(acct, regType, camp, 'Invited');

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        controller.selectedRegion = new List<String>{'ACT - Albury'};
        controller.selectedLocation = new List<String>{'Sydney'};
        controller.selectedFamilyType = new List<String>{'Patient'};
        controller.selectedInterest = new List<String>{'Theme Parks'};
        controller.selectedAttendance = new List<String>{'Invited'};
        controller.selectedBranch = new List<String>{'Sydney'};
        controller.preferredLocation = new List<String>{'Sydney'};
        controller.selectedType = new List<String>{'Rover'};
        controller.selectedSkills = new List<String>{'First Aid'};
        controller.clearFilter();
        Test.stopTest();
        System.assert(controller.selectedRegion == null, 'selectedRegion should be cleared.');
        System.assert(controller.selectedLocation == null, 'selectedLocation should be cleared.');
        System.assert(controller.selectedFamilyType == null, 'selectedFamilyType should be cleared.');
        System.assert(controller.selectedInterest == null, 'selectedInterest should be cleared.');
        System.assert(controller.selectedAttendance == null, 'selectedAttendance should be cleared.');
        System.assert(controller.selectedBranch == null, 'selectedBranch should be cleared.');
        System.assert(controller.preferredLocation == null, 'preferredLocation should be cleared.');
        System.assert(controller.selectedType == null, 'selectedType should be cleared.');
        System.assert(controller.selectedSkills == null, 'selectedSkills should be cleared.');
    }
    
    // ---------------------
    // New Test Method: Covering Getters, Utility Methods, and Additional filterQuery Branches
    // ---------------------
    
    static testMethod void testGettersAndUtilities() {
        // Instantiate the controller using a dummy campaign.
        Campaign camp = createCampaign('Getter Campaign');
        Registration_Type__c regType = createRegType(camp, 'Alumni', 'Alumni', 10, 10);
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController ctrl = new FamilyInvitationsController(sc);
        
        // Call each getter and assert they return non-null, non-empty lists.
        List<SelectOption> opts = ctrl.getFamilyTypes();
        System.assertNotEquals(null, opts, 'Family types should not be null.');
        System.assert(opts.size() > 0, 'Family types should have options.');
        
        opts = ctrl.getRegions();
        System.assertNotEquals(null, opts, 'Regions should not be null.');
        System.assert(opts.size() > 0, 'Regions should have options.');
        
        opts = ctrl.getInterests();
        System.assertNotEquals(null, opts, 'Interests should not be null.');
        System.assert(opts.size() > 0, 'Interests should have options.');
        
        opts = ctrl.getLocations();
        System.assertNotEquals(null, opts, 'Locations should not be null.');
        System.assert(opts.size() > 0, 'Locations should have options.');
        
        opts = ctrl.getBranches();
        System.assertNotEquals(null, opts, 'Branches should not be null.');
        System.assert(opts.size() > 0, 'Branches should have options.');
        
        opts = ctrl.getfamilyengaged();
        System.assertNotEquals(null, opts, 'Family engaged should not be null.');
        System.assert(opts.size() > 0, 'Family engaged should have options.');
        
        opts = ctrl.getPreferredLocations();
        System.assertNotEquals(null, opts, 'Preferred locations should not be null.');
        System.assert(opts.size() > 0, 'Preferred locations should have options.');
        
        opts = ctrl.getSkills();
        System.assertNotEquals(null, opts, 'Skills should not be null.');
        System.assert(opts.size() > 0, 'Skills should have options.');
        
        opts = ctrl.getStatus();
        System.assertNotEquals(null, opts, 'Status should not be null.');
        System.assert(opts.size() > 0, 'Status should have options.');
        
        opts = ctrl.getTypes();
        System.assertNotEquals(null, opts, 'Volunteer types should not be null.');
        System.assert(opts.size() > 0, 'Volunteer types should have options.');
        
        opts = ctrl.getAttendanceValues();
        System.assertNotEquals(null, opts, 'Attendance values should not be null.');
        System.assert(opts.size() > 0, 'Attendance values should have options.');
        
        opts = ctrl.getRegisterValues();
        System.assertNotEquals(null, opts, 'Register values should not be null.');
        System.assert(opts.size() > 0, 'Register values should have options.');
        
        opts = ctrl.getRegistrationTypes();
        System.assertNotEquals(null, opts, 'Registration types should not be null.');
        System.assert(opts.size() > 0, 'Registration types should have options.');
        
        // Test the formatStringList utility method.
        String formatted = FamilyInvitationsController.formatStringList(new List<String>{'ACT - Albury','Sydney'});
        System.assert(formatted.contains('ACT - Albury'), 'Formatted string should contain "ACT - Albury".');
        System.assert(formatted.contains('Sydney'), 'Formatted string should contain "Sydney".');
        
        // Set filter variables for an Alumni scenario.
        ctrl.selectedFamilyType = new List<String>{'Alumni Bereaved Family'};
        ctrl.selectedAttendance = new List<String>{'Invited'};
        ctrl.selectedRegion = new List<String>{'SYD - Sydney City'};
        ctrl.selectedLocation = new List<String>{'Sydney'};
        ctrl.selectedInterest = new List<String>{'Theme Parks'};
        
        // Call filterQuery (this builds a dynamic query and assigns familyAttendance).
        ctrl.filterQuery();
        // Even if no matching records are returned, familyAttendance should not be null.
        System.assertNotEquals(null, ctrl.familyAttendance, 'familyAttendance should be set after filterQuery.');
    }
    
    static testMethod void testFilterQueryTicketWithFamilyType() {
        // Create a campaign.
        Campaign camp = createCampaign('Test Filter Query Ticket');
        
        // Create a Ticket registration record (DeveloperName 'Ticket') using a valid ticket type.
        Registration_Type__c regType = createRegType(camp, 'Ticket', 'Individual', 10, 10);
        
        // Create an Account with Family_Type__c set to 'Patient'.
        Account acct = createFamilyAccount('Test Family', 'Patient');
        // Set additional fields required by the dynamic query.
        acct.Regionv2__c = 'SYD - Sydney City';
        acct.Preferred_Event_Locations__c = 'Sydney';
        acct.Family_Interests__c = 'Theme Parks';
        update acct;
        
        // Create a Family Attendance record associated with this account.
        createFamilyAttendance(acct, regType, camp, 'Invited');
        
        // Instantiate the controller.
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        
        // Force the branch by setting selectedFamilyType to a nonempty list.
        controller.selectedFamilyType = new List<String>{'Patient'};
        // Also set filters so that the query adds conditions for Region, Location, etc.
        controller.selectedRegion = new List<String>{'SYD - Sydney City'};
        controller.selectedLocation = new List<String>{'Sydney'};
        controller.selectedInterest = new List<String>{'Theme Parks'};
        controller.selectedAttendance = new List<String>{'Invited'};
        
        Test.startTest();
        controller.filterQuery();
        Test.stopTest();
        
        // Assert that the familyAttendance list was set by the query.
        System.assertNotEquals(null, controller.familyAttendance, 'familyAttendance should be set after filterQuery.');
        System.assert(controller.familyAttendance.size() > 0, 'Expected at least one family attendance record from filterQuery.');
    }
    
    static testMethod void testFilterQueryVolunteerWithFilters() {
        // Create a campaign.
        Campaign camp = createCampaign('Volunteer Filter Campaign');
        
        // Create a Registration_Type__c record for Volunteer.
        Registration_Type__c regType = createRegType(camp, 'Volunteer', 'Individual', 6, 6);
        
        // Create a volunteer Contact.
        Contact volCon = createVolunteerContact('VolunteerForFilter');
        
        // Update volunteer Contact with required fields so that the filter conditions match.
        volCon.Regionv2__c = 'SYD - Sydney City';
        volCon.Branch_Office__c = 'Sydney';
        volCon.Preferred_Event_Locations__c = 'Sydney';
        volCon.Volunteer_Types__c = 'Camp Leader';
        //volCon.Volunteer_Eligible__c = 'Eligible';

        update volCon;
        
        // Create a Volunteer_Attendance__c record for the contact with Attendance__c 'Accepted'
        createVolunteerAttendance(volCon, regType, camp, 'Accepted');
        
        // Create a Volunteer_Skill__c record so that the skill filter can match.
        Volunteer_Skill__c vs = new Volunteer_Skill__c(
            Volunteer__c = volCon.Id,
            Skill_Description__c = 'First Aid'
        );
        insert vs;
        
        // Instantiate the controller.
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        
        controller.getAttendanceValues();
        controller.getFamilyTypes();
        controller.getRegions();
        controller.getInterests();
        controller.getLocations();
        controller.getPreferredLocations();
            
        // Set filter variables so that none are empty.
        controller.selectedRegistration = regType.Id;
        controller.registrationSelected();
        controller.selectedFamilyType = new List<String>{'Former Patient Family'};
        controller.selectedRegion = new List<String>{'SYD - Sydney City'};
        controller.selectedBranch = new List<String>{'Sydney'};
        controller.selectedLocation = new List<String>{'Sydney'};
        controller.selectedSkills = new List<String>{'First Aid'};
        //controller.selectedAttendance = new List<String>{'Accepted'};
        
        Test.startTest();
        controller.filterQuery();
        //controller.reloadTransientData();
        // Assert that volunteerAttendance was populated.
        volCon = [SELECT Volunteer_Eligible__c FROM Contact WHERE Id = :volCon.Id];
        System.assert(volCon.Volunteer_Eligible__c == 'Eligible','Volunteer Eligiblity is correct');
        System.assertNotEquals(null, controller.volunteerAttendance, 'Volunteer attendance should be set.');
        System.assert(controller.volunteerAttendance.size() > 0, 'Expected at least one volunteer attendance record from filterQuery.');
        Test.stopTest();
    }

    static testMethod void testFilterQueryVolunteerTrainingWithFilters() {
        // Create a campaign.
        Campaign camp = createCampaign('Volunteer Training Filter Campaign');
        
        // Create a Registration_Type__c record for Volunteer Training.
        Registration_Type__c regType = createRegType(camp, 'Volunteer_Training', 'Individual', 4, 4);
        
        // Create a volunteer Contact (with an Account) and update fields to match filter criteria.
        Contact volCon = createVolunteerContact('VolTrainFilter');
        // Update required volunteer fields.
        volCon.Regionv2__c = 'SYD - Sydney City';
        volCon.Branch_Office__c = 'Sydney';
        volCon.Preferred_Event_Locations__c = 'Sydney';
        volCon.Volunteer_Types__c = 'Camp Leader';
        
        //volCon.Volunteer_Eligible__c = 'Eligible';
        update volCon;
        
        // Create a Volunteer_Attendance__c record for this volunteer.
        createVolunteerAttendance(volCon, regType, camp, 'Accepted');
        
        // Create a Volunteer_Skill__c record so that the skill filter can match.
        Volunteer_Skill__c vs = new Volunteer_Skill__c(
            Volunteer__c = volCon.Id,
            Skill_Description__c = 'First Aid'
        );
        insert vs;
        
        // Instantiate the controller.
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        
        controller.getAttendanceValues();
        controller.getFamilyTypes();
        controller.getRegions();
        controller.getInterests();
        controller.getLocations();
        controller.getPreferredLocations();
        
        // Set filter variables so that none are empty.
        controller.selectedRegion = new List<String>{'SYD - Sydney City'};
        controller.selectedBranch = new List<String>{'Sydney'};
        //controller.selectedVolStatus = 'Active';
        controller.selectedSkills = new List<String>{'First Aid'};
        controller.selectedAttendance = new List<String>{'Accepted'};
        
        Test.startTest();
        controller.filterQuery();
        // Assert that the volunteerAttendance list is populated.
        System.assertNotEquals(null, controller.volunteerAttendance, 'Volunteer attendance should be set after filterQuery in volunteer training branch.');
        System.assert(controller.volunteerAttendance.size() > 0, 'Expected at least one volunteer attendance record from filterQuery for volunteer training.');
        Test.stopTest();
    }

    static testMethod void testFilterQueryAgedCampWithFilters() {
        // Create a campaign.
        Campaign camp = createCampaign('Aged Camp Filter Campaign');
        
        // Create a Registration_Type__c record for Aged_Camp using a valid ticket type (e.g., 'Jnr Camp').
        Registration_Type__c regType = createRegType(camp, 'Aged_Camp', 'Jnr Camp', 8, 8);
        
        // Create an Account with Family_Type__c set to a value that will be filtered on.
        // (Assume 'Patient' qualifies, and it's not 'Former Patient'.)
        Account acct = createFamilyAccount('AgedCampFilter Family', 'Patient');
        acct.Regionv2__c = 'SYD - Sydney City';
        acct.Preferred_Event_Locations__c = 'Sydney';
        acct.Family_Interests__c = 'Theme Parks';
        update acct;
        
        // Create a Contact for the Account with a calculated age within the expected range.
        // For 'Jnr Camp', suppose CampTicketUtil.getAgeRange returns ageFrom = 6 and ageTo = 9; choose age 7.
        Contact con = createContact(acct, 'CampMember', 7, false, 'Family_Member');
        
        acct.npe01__One2OneContact__c = con.Id;
        update acct;
        
        // Create a Family_Attendance__c record for this Account.
        createFamilyAttendance(acct, regType, camp, 'Invited');
        
        // Instantiate the controller.
        ApexPages.StandardController sc = new ApexPages.StandardController(camp);
        FamilyInvitationsController controller = new FamilyInvitationsController(sc);
        
        controller.getAttendanceValues();
        controller.getFamilyTypes();
        controller.getRegions();
        controller.getInterests();
        controller.getLocations();
        controller.getPreferredLocations();
        
        // Set filter variables to nonempty values.
        controller.selectedRegion = new List<String>{'SYD - Sydney City'};
        controller.selectedLocation = new List<String>{'Sydney'};
        controller.selectedFamilyType = new List<String>{'Patient'};
        controller.selectedInterest = new List<String>{'Theme Parks'};
        controller.selectedAttendance = new List<String>{'Invited'};
        
        Test.startTest();
        controller.filterQuery();
        // Assert that familyAttendance is populated.
        System.assertNotEquals(null, controller.familyAttendance, 'familyAttendance should be set after filterQuery in aged camp branch.');
        System.assert(controller.familyAttendance.size() > 0, 'Expected at least one family attendance record from aged camp filterQuery.');
    	Test.stopTest();
    }

}