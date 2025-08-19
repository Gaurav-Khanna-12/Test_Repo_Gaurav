global class VolunteerEligibilityBatch implements Database.Batchable<SObject>, Database.Stateful {

    String query;
    String contactId;

    public Database.QueryLocator start(Database.BatchableContext BC) {
        query = 'SELECT Id, Volunteer_Status__c, Volunteer_Type__c, Volunteer__c, Start_Date__c FROM Volunteer_Type__c WHERE Volunteer_Status__c != \'Inactive\'';
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Volunteer_Type__c> scope) {
        System.debug('Executing batch for ' + scope.size() + ' Volunteer_Type__c records.');

        // Step 1: Get all Volunteer Types from the current scope
        
        Map<String, Set<String>> volunteerTypeMap = new Map<String, Set<String>>(); 
        // Map of ContactId and related Volunteer Type records
        
        Set<String> allVolunteerTypes = new Set<String>(); 
        // All unique Volunteer Types in the batch to get their eligibility criterias

        for (Volunteer_Type__c vt : scope) {
            if (vt.Volunteer_Type__c != null) {
                if(!volunteerTypeMap.containsKey(vt.Volunteer__c)){
                    volunteerTypeMap.put(vt.Volunteer__c, new Set<String>());
                }
                volunteerTypeMap.get(vt.Volunteer__c).add(vt.Volunteer_Type__c);
                allVolunteerTypes.add(vt.Volunteer_Type__c);
            }
        }

        Map<String, Set<String>> eligibilityMap = new Map<String, Set<String>>(); // Map of volunteer types with their neccssary criterias
        if(allVolunteerTypes.size() > 0){
            for(Volunteer_Eligibility__c eligibility : [SELECT Id, Volunteer_Role__c, Volunteer_Eligibility_Criteria__c FROM Volunteer_Eligibility__c WHERE Volunteer_Role__c IN :allVolunteerTypes]){
                Set<String> eligibilityCriterias = new Set<String>();
                if(String.isNotBlank(eligibility.Volunteer_Eligibility_Criteria__c)){
                    eligibilityCriterias.addAll(eligibility.Volunteer_Eligibility_Criteria__c.split(';'));
                }
                eligibilityMap.put(eligibility.Volunteer_Role__c, eligibilityCriterias);
            }
        }
        system.debug('eligibilityMap == '+eligibilityMap);


        // Step 4: Fetch associated Volunteer Compliance records by matching the NAME of criteria (not ID)
        Map<Id, List<Volunteer_Compliance__c>> volunteerRelatedCompliances = new Map<Id, List<Volunteer_Compliance__c>>(); //Map if Volunteers with their related compliance records
        for(Volunteer_Compliance__c comp : [ SELECT Id, Volunteer_Name__c, Status__c, Volunteer_Criteria__r.Name  FROM Volunteer_Compliance__c WHERE Volunteer_Name__c IN:volunteerTypeMap.keySet()]){
            if(!volunteerRelatedCompliances.containsKey(comp.Volunteer_Name__c)){
                volunteerRelatedCompliances.put(comp.Volunteer_Name__c, new List<Volunteer_Compliance__c>());
            }
            volunteerRelatedCompliances.get(comp.Volunteer_Name__c).add(comp);
        }

        List<Volunteer_Type__c> finalList = new List<Volunteer_Type__c>();
        for (Volunteer_Type__c vt : scope) {
            String volunteerContactId = vt.Volunteer__c;

            Set<String> EligibilityCriteriaForThisType = eligibilityMap.containsKey(vt.Volunteer_Type__c) ? eligibilityMap.get(vt.Volunteer_Type__c) : new Set<String>();
            
            //Changing it to handle the duplicate compliance record for a single crietria, i need to check for at least one completed.
            Map<String, List<Volunteer_Compliance__c>> complianceMap = new Map<String, List<Volunteer_Compliance__c>>();
            
            
            for(Volunteer_Compliance__c compliance : volunteerRelatedCompliances.containsKey(vt.Volunteer__c) ? volunteerRelatedCompliances.get(vt.Volunteer__c) : new List<Volunteer_Compliance__c>()){
                if(!complianceMap.containsKey(compliance.Volunteer_Criteria__r.Name)){
                    complianceMap.put(compliance.Volunteer_Criteria__r.Name, new List<Volunteer_Compliance__c>());
                }
                complianceMap.get(compliance.Volunteer_Criteria__r.Name).add(compliance);
            }


            System.debug('volunteerContactId == '+volunteerContactId);
            System.debug('Number of RequiredEligibility == '+EligibilityCriteriaForThisType.size());
            System.debug('RequiredEligibility == '+EligibilityCriteriaForThisType);
            System.debug('Number of Required Compliances == '+complianceMap.size());
            System.debug('Required Compliances == '+complianceMap);

            Integer inActiveComplainaces = 0;
            Integer completedComplainces = 0;
            Integer allOtherStatus = 0;
            Boolean missingCompliances = false;

            for(String requiredEligibility : EligibilityCriteriaForThisType){
                
                if(complianceMap.containsKey(requiredEligibility)){
                    List<Volunteer_Compliance__c> availableComplainaces = complianceMap.get(requiredEligibility);
                    System.debug(volunteerContactId+' == '+availableComplainaces.size());
                    if(availableComplainaces.size() == 0){
                        // If no compliance record is found against a required eligibility 
                        missingCompliances = true;
                    }else if(availableComplainaces.size() == 1){
                        // When there is a compliance one to one mapping I.E. For every eligibility, we have a related complainace
                        if(volunteerContactId == '0031y00000Y1uKCAAZ'){
                            System.debug('availableComplainaces[0].Status__c == '+availableComplainaces[0].Status__c);
                            system.debug(availableComplainaces[0]);
                        }
                        
                        if(availableComplainaces[0].Status__c == 'Active'){
                            completedComplainces = completedComplainces + 1;
                        }else if(availableComplainaces[0].Status__c == 'Inactive'){
                            inActiveComplainaces = inActiveComplainaces + 1;
                        }else{
                            allOtherStatus = allOtherStatus + 1;
                        }
                    }else{
                        // This is a special case where we find multiple compliance records for the same compliance
                        // We want to check if at least one is completed then we count that compliance as completed
                        Boolean foundCompletedCompliance = false;
                        for(Volunteer_Compliance__c individualComplaince : availableComplainaces){
                            if(individualComplaince.Status__c == 'Active'){
                                completedComplainces = completedComplainces + 1;
                                foundCompletedCompliance = true;
                            }
                        }

                        //If none of the compliance is completed, we check for any inactive and if one is inactive then we consider that as pending and break out of the loop.
                        if(!foundCompletedCompliance){
                            for(Volunteer_Compliance__c individualComplaince : availableComplainaces){
                                if(individualComplaince.Status__c == 'Inactive'){
                                    inActiveComplainaces = inActiveComplainaces + 1;
                                    break;
                                }
                            }
                        }
                    }
                }else{
                    // If no compliance record is found against a required eligibility 
                    missingCompliances = true;
                }
            }

            System.debug('inActiveComplainaces == '+inActiveComplainaces+' for '+volunteerContactId);
            System.debug('completedComplainces == '+completedComplainces+' for '+volunteerContactId);
            System.debug('allOtherStatus == '+allOtherStatus+' for '+volunteerContactId);
            System.debug('missingCompliances == '+missingCompliances+' for '+volunteerContactId);

            String oldStatus = vt.Volunteer_Status__c;
            if(missingCompliances || inActiveComplainaces > 0){
                vt.Volunteer_Status__c = 'Pending';
            }else if(allOtherStatus > 0 ){
                vt.Volunteer_Status__c = 'Assigned';
            }else if(completedComplainces > 0){
                vt.Volunteer_Status__c = 'Active';
                // Set Start_Date__c to the current date if it's not already set
                if (vt.Start_Date__c == null) {
                    vt.Start_Date__c = Date.today();
                }
            }

            if(oldStatus != vt.Volunteer_Status__c){
                finalList.add(vt);
            }
        }

        if(finalList.size() > 0){
            update finalList;
        }
    }

    public void finish(Database.BatchableContext BC) {
        // Optional clean-up actions after completing the batch process
        System.debug('VolunteerEligibilityBatch completed.');
    }
}