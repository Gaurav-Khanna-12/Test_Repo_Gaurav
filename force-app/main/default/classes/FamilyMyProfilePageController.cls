/***********************************************************************************************************************************************
* @Name         FamilyMyProfilePageController
* @Author       Amit Yadav
* @Date         01/26/2023
* @Description  Apex class is to handle profile page data this class retrive the the data from multiple object and save the data in the backend
************************************************************************************************************************************************ 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Amit Yadav         01/26/2023       Initial Creation                                                      
******************************************************************************************* */
//Apex class is to handle family profile page data this class retrive the the data from multiple object and update the records in the backend.
public without sharing class FamilyMyProfilePageController {
    // This method fetches the family member attendance from contacts
    /*
    @input: List<String> contIds
    */ 
    @AuraEnabled(cacheable=true)
    public static List<Family_Member_Attendance__c> getfamliymemberAttendance(List<String> conIds){
        if(conIds == null || conIds.isEmpty()){
           return null;
        }
        try {
            return
             [select 
            id,
            contact__c
            ,contact__r.name,
            Requires_Medication_or_Vitamins__c,
            AC_Additional_Support_Routines__c,
            AC_Additional_Support_Other__c,
            AC_Behaviours_Requiring_Support__c,
            AC_Behavioural_Support_Other__c,
            OTC_Standard__c,
            OTC_Comments__c,
            Currently_on_Treatment__c,
            Has_Central_Line__c,
            Has_Portacath__c,
            Medication_and_Vitamins__c,	
            Transport_Pick_Up_Required__c,
            Transport_Pick_Up_Location__c,
            Transport_Drop_Off_Required__c,
            Transport_Drop_Off_Location__c,
            Transportation_Comments__c		
             FROM 
             Family_Member_Attendance__c 
             WHERE 
             contact__c IN :conIds];
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    //This method is used to get family data and assigning the values in the wrapper class variable.
   @AuraEnabled
    public static String getFamilyProfiledata(String recUserId) {
    String decryptedString = FamilyPortalLoginController.decryptedData(recUserId);
    System.debug('Decrypted User ID: ' + decryptedString);

    // Retrieve the current user's information
    List<User> usList = [SELECT Id, ContactId FROM User WHERE Id =:decryptedString];
    if (usList.isEmpty()) {
       System.debug('No User found for the given ID');
    }
    System.debug('User List: ' + usList);

    // Ensure that the user has an associated contact
    if (usList[0].ContactId == null) {
        System.debug('User does not have an associated Contact.');
    }

    // Query for the user's contact and related data
    List<Contact> conList = [SELECT Id, Email, MobilePhone, Phone, MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry,Photo_and_Video_Camp_Sharing__c	,Photo_and_Video_Public_Sharing__c, 
                             Account.Preferred_Event_Locations__c, Account.Family_Interests__c,
                             Account.ATSIC__c,Account.Languages_at_Home__c, 
                             Account.media_opt_in_take_video_photos__c, Account.media_opt_in_share_participants__c, 
                             Account.Media_permission_Public_2019__c, Account.Media_permission_corporate_2019__c, 
                             Account.media_opt_in_share_participants_child__c, Account.Media_permission_Public_2019_Child__c, 
                             Account.Image_Opt_In_Permission_Corporate_Child__c, Account.Home_Phone__c, Account.Mobile_Phone__c ,LastModifiedDate
                             FROM Contact WHERE Id =:usList[0].ContactId LIMIT 1];

    if (conList.isEmpty()) {
        System.debug('No Contact found for the given User.');
    }

    System.debug('Contact List: ' + conList);

    // Create a wrapper object to store the user's profile data
    WrapperVoluteerData familyProfile = new WrapperVoluteerData();
    familyProfile.mobilePhone = conList[0].MobilePhone;
    familyProfile.phone = conList[0].Phone;
    familyProfile.email = conList[0].Email;
    familyProfile.street = conList[0].MailingStreet;
    familyProfile.city = conList[0].MailingCity;
    familyProfile.state = conList[0].MailingState;
    familyProfile.postalCode = conList[0].MailingPostalCode;
    familyProfile.country = conList[0].MailingCountry;
    familyProfile.conId = conList[0].Id;
    familyProfile.preferredEventLocations = conList[0].Account.Preferred_Event_Locations__c;
    familyProfile.familyInterest = conList[0].Account.Family_Interests__c;
    familyProfile.videoCampSharing = conList[0].Photo_and_Video_Camp_Sharing__c;
    familyProfile.videoPublicSharing = conList[0].Photo_and_Video_Public_Sharing__c;
    familyProfile.isLander = conList[0].Account.ATSIC__c;
    familyProfile.languageAtHome = conList[0].Account.Languages_at_Home__c;
    
    // Get family members with RecordType "Family_Member" from the same account, excluding the primary contact
    Id familyMemberRecordTypeId = Schema.SObjectType.Contact.getRecordTypeInfosByDeveloperName().get('Family_Member').getRecordTypeId();
    
    List<Contact> familyMembers = [SELECT Id, Name, Shirt_Size__c, Swimming_Ability__c, Family_Member_Type__c, Birthdate, Preferred_First_Name__c  ,
                                        (Select 
                                        contentDocumentId, 
                                        contentDocument.Title,
                                        contentDocument.LatestPublishedVersionId 
                                        FROM 
                                        CONTENTDOCUMENTLINKS 
                                        ORDER BY 
                                        CONTENTDOCUMENT.CREATEDDATE 
                                        DESC LIMIT 1)
                                   FROM Contact 
                                   WHERE AccountId = :conList[0].AccountId 
                                   AND RecordTypeId = :familyMemberRecordTypeId
                                   AND Id != :conList[0].Id
                                   ORDER BY Name];
                                   

    System.debug('Found ' + familyMembers.size() + ' family members with Family_Member RecordType for account: ' + conList[0].AccountId);
    for (Contact member : familyMembers) {
        System.debug('Family member: ' + member.Name + ' (ID: ' + member.Id + ')');
    }
    
    familyProfile.contactList = familyMembers;

    //This will set last Updated Date
    String isoDateString = conList[0].LastModifiedDate.format('yyyy-MM-dd\'T\'HH:mm:ss.SSSZ');
    DateTime lastModifiedDateTime = DateTime.valueOf(conList[0].LastModifiedDate);
    String formattedDate = lastModifiedDateTime.format('MMMM dd, yyyy');
    familyProfile.lastUpdatedDate = formattedDate;
        
        
    // Retrieve special needs data related to the contact
    List<Special_Needs__c> specialList = new List<Special_Needs__c>();

    if (conList[0].Id != null) {
        specialList = [SELECT Id, Long_Description__c, RecordTypeId, Comments__c,
                        Causes_an_Anaphylactic_Reaction__c,
                         Contact__c 
                       FROM Special_Needs__c WHERE Contact__c = :conList[0].Id];
    }

    System.debug('Special Needs List: ' + specialList);

    // If special needs records exist, add them to the profile
    if (!specialList.isEmpty()) {
        List<DietWrapper> dietList = new List<DietWrapper>();
        List<SpeNeedWrapper> speList = new List<SpeNeedWrapper>();

        for(Special_Needs__c spe : specialList){
            if(spe.RecordTypeId == Schema.SObjectType.Special_Needs__c.getRecordTypeInfosByDeveloperName().get('Special_Need').getRecordTypeId()){
                SpeNeedWrapper speWrap = new SpeNeedWrapper();
                speWrap.specNeedDescription = spe.Long_Description__c;
                speWrap.specNeedComment = spe.Comments__c;
                speWrap.id = spe.Id;
                speWrap.recordId = spe.Id;
                speWrap.specneedreaction=spe.Causes_an_Anaphylactic_Reaction__c;
                speList.add(speWrap);
            }
            if(spe.RecordTypeId == Schema.SObjectType.Special_Needs__c.getRecordTypeInfosByDeveloperName().get('Dietary_Requirement').getRecordTypeId()){
                DietWrapper dietWrap = new DietWrapper();
                dietWrap.dietDescription = spe.Long_Description__c;
                dietWrap.dietComment = spe.Comments__c;
                dietWrap.id = spe.Id;
                dietWrap.recordId = spe.Id;
                dietWrap.dietreaction= spe.Causes_an_Anaphylactic_Reaction__c;
                dietList.add(dietWrap);
            }
        }

        if(!dietList.isEmpty()){
            familyProfile.dietList = dietList;
        }
        if(!speList.isEmpty()){
            familyProfile.speNeedList = speList;
        }
    }

    // Serialize the wrapper object to JSON for return
    return JSON.serialize(familyProfile);
}
public class WrapperFamilyPreferences {
    @AuraEnabled public Boolean mediaOptInTakeVideoPhotos;
    @AuraEnabled public Boolean mediaOptInShareParticipants;
    @AuraEnabled public String preferredEventLocations;
    @AuraEnabled public String familyInterest;          
}

@AuraEnabled
public static String saveFamilyPreferences(String jsonData, String recUserId) {
    try {
        // Deserialize JSON into wrapper
        WrapperFamilyPreferences prefs =
            (WrapperFamilyPreferences) JSON.deserialize(jsonData, WrapperFamilyPreferences.class);

        // Decrypt the User Id
        String decryptedString = FamilyPortalLoginController.decryptedData(recUserId);

        // Fetch User with Contact and Account
        User u = [
            SELECT Id, ContactId, Contact.AccountId
            FROM User
            WHERE Id = :decryptedString
            LIMIT 1
        ];

        if (u.ContactId == null) {
            return 'User does not have an associated Contact.';
        }

        // Convert Boolean to "Yes"/"No"
        String takePhotosPicklist = prefs.mediaOptInTakeVideoPhotos ? 'Yes' : 'No';
        String sharePublicPicklist = prefs.mediaOptInShareParticipants ? 'Yes' : 'No';

        // Prepare Contact update
        Contact conToUpdate = new Contact(
            Id = u.ContactId,
            Photo_and_Video_Camp_Sharing__c   = takePhotosPicklist,
            Photo_and_Video_Public_Sharing__c = sharePublicPicklist
        );

        // Prepare Account update
        Account accToUpdate;
        if (u.Contact.AccountId != null) {
            accToUpdate = new Account(
                Id = u.Contact.AccountId,
                Preferred_Event_Locations__c = prefs.preferredEventLocations,
                Family_Interests__c = prefs.familyInterest
            );
        }

        List<SObject> updates = new List<SObject>{ conToUpdate };
        if (accToUpdate != null) {
            updates.add(accToUpdate);
        }
        update updates;

        return 'Preferences Saved Successfully';
    }
    catch (Exception e) {
        System.debug('Error saving preferences: ' + e.getMessage());
        return 'Error: ' + e.getMessage();
    }
}

/* Method to add profile image on contact*/
@AuraEnabled
public static string saveProfileImage(String conId, string imageBlob,string filename){
    string BASE_URL = System.URL.getOrgDomainUrl().toExternalForm().replace('.my.salesforce.com','.file.force.com');
    if(string.isBlank(imageBlob)|| imageBlob== null){return 'No image data found!';}
    Blob fileBlob = EncodingUtil.base64Decode(imageBlob);
    if(imageBlob == null){return null;}
    try{
        // Create a new ContentVersion record
        ContentVersion contentVersion = new ContentVersion();
        contentVersion.Title = filename;
        contentVersion.PathOnClient = filename ;
        contentVersion.VersionData = fileBlob;
        insert contentVersion;
        // Retrieve the ContentDocumentId (the parent record of ContentVersion)
        //ContentDocument contentDocument = [SELECT Id FROM ContentDocument WHERE Id = :contentVersion.ContentDocumentId LIMIT 1];
        ContentVersion = [select id, ContentDocumentId from ContentVersion where id = :contentVersion.Id];
        // Create a ContentDocumentLink to link the file to the Contact (or any other record)
        ContentDocumentLink contentDocLink = new ContentDocumentLink();
        //ontentDocLink.ContentDocumentId = contentDocument.Id;
        contentDocLink.ContentDocumentId = contentVersion.ContentDocumentId;
        contentDocLink.LinkedEntityId = conId;  // This links the file to the Contact record
        contentDocLink.ShareType = 'V'; // 'V' means Viewer
        contentDocLink.Visibility = 'AllUsers'; // Make it visible to all users
        insert contentDocLink;
        String imageURL = BASE_URL + '/sfc/servlet.shepherd/version/renditionDownload?rendition=THUMB720BY480&versionId='+contentVersion.Id;
        ContentDistribution contentDistribution = new ContentDistribution();
        contentDistribution.ContentVersionId = contentVersion.Id;
        contentDistribution.Name=filename;
        //contentDistribution.PreferencesAllowViewinBrowser = true;
        // insert contentDistribution;
        // contentDistribution =  [select DistributionPublicUrl from ContentDistribution where ContentVersionId = :contentVersion.Id];
        return imageURL; // Return the URL of the uploaded image
        // return contentDistribution.distributionPublicUrl; // Return the ContentVersion Id as confirmation
    }catch(exception e)
    {
        throw new AuraHandledException('Error saving profile image: ' + e.getMessage() + '<->' + e.getlineNumber() + '<->'+ e.getStackTraceString());
    }
} 
    //Retrieves contact and account data related to the current user for display in the component.
    @AuraEnabled
    public static List<Contact> getConDatafortable(String recUserId){
        String decryptedString = FamilyPortalLoginController.decryptedData(recUserId);
        
        List<User> usList = new List<User>();
        usList = [SELECT Id, ContactId FROM User WHERE Id = :decryptedString];
        
        List<Contact> conList = [SELECT Id, AccountId, Email, Phone, MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry, Account.Preferred_Event_Locations__c, Account.Family_Interests__c,
                                 Account.media_opt_in_take_video_photos__c, Account.media_opt_in_share_participants__c, Account.Media_permission_Public_2019__c, Account.Media_permission_corporate_2019__c,
                                 Account.media_opt_in_share_participants_child__c, Account.Media_permission_Public_2019_Child__c, Account.Image_Opt_In_Permission_Corporate_Child__c, Account.Home_Phone__c,
                                 Account.Mobile_Phone__c, Swimming_Ability__c, Shirt_Size__c, Name, Family_Member_Type__c, Birthdate FROM CONTACT WHERE Id=:usList[0].ContactId AND npsp__Deceased__c = false AND Exclude_From_Portal__c = false];
        
        LIST<ACCOUNT> accList = [SELECT Id, Name, (SELECT Id, Name, Shirt_Size__c, Swimming_Ability__c, Family_Member_Type__c, Birthdate FROM CONTACTS WHERE npsp__Deceased__c = false AND Exclude_From_Portal__c = false) FROM ACCOUNT WHERE Id=:conList[0].AccountId]; 
        return accList[0].Contacts;
    }
    
    //This method display the contact and special need data in the portal
    @AuraEnabled
    public static String getTableBtnData(String contId){
        
        List<Contact> conList = [Select Id, Name, Shirt_Size__c, Swimming_Ability__c FROM Contact WHERE Id=:contId];
        List<Special_Needs__c> specialList = [Select Id, Long_Description__c, RecordTypeId ,Comments__c, Contact__c From  Special_Needs__c Where Contact__c =: conList[0].Id];
        
        WrapperVoluteerData tableProfile = new WrapperVoluteerData();
        
        tableProfile.shirtSize = conList[0].Shirt_Size__c;
        tableProfile.swimmingAbility = conList[0].Swimming_Ability__c;
        
        if(specialList.size() > 0 ){
            // Populate the wrapper object with special needs data
            List<DietWrapper> dietList = new List<DietWrapper>();
            List<SpeNeedWrapper> speList = new List<SpeNeedWrapper>();
            for(Special_Needs__c spe : specialList){
                if(spe.RecordTypeId == Schema.SObjectType.Special_Needs__c.getRecordTypeInfosByDeveloperName().get('Special_Need').getRecordTypeId()){
                    SpeNeedWrapper speWrap = new SpeNeedWrapper();
                    speWrap.specNeedDescription = spe.Long_Description__c;
                    speWrap.specNeedComment = spe.Comments__c;
                    speWrap.id = spe.Id;
                    speWrap.recordId = spe.Id;
                    speList.add(speWrap);
                    system.debug('Check table diet---->'+speList);
                }
                if(spe.RecordTypeId == Schema.SObjectType.Special_Needs__c.getRecordTypeInfosByDeveloperName().get('Dietary_Requirement').getRecordTypeId()){
                    DietWrapper dietWrap = new DietWrapper();
                    dietWrap.dietDescription = spe.Long_Description__c;
                    dietWrap.dietComment = spe.Comments__c;
                    dietWrap.id = spe.Id;
                    dietWrap.recordId = spe.Id;
                    dietList.add(dietWrap);
                    system.debug('Check table diet---->'+dietList);
                }
            }
            if(dietList.size() > 0 ){
                tableProfile.dietList = dietList;
                system.debug('Check table diet---->'+ tableProfile.dietList);
            }
            if(speList.size() > 0 ){
                tableProfile.speNeedList = speList;
                system.debug('Check table Speial---->'+ tableProfile.speNeedList);
            }
        }
        return JSON.serialize(tableProfile);         
    }
    
    
    //This method is to retrive and return the prefered event location picklist value.
    @AuraEnabled(cacheable=true)
    public Static List<String> locationInProfile(){
        List<String> pickListValuesList = new List<String>();
        
        // Describe the field to get its metadata
        Schema.DescribeFieldResult fieldResult = Account.Preferred_Event_Locations__c.getDescribe();
        
        // Get the picklist values
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
        
        // Iterate through the picklist values and add them to the list
        for (Schema.PicklistEntry pickListVal : ple) {
            pickListValuesList.add(pickListVal.getValue());
        }             
        return pickListValuesList;
    }
    
    @AuraEnabled(cacheable=true)
    public Static List<String> familyInterestData(){
        List<String> familypickListValuesList = new List<String>();        
        // Describe the field to get its metadata
        Schema.DescribeFieldResult fieldResult = Account.Family_Interests__c.getDescribe();        
        // Get the picklist values
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();        
        for (Schema.PicklistEntry pickListVal : ple) {
            familypickListValuesList.add(pickListVal.getValue());
        }     
        
        return familypickListValuesList;
    }
    //get picklist values from account
    @AuraEnabled()
    public static List<String> getPicklistValuesforAccount(String fieldName) {
        try{
            if(String.isBlank(fieldName)){
                return new List<String>{'Field name is blank'};
            }
        Schema.DescribeFieldResult fieldDescribe = Schema.SObjectType.Account
            .fields.getMap().get(fieldName).getDescribe();
        // Get picklist values
        List<Schema.PicklistEntry> picklistEntries = fieldDescribe.getPicklistValues();
        List<String> values = new List<String>();
        for (Schema.PicklistEntry entry : picklistEntries) {
            values.add(entry.getValue()); // Use getLabel() if you want the label instead
        }
        return values;
        }catch(Exception e){
            return new List<String>{'Nothing found failed+ ' + e.getMessage()};
        }
    }
   // METHOD FOR DETAILS TAB: Updates main user contact info (email, phone, address, etc.)
   @AuraEnabled
    public static String savefamilyData(String jsonData, String recUserId) {
        // Deserialize the JSON data into a WrapperVoluteerData object
        WrapperVoluteerData familyWrap = (WrapperVoluteerData) JSON.deserialize(jsonData, WrapperVoluteerData.class);
        // Decrypt the User ID to get the Contact ID
        String decryptedString = FamilyPortalLoginController.decryptedData(recUserId);
        // Query the current user's contact information
        List<User> uList = [SELECT Id, ContactId FROM User WHERE Id = :decryptedString LIMIT 1];
        if (uList.isEmpty()) {
            return 'User not found.';
        }
        // Fetch the Contact record associated with the user
        List<Contact> conList = [SELECT Id, Email, MobilePhone, Phone, MailingStreet, MailingCity, MailingState, MailingPostalCode, MailingCountry, Shirt_Size__c, Swimming_Ability__c,AccountId FROM Contact WHERE Id = :uList[0].ContactId LIMIT 1];
        if (conList.isEmpty()) {
            return 'Contact record not found.';
        }
        // Update the Contact record with the new data from the familyWrap object
        Contact con = conList[0];
        con.Email = familyWrap.email;
        con.MobilePhone = familyWrap.mobilePhone;
        con.Phone = familyWrap.phone;
        con.MailingStreet = familyWrap.street;
        con.MailingCity = familyWrap.city;
        con.MailingState = familyWrap.state;
        con.MailingPostalCode = familyWrap.postalCode;
        con.MailingCountry = familyWrap.country;
        con.Shirt_Size__c = familyWrap.shirtSize;
        con.Swimming_Ability__c = familyWrap.swimmingAbility;
        // Ensure the Contact ID is set (important for the update operation)
        con.Id = familyWrap.conId;
        // Update the Contact record
        update con;
        if (con.AccountId != null && familyWrap.isLander != null) {
        Account acc = new Account(Id = con.AccountId);
        acc.ATSIC__c = familyWrap.isLander;
        acc.Languages_at_Home__c = familyWrap.languageAtHome;
        update acc;
        }
        return 'Family Data Saved';
    }

    // LEGACY METHOD: Mixed family member updates with special needs (complex, use new updateFamilyMemberData instead)
    @AuraEnabled
    public static String updatetableData(String tableJsonData , String contId){
        try {
            System.debug('=== STARTING updatetableData ===');
            System.debug('tableJsonData: ' + tableJsonData);
            System.debug('contId: ' + contId);
            
            // Validate input parameters
            if (String.isBlank(contId)) {
                throw new AuraHandledException('Contact ID is required');
            }
            
            WrapperVoluteerData tableWrap = (WrapperVoluteerData) JSON.deserialize(tableJsonData, WrapperVoluteerData.class);
            System.debug('Deserialized tableWrap: ' + JSON.serialize(tableWrap));
            
            // Query Contact record with validation
            List<Contact> con = [Select Id, Name, Shirt_Size__c, Birthdate, Preferred_First_Name__c FROM Contact WHERE Id =: contId];
            if (con.isEmpty()) {
                throw new AuraHandledException('Contact record not found with ID: ' + contId);
            }
            System.debug('Found Contact record: ' + JSON.serialize(con[0]));
        List<Special_Needs__c> specialList = [Select Id, Long_Description__c, RecordTypeId ,Comments__c, Contact__c From  Special_Needs__c Where Contact__c =: con[0].Id];
        // Initialize a list to store Special Needs records to upsert
        List<Special_Needs__c> speListToUpsert = new List<Special_Needs__c>();
        
        //Adding the special need and dietary record in the list and upserting it.
        for(DietWrapper diet : tableWrap.dietList){
            if(!String.isBlank(diet.dietDescription)){
                if(!String.isBlank(diet.recordId)){
                    Special_Needs__c spe = new Special_Needs__c();
                    spe.Id = diet.recordId;
                    spe.Long_Description__c = diet.dietDescription;
                    spe.comments__c = diet.dietComment;
                    speListToUpsert.add(spe);
                }
                else{
                    Special_Needs__c spe = new Special_Needs__c();
                    spe.Contact__c = con[0].Id;
                    spe.RecordTypeId = Schema.SObjectType.Special_Needs__c.getRecordTypeInfosByDeveloperName().get('Dietary_Requirement').getRecordTypeId();
                    spe.Long_Description__c = diet.dietDescription;
                    spe.Comments__c = diet.dietComment;
                    speListToUpsert.add(spe);
                }
            }
        }
        
        for(SpeNeedWrapper speNeed : tableWrap.speNeedList){
            if(!String.isBlank(speNeed.specNeedDescription)){
                if(!String.isBlank(speNeed.recordId)){
                    Special_Needs__c spe = new Special_Needs__c();
                    spe.Id = speNeed.recordId;
                    spe.Long_Description__c = speNeed.specNeedDescription;
                    spe.comments__c = speNeed.specNeedComment;
                    speListToUpsert.add(spe);
                }
                else{
                    Special_Needs__c spe = new Special_Needs__c();
                    spe.Contact__c = con[0].Id;
                    spe.RecordTypeId = Schema.SObjectType.Special_Needs__c.getRecordTypeInfosByDeveloperName().get('Special_Need').getRecordTypeId();
                    spe.Long_Description__c = speNeed.specNeedDescription;
                    spe.Comments__c = speNeed.specNeedComment;
                    speListToUpsert.add(spe);
                }
            }
        }
        
        if(speListToUpsert.size() > 0){
            upsert speListToUpsert;
        } 
        
        Set<Id> deleteNeedIds = new Set<Id>();
        List<Special_Needs__c> speListForDelete = new List<Special_Needs__c>();
        
        if(tableWrap.speNeedDelete != null){
            for(speNeedDelete speDel : tableWrap.speNeedDelete){
                deleteNeedIds.add(speDel.id);
            }
            speListForDelete = [Select Id, Long_Description__c, RecordTypeId ,Comments__c, Contact__c From  Special_Needs__c where ID IN : deleteNeedIds ];
        }
        
        if(speListForDelete.size() > 0){           
            delete speListForDelete;                     
        }
        // Update user's contact information
        System.debug('Before update - Original contact: ' + JSON.serialize(con[0]));
        
        con[0].Shirt_Size__c = tableWrap.shirtSize;
        if (tableWrap.birthday != null && String.isNotBlank(String.valueOf(tableWrap.birthday))) {
            System.debug('Updating birthday: ' + tableWrap.birthday);
            con[0].Birthdate = Date.valueOf(String.valueOf(tableWrap.birthday));
        }
        if (String.isNotBlank(tableWrap.name)) {
            System.debug('Updating preferred name: ' + tableWrap.name);
            con[0].Preferred_First_Name__c = tableWrap.name;
        }
        
        System.debug('Before update - Modified contact: ' + JSON.serialize(con[0]));
        
        // Perform the update with detailed logging
        Database.SaveResult saveResult = Database.update(con[0], false);
        if (saveResult.isSuccess()) {
            System.debug('Contact updated successfully: ' + con[0].Id);
            System.debug('=== COMPLETED updatetableData SUCCESSFULLY ===');
            return 'Table Data Saved';
        } else {
            String errorMessage = 'Failed to update Contact: ';
            for (Database.Error error : saveResult.getErrors()) {
                errorMessage += error.getMessage() + '; ';
                System.debug('Update Error: ' + error.getMessage());
            }
            throw new AuraHandledException(errorMessage);
        }
        
        } catch (Exception e) {
            System.debug('Exception in updatetableData: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error updating contact data: ' + e.getMessage());
        }
    }
    
    // METHOD FOR FAMILY MEMBERS TAB: Updates individual family member contact info (name, birthdate, shirt size)
    @AuraEnabled
    public static String updateFamilyMemberData(String familyMemberJsonData, String familyMemberContactId) {
        try {
            System.debug('=== STARTING updateFamilyMemberData ===');
            System.debug('familyMemberJsonData: ' + familyMemberJsonData);
            System.debug('familyMemberContactId: ' + familyMemberContactId);
            
            // Validate input parameters
            if (String.isBlank(familyMemberContactId)) {
                throw new AuraHandledException('Family Member Contact ID is required');
            }
            
            // Deserialize the JSON data into our wrapper
            FamilyMemberWrapper memberData = (FamilyMemberWrapper) JSON.deserialize(familyMemberJsonData, FamilyMemberWrapper.class);
            System.debug('Deserialized memberData: ' + JSON.serialize(memberData));
            
            // Query the Family Member Contact record
            List<Contact> familyMemberContacts = [
                SELECT Id, Name, Shirt_Size__c, Birthdate, Preferred_First_Name__c 
                FROM Contact 
                WHERE Id = :familyMemberContactId 
                LIMIT 1
            ];
            
            if (familyMemberContacts.isEmpty()) {
                throw new AuraHandledException('Family Member Contact record not found with ID: ' + familyMemberContactId);
            }
            
            Contact familyMember = familyMemberContacts[0];
            System.debug('Found Family Member Contact: ' + JSON.serialize(familyMember));
            
            // Update only the family member specific fields
            if (String.isNotBlank(memberData.preferredFirstName)) {
                familyMember.Preferred_First_Name__c = memberData.preferredFirstName;
                System.debug('Updating Preferred_First_Name__c: ' + memberData.preferredFirstName);
            }
            
            if (String.isNotBlank(memberData.shirtSize)) {
                familyMember.Shirt_Size__c = memberData.shirtSize;
                System.debug('Updating Shirt_Size__c: ' + memberData.shirtSize);
            }
            
            if (memberData.birthdate != null) {
                familyMember.Birthdate = memberData.birthdate;
                System.debug('Updating Birthdate: ' + memberData.birthdate);
            }
            
            System.debug('Before update - Family Member Contact: ' + JSON.serialize(familyMember));
            
            // Perform the update
            Database.SaveResult saveResult = Database.update(familyMember, false);
            if (saveResult.isSuccess()) {
                System.debug('Family Member Contact updated successfully: ' + familyMember.Id);
                System.debug('=== COMPLETED updateFamilyMemberData SUCCESSFULLY ===');
                return 'Family Member Data Saved Successfully';
            } else {
                String errorMessage = 'Failed to update Family Member Contact: ';
                for (Database.Error error : saveResult.getErrors()) {
                    errorMessage += error.getMessage() + '; ';
                    System.debug('Update Error: ' + error.getMessage());
                }
                throw new AuraHandledException(errorMessage);
            }
            
        } catch (Exception e) {
            System.debug('Exception in updateFamilyMemberData: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error updating family member data: ' + e.getMessage());
        }
    }
    
    //This method return the home page object record based on certain criteria 
    @AuraEnabled
    public static Page__c homePageContect(){        
        Page__c pg = [Select Id, Name, Site__r.Name, Content__c FROM Page__c WHERE NAME ='Home Page' AND Site__r.Name = 'Camp Quality Families' Limit 1];
        return pg;
    }
    
    
    //This method allows a user to contact support and calling method from another class and return message.
    @AuraEnabled
    public static String contactUs(String subject, String details, String reason, String userId){
        // Create a support case and get a success message
        String successMsg = PortalContactUs.createCase(subject,details,reason, userId);
        return successMsg;
    }
   
    //Wrapper class variable
    public class WrapperVoluteerData{
        
        //Contact's field
        @AuraEnabled public String email {get;set;}
        @AuraEnabled public String street {get;set;}
        @AuraEnabled public String postalCode {get;set;}
        @AuraEnabled public String country {get;set;}
        @AuraEnabled public String city {get;set;}
        @AuraEnabled public String state {get;set;}
        @AuraEnabled public String name {get;set;}
        @AuraEnabled public String relationship {get;set;}
        @AuraEnabled public Date birthday {get;set;}
        @AuraEnabled public String conId {get;set;}
        @AuraEnabled public String lastUpdatedDate {get;set;}
        @AuraEnabled public String videoPublicSharing{get;set;}
        @AuraEnabled public String videoCampSharing{get;set;}
        @AuraEnabled public Boolean isLander{get;set;}
        @AuraEnabled public String languageAtHome{get;set;}
        
        //Account's field
        @AuraEnabled public String preferredEventLocations {get;set;}
        @AuraEnabled public String familyInterest {get;set;}
        @AuraEnabled public String phone {get;set;}
        @AuraEnabled public String mobilePhone {get;set;}
        @AuraEnabled public String shirtSize {get;set;}
        @AuraEnabled public String swimmingAbility {get;set;}
        
        //Account's checkboxes
        @AuraEnabled public Boolean mediaOptInTakeVideoPhotos {get;set;}
        @AuraEnabled public Boolean mediaOptInShareParticipants {get;set;}
        @Auraenabled public Boolean mediaPermissionPublic2019 {get;set;}
        @Auraenabled public Boolean mediaOptInShareParticipantsChild {get;set;}
        @Auraenabled public Boolean mediaPermissionPublic2019Child {get;set;}
        @Auraenabled public Boolean imageOptInPermissionCorporateChild {get;set;}        
        @Auraenabled public Boolean mediapermissioncorporate2019 {get;set;}
        
        //Contact checkbox
         /*@AuraEnabled public Boolean imageOptInphotosandvideo {get;set;}
        @AuraEnabled public Boolean imageOptInParticipantSharing {get;set;}
        @AuraEnabled public Boolean imageOptInPermissionPublic {get;set;}
        @AuraEnabled public Boolean imageOptInPermissionCorporate {get;set;}
        @AuraEnabled public Boolean childImageOptInParticipantSharing {get;set;}
        @AuraEnabled public Boolean childImageOptInPermissionCorporate {get;set;}
        @AuraEnabled public Boolean childImageOptInPermissionPublic {get;set;}*/
        
        
        // Lists for diet and special needs data
        @AuraEnabled public List<dietWrapper> dietList {get;set;}
        @AuraEnabled public List<SpeNeedWrapper> speNeedList {get;set;}
        
        // List for special needs to delete
        @AuraEnabled public List<SpeNeedDelete> speNeedDelete {get;set;}
        
        //Contact data for table
        @AuraEnabled public List<Contact> contactList {get;set;}         
    }
    
    public class DietWrapper{
        @AuraEnabled public String dietDescription {get;set;}
        @AuraEnabled public String dietComment {get;set;}
        @AuraEnabled public String id {get;set;}
        @AuraEnabled public String recordId {get;set;}
        @AuraEnabled public boolean dietreaction{get;set;}
    }
    
    public class SpeNeedWrapper{
        @AuraEnabled public String specNeedDescription {get;set;}
        @AuraEnabled public String specNeedComment {get;set;}
        @AuraEnabled public String id {get;set;}
        @AuraEnabled public String recordId {get;set;}
        @AuraEnabled public boolean specneedreaction{get;set;}
    }
    
    public class SpeNeedDelete{
        @AuraEnabled public String id {get;set;}
    }
    
    public class ContableWrapper{
        @AuraEnabled public String conSwim {get;set;}
        @AuraEnabled public String conShirtSize {get;set;}
        @AuraEnabled public String contId {get;set;}                
    }
    
    // NEW: Dedicated wrapper class for Family Member updates only
    public class FamilyMemberWrapper{
        @AuraEnabled public String preferredFirstName {get;set;}
        @AuraEnabled public String shirtSize {get;set;}
        @AuraEnabled public Date birthdate {get;set;}
        @AuraEnabled public String base64 {get;set;}
        @AuraEnabled public String filename {get;set;}
        @AuraEnabled public String contentType {get;set;}
    }
}