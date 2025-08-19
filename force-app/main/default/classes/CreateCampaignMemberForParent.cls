/********************************************************************************************
* @Name         CreateCampaignMemberForParent
* @Author       Amit Yadav
* @Date         08/24/2023
* @Description  This class create the campaign member on parent campaign when campaign member is created 
				And this class use in "RTF-CAMPMEM01-CampaignMemberForParentCampaign" Flow.  
******************************************************************************************* 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Amit Yadav         08/24/2023         Initial Creation     
*  1.1             Amit Yadav         01/16/2025         Added database.upsert() method to handle the upsert operation
******************************************************************************************* */
public class CreateCampaignMemberForParent {
    // Invocable method to create Campaign Members for parent Campaigns
    @InvocableMethod(label='Create Campaign Members' description='Creates Campaign Members for parent Campaign')
    //public static void campaignMemberForParent(List<Id> campMemberIds) {
    public static void campaignMemberForParent(List<CampaignMember> campMembers) {
        // List to store new Campaign Members
        List<CampaignMember> campMemListToInsert = new List<CampaignMember>();
        Set<Id> contactIds = new Set<Id>();
        Map<Id, List<CampaignMember>> campaignIdAndMemMap = new Map<Id, List<CampaignMember>>();
        //for(CampaignMember campMem: campaignMemList){
        for(CampaignMember campMem: campMembers){
            contactIds.add(campMem.ContactId);
            if (!campaignIdAndMemMap.containsKey(campMem.campaignId)) {
                campaignIdAndMemMap.put(campMem.campaignId, new List<CampaignMember>());
            }
            campaignIdAndMemMap.get(campMem.campaignId).add(campMem);
        }
        List<Campaign> campList = new List<Campaign>();
        // Fetch the parent and ancestor Campaign records
        if(campaignIdAndMemMap != null){
            campList = [SELECT Id, ParentId, Parent.ParentId, Parent.Parent.ParentId, Parent.Parent.Parent.ParentId FROM Campaign WHERE Id = :campaignIdAndMemMap.keySet()];
        }
        Set<Id> parentCampaignIds = new Set<Id>();
        for(Campaign camp : campList){
            if(camp.ParentId != null){
                parentCampaignIds.add(camp.ParentId);
            }
            if(camp.ParentId != null && camp.Parent.ParentId != null){
                parentCampaignIds.add(camp.Parent.ParentId);
            }
            if(camp.ParentId != null && camp.Parent.ParentId != null &&  camp.Parent.Parent.ParentId != null){
                parentCampaignIds.add(camp.Parent.Parent.ParentId);
            }
            if(camp.ParentId != null && camp.Parent.ParentId != null &&  camp.Parent.Parent.ParentId != null && camp.Parent.Parent.Parent.ParentId != null){
                parentCampaignIds.add(camp.Parent.Parent.Parent.ParentId);
            }
        }
        List<campaignMember> campMemAndConList = new List<campaignMember>();
        if(parentCampaignIds.size() > 0 && contactIds.size() > 0){
            campMemAndConList = [Select Id, ContactId, CampaignId From CampaignMember Where ContactId In :contactIds AND CampaignId IN :parentCampaignIds];
        }
        Map<Id, Set<Id>> campConIdMap = new Map<Id, Set<Id>>();
        if(campMemAndConList.size() > 0){
            for(campaignMember campMem : campMemAndConList){
                if(!campConIdMap.containsKey(campMem.CampaignId)){
                    campConIdMap.put(campMem.CampaignId, new Set<Id>());
                }
                campConIdMap.get(campMem.CampaignId).add(campMem.ContactId);
            }
        }
        if(campList.size() > 0 ){
            // Check if the Campaign has a Parent, and if so, create Campaign Members for its ancestors
            for(campaign camp : campList){
                //if (campaignIdAndMemMap.containsKey(camp.Id)) {
                    for(CampaignMember campMemInner : campaignIdAndMemMap.get(camp.Id)){
                        if (camp.ParentId != null && !campConIdMap.containsKey(camp.ParentId)) {
                            CampaignMember campMem = new CampaignMember();
                            campMem.CampaignId = camp.ParentId;
                            campMem.ContactId = campMemInner.ContactId;
                            campMemListToInsert.add(campMem);
                        }else if(camp.ParentId != null && campConIdMap.containsKey(camp.ParentId) && !campConIdMap.get(camp.ParentId).contains(campMemInner.ContactId)){
                            CampaignMember campMem = new CampaignMember();
                            campMem.CampaignId = camp.ParentId;
                            campMem.ContactId = campMemInner.ContactId;
                            campMemListToInsert.add(campMem);
                        }
                        if (camp.Parent.ParentId != null && !campConIdMap.containsKey(camp.Parent.ParentId)) {
                            CampaignMember campMem = new CampaignMember();
                            campMem.CampaignId = camp.Parent.ParentId;
                            campMem.ContactId = campMemInner.ContactId;
                            campMemListToInsert.add(campMem);
                        }else if(camp.Parent.ParentId != null && campConIdMap.containsKey(camp.Parent.ParentId) && !campConIdMap.get(camp.Parent.ParentId).contains(campMemInner.ContactId)){
                            CampaignMember campMem = new CampaignMember();
                            campMem.CampaignId = camp.Parent.ParentId;
                            campMem.ContactId = campMemInner.ContactId;
                            campMemListToInsert.add(campMem);
                        }
                        if (camp.Parent.Parent.ParentId != null && !campConIdMap.containsKey(camp.Parent.Parent.ParentId)) {
                            CampaignMember campMem = new CampaignMember();
                            campMem.CampaignId = camp.Parent.Parent.ParentId;
                            campMem.ContactId = campMemInner.ContactId;
                            campMemListToInsert.add(campMem);
                        }else if(camp.Parent.Parent.ParentId != null && campConIdMap.containsKey(camp.Parent.Parent.ParentId) && !campConIdMap.get(camp.Parent.Parent.ParentId).contains(campMemInner.ContactId)){
                            CampaignMember campMem = new CampaignMember();
                            campMem.CampaignId = camp.Parent.Parent.ParentId;
                            campMem.ContactId = campMemInner.ContactId;
                            campMemListToInsert.add(campMem);
                        }
                        if (camp.Parent.Parent.Parent.ParentId != null && !campConIdMap.containsKey(camp.Parent.Parent.Parent.ParentId)) {
                            CampaignMember campMem = new CampaignMember();
                            campMem.CampaignId = camp.Parent.Parent.Parent.ParentId;
                            campMem.ContactId = campMemInner.ContactId;
                            campMemListToInsert.add(campMem);
                        }else if(camp.Parent.Parent.Parent.ParentId != null && campConIdMap.containsKey(camp.Parent.Parent.Parent.ParentId) && !campConIdMap.get(camp.Parent.Parent.Parent.ParentId).contains(campMemInner.ContactId)){
                            CampaignMember campMem = new CampaignMember();
                            campMem.CampaignId = camp.Parent.Parent.Parent.ParentId;
                            campMem.ContactId = campMemInner.ContactId;
                            campMemListToInsert.add(campMem);
                        }
                    }
              }
        }
        // Insert the new Campaign Members
        if (campMemListToInsert.size() > 0) {
            Database.upsert(campMemListToInsert,false);
        }
    }
}