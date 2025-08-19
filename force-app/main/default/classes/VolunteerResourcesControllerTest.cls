/********************************************************************************************
* @Name         VolunteerResourcesControllerTest
* @Author       Amit Yadav
* @Date         12/01/2023
* @Description  VolunteerResourcesControllerTest class contains test methods to validate 
				the behavior of methods in the VolunteerResourcesController class. 
				It focuses on testing various functionalities and cover positive negative senario.
******************************************************************************************* 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Amit Yadav         12/01/2023        Initial Creation                                                      
******************************************************************************************* */
@isTest
public class VolunteerResourcesControllerTest {
    
    @testSetup
    public static void testData(){
        // Creating a test Site data  
        Site__c si = new Site__c();
        si.Name = 'testSite';
        si.Required_Permission_Set__c = 'Volunteer_Portal_Permissions';
        si.Contact_Access_Field__c = 'testContactAccess';
        si.Site_URL__c = 'siteUrl';
        insert si;
        // Creating a test Page data  
        Page__c pg = new Page__c();
        pg.Content__c = 'text contenct on a page';
        pg.Title__c = 'Online Resources';
        pg.Site__c = si.Id;
        insert pg;
    }
    
    @isTest
    public static void testcheckResource(){
        
        Test.startTest();
        // Calling the getResources method.
        String resources = VolunteerResourcesController.getResources();       
        // Assuming getResources should return a non-null list
        System.assertNotEquals(null, resources, 'Resource list should not be null');
        Test.stopTest();
            
    }

       @isTest
    public static void testGetAllResourceSectionsWithNested_Positive() {
        // Fetch the existing Site__c created in @testSetup
        Site__c testSite = [SELECT Id FROM Site__c WHERE Required_Permission_Set__c = 'Volunteer_Portal_Permissions' LIMIT 1];

        // Create top-level pages
        List<Page__c> topLevelPages = new List<Page__c>();
        for (String title : new List<String>{'Program Policies','Important Volunteer Information','Success Profiles','Camp Quality info'}) {
            topLevelPages.add(new Page__c(
                Title__c = title,
                Content__c = 'Top-level content for ' + title,
                Site__c = testSite.Id
            ));
        }
        insert topLevelPages;

        // Create nested pages for "Additional resources & blurbs"
        List<Page__c> nestedPages = new List<Page__c>();
        for (String title : new List<String>{'ADHD', 'Anxiety','Tourette Syndrome','Autism'}) {
            nestedPages.add(new Page__c(
                Title__c = title,
                Content__c = 'Nested content for ' + title,
                Site__c = testSite.Id
            ));
        }
        insert nestedPages;

        // Create nested pages for "Working with Children Checks"
        List<Page__c> wwccPages = new List<Page__c>();
        for (String title : new List<String>{'Australian capital territory', 'New South Wales', 'Northern Territory','Queensland','South Australia','Tasmania','Victoria','Western Australia'}) {
            wwccPages.add(new Page__c(
                Title__c = title,
                Content__c = 'WWCC content for ' + title,
                Site__c = testSite.Id
            ));
        }
        insert wwccPages;

        Test.startTest();
        Map<String, Object> result = VolunteerResourcesController.getAllResourceSectionsWithNested();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result map should not be null');
        System.assert(result.containsKey('normalPages'), 'Result map should contain normalPages');
        System.assert(result.containsKey('nestedChildren'), 'Result map should contain nestedChildren');
        System.assert(result.containsKey('nestedChildren_WWCC'), 'Result map should contain nestedChildren_WWCC');
        System.assertEquals('Additional resources & blurbs', result.get('nestedParentLabel'));
        System.assertEquals('Working with Children Checks', result.get('nestedParentLabel_WWCC'));
    }

    @isTest
    public static void testGetAllResourceSectionsWithNested_NoSite() {
        // Delete the site to simulate no Site__c found
        delete [SELECT Id FROM Site__c WHERE Required_Permission_Set__c = 'Volunteer_Portal_Permissions' LIMIT 1];

        Test.startTest();
        Map<String, Object> result = VolunteerResourcesController.getAllResourceSectionsWithNested();
        Test.stopTest();

        System.assertEquals(0, result.size(), 'If no site is found, result map should be empty');
    }

    @isTest
    public static void testGetResources_NoSite() {
        // Delete the site to simulate no Site__c found
        delete [SELECT Id FROM Site__c WHERE Required_Permission_Set__c = 'Volunteer_Portal_Permissions' LIMIT 1];

        Test.startTest();
        String resources = VolunteerResourcesController.getResources();
        Test.stopTest();

        System.assertEquals('', resources, 'If no site is found, should return empty string');
    }

}