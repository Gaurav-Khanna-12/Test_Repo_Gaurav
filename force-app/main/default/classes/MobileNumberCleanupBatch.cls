/*********************************************************************************************************************************************
* @Name         MobileNumberCleanupBatch
* @Author       Daniel Reyes
* @Date         5/12/2024
* @Description  A batch class to cleanup mobilephone fields on the contact to become standarised to: +<CountryCode><Phone Number>
*
* @Implements   Database.Batchable<SObject>, Schedulable
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       5/12/2024         Initial Creation   
*********************************************************************************************************************************************/

global class MobileNumberCleanupBatch implements Database.Batchable<SObject>, Schedulable  {
    //Get all the contacts which have a mobile number.
    global Database.QueryLocator start(Database.BatchableContext BC) {   
        return Database.getQueryLocator('SELECT Id, MobilePhone FROM Contact WHERE MobilePhone != null');
    }
    
    //Process all the mobile numbers in batches.
    global void execute(Database.BatchableContext BC, List<Contact> scope) {
        List<Contact> contactsToUpdate = new List<Contact>();
        
        for (Contact c : scope) {
            //Clean and format mobile number.
            String formattedMobile = MobileNumberFormatter.cleanAndFormatMobile(c.MobilePhone); 
            if (formattedMobile != c.MobilePhone) {
                c.MobilePhone = formattedMobile;
                //Add the contact to be updated.
                contactsToUpdate.add(c);
            }
        }
        
        //Update the contacts changed.
        if (!contactsToUpdate.isEmpty()) {
            update contactsToUpdate;
        }
    }
    
    global void finish(Database.BatchableContext BC) {
        System.debug('Mobile number cleanup completed.');
    }
    
    // Implement the Schedulable interface
    global void execute(SchedulableContext sc) {
        Database.executeBatch(this, 50); 
    }
}