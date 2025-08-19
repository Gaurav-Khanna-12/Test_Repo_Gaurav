/********************************************************************************************************************************
* @Name         EmailMetricsRevenueBatchTest
* @Author       Daniel Reyes
* @Date         12/5/2025
* @Description  A test class to test  EmailMetricsRevenueBatch that sums up related opportunities for email metrics.
********************************************************************************************************************************* 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.1             Daniel Reyes       12/5/2025           Initial version
*  1.2             Daniel Reyes       13/5/2025           Added testProcessAllCampaigns()
********************************************************************************************************************************/

@isTest
private class EmailMetricsRevenueBatchTest {
    @isTest static void testRevenueAggregation() {
        // 1) Create supporting account
        Account acct = new Account(Name='Test Acct');
        insert acct;

        // Calculate dates
        DateTime now   = System.now();
        DateTime inRng = now.addDays(-5);
        DateTime outRng= now.addDays(-40);

        // 2) Create Email Send Metrics: two recent, one old
        Email_Send_Metrics__c m1 = new Email_Send_Metrics__c(
            Name    = 'Campaign1',
            SendDateTime__c = inRng
        );
        Email_Send_Metrics__c m2 = new Email_Send_Metrics__c(
            Name    = 'Campaign2',
            SendDateTime__c = inRng
        );
        Email_Send_Metrics__c mOld = new Email_Send_Metrics__c(
            Name    = 'Campaign3',
            SendDateTime__c = outRng
        );
        insert new List<Email_Send_Metrics__c>{ m1, m2, mOld };

        // 3) Create Opportunities: only Closed Won counted, matching UTM_Campaign__c
        List<Opportunity> opps = new List<Opportunity>{
            new Opportunity(Name='O1', AccountId=acct.Id, CloseDate=Date.today(), StageName='Closed Won', Amount=100, UTM_Campaign__c='Campaign1'),
            new Opportunity(Name='O2', AccountId=acct.Id, CloseDate=Date.today(), StageName='Closed Won', Amount=200, UTM_Campaign__c='Campaign1'),
            new Opportunity(Name='O3', AccountId=acct.Id, CloseDate=Date.today(), StageName='Closed Won', Amount=50,  UTM_Campaign__c='Campaign2'),
            // this one is Closed Lost → should be ignored
            new Opportunity(Name='O4', AccountId=acct.Id, CloseDate=Date.today(), StageName='Closed Lost', Amount=999, UTM_Campaign__c='Campaign3')
        };
        insert opps;

        // 4) Execute the batch
        Test.startTest();
        // batch size of 2 for good measure
        Database.executeBatch(new EmailMetricsRevenueBatch(), 2);
        Test.stopTest();

        // 5) Verify results
        m1 = [SELECT Revenue_Total__c, Total_Transactions__c FROM Email_Send_Metrics__c WHERE Id = :m1.Id];
        m2 = [SELECT Revenue_Total__c, Total_Transactions__c FROM Email_Send_Metrics__c WHERE Id = :m2.Id];
        mOld = [SELECT Revenue_Total__c, Total_Transactions__c FROM Email_Send_Metrics__c WHERE Id = :mOld.Id];

        // Campaign1 had two Closed Won opps: 100 + 200 = 300
        System.assertEquals(300, m1.Revenue_Total__c, 'Revenue for Campaign1');
        System.assertEquals(2, m1.Total_Transactions__c,'Campaign1 transaction count');
        
        // Campaign2 had one Closed Won opp of 50
        System.assertEquals(50, m2.Revenue_Total__c, 'Revenue for Campaign2');
        System.assertEquals(1, m2.Total_Transactions__c,'Campaign2 transaction count');
        
        // The out-of-range record should remain null (no update)
        System.assertEquals(null, mOld.Revenue_Total__c, 'Old record untouched');
        System.assertEquals(null, mOld.Total_Transactions__c,'Old transaction count untouched');
    }
    
    @isTest
    static void testProcessAllCampaigns() {
        Account acct = new Account(Name='Acct');
        insert acct;
        
        // Dates
        DateTime now    = System.now();
        DateTime oldDt  = now.addDays(-60);  // well outside 30-day window
        
        // 1) Metrics: one matching RAF, one non-match
        Email_Send_Metrics__c rafOld = new Email_Send_Metrics__c(
          Name = 'RAF_OfflineCampaign',
          SendDateTime__c = oldDt
        );
        Email_Send_Metrics__c otherOld = new Email_Send_Metrics__c(
          Name = 'XYZ_Campaign',
          SendDateTime__c = oldDt
        );
        insert new List<Email_Send_Metrics__c>{ rafOld, otherOld };
        
        // 2) Closed-Won opps only for the RAF campaign
        insert new Opportunity[]{
          new Opportunity(
            Name='O1', AccountId=acct.Id, CloseDate=Date.today(), 
            StageName='Closed Won', Amount=123, UTM_Campaign__c='RAF_OfflineCampaign'
          )
        };
        
        // 3) Run batch over *all* records
        Test.startTest();
          Database.executeBatch(new EmailMetricsRevenueBatch(true), 50);
        Test.stopTest();
        
        // 4) Re-query and assert
        rafOld  = [SELECT Revenue_Total__c, Total_Transactions__c 
                   FROM Email_Send_Metrics__c WHERE Id = :rafOld.Id];
        otherOld = [SELECT Revenue_Total__c, Total_Transactions__c 
                    FROM Email_Send_Metrics__c WHERE Id = :otherOld.Id];
        
        System.assertEquals(123, rafOld.Revenue_Total__c, 'RAF record should be updated');
        System.assertEquals(1, rafOld.Total_Transactions__c, 'RAF txn count should be 1');
        
        System.assertEquals(null, otherOld.Revenue_Total__c,  'Non-RAF should remain blank');
        System.assertEquals(null, otherOld.Total_Transactions__c, 'Non-RAF should remain blank');
    }

}