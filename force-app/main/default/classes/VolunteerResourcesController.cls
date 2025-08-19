/********************************************************************************************
* @Name         VolunteerResourcesController
* @Author       Amit Yadav
* @Date         10/22/2023
* @Description  Apex class responsible for handling requests related to volunteer resources
******************************************************************************************* 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Amit Yadav         10/22/2023        Initial Creation                                                      
******************************************************************************************* */
//Apex class responsible for handling requests related to volunteer resources.
public without sharing class VolunteerResourcesController {
    
    //Retrieves volunteer resources data for the volunteer portal and return the Serialized JSON data containing information about online resources.
    @AuraEnabled
    public static String getResources(){
        // Fetching the site details associated with the required permission set.
        List<Site__c> siteList = [SELECT Name , Required_Permission_Set__c , Contact_Access_Field__c , Site_URL__c FROM Site__c WHERE Required_Permission_Set__c = 'Volunteer_Portal_Permissions' LIMIT 1];
        System.debug('list of sites'+siteList);
        String data = '';
        if(siteList.size() > 0){
            // Fetching the page details for online resources based on the site.
            List<Page__c> pageList = [SELECT Content__c , Title__c , Site__c FROM Page__c WHERE Site__c = : siteList[0].Id AND Title__c = 'Online Resources'];
            // Serializing the first page's details to JSON.
            data = JSON.serialize(PageList[0]);
        }
        return data;
    }

//     @AuraEnabled
// public static List<Page__c> getAllResourceSections() {
//     List<Site__c> siteList = [SELECT Id FROM Site__c WHERE Required_Permission_Set__c = 'Volunteer_Portal_Permissions' LIMIT 1];
//     if (siteList.isEmpty()) return new List<Page__c>();
    
//     return [
//         SELECT Title__c, Content__c 
//         FROM Page__c 
//         WHERE Site__c = :siteList[0].Id 
//         AND Title__c != null 
//         ORDER BY Menu_Order__c
//     ];
// }
@AuraEnabled
public static Map<String, Object> getAllResourceSectionsWithNested() {
    Map<String, Object> resultMap = new Map<String, Object>();

    // Fetch Site
    List<Site__c> siteList = [
        SELECT Id FROM Site__c 
        WHERE Required_Permission_Set__c = 'Volunteer_Portal_Permissions' 
        LIMIT 1
    ];
    if (siteList.isEmpty()) return resultMap;

    Id siteId = siteList[0].Id;

    List<Page__c> normalPages = [
        SELECT Title__c, Content__c, Menu_Order__c 
        FROM Page__c 
        WHERE Site__c = :siteId 
        AND Title__c IN ('Program Policies','Important Volunteer Information','Position Descriptions','Camp Quality info') 
        AND Parent_Page__r.Title__c = null

        ORDER BY Menu_Order__c
    ];
    resultMap.put('normalPages', normalPages);

    // Fetch nested children for "Additional resources & blurbs"
    List<String> nestedLabels = new List<String>{'ADHD', 'Anxiety','Tourette Syndrome','Autism'};
    List<Page__c> nestedPages = [
        SELECT Title__c, Content__c 
        FROM Page__c 
        WHERE Site__c = :siteId 
        AND Title__c IN :nestedLabels
    ];
    resultMap.put('nestedParentLabel', 'Additional resources & blurbs');
    resultMap.put('nestedChildren', nestedPages);

       // Fetch nested children for "Working with Children Checks"
    List<String> nestedLabelsWWCC = new List<String>{'Australian capital territory', 'New South Wales', 'Northern Territory','Queensland','South Australia','Tasmania','Victoria','Western Australia'}; 
    List<Page__c> nestedPagesWWCC = [
    SELECT Title__c, Content__c 
    FROM Page__c 
    WHERE Site__c = :siteId 
    AND Title__c IN :nestedLabelsWWCC
];
    resultMap.put('nestedParentLabel_WWCC', 'Working with Children Checks');
    resultMap.put('nestedChildren_WWCC', nestedPagesWWCC);

    return resultMap;
}


}