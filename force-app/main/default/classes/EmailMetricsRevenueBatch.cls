/********************************************************************************************************************************
* @Name         EmailMetricsRevenueBatch
* @Author       Daniel Reyes
* @Date         12/5/2025
* @Description  A batch class to sum up related opportunities for email metrics. This is based on UTM_Campaign on opportunities.
********************************************************************************************************************************* 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.1             Daniel Reyes       12/5/2025           Initial version
*  1.2             Daniel Reyes       12/5/2025           Updated so that all RAF records can be processed with a constructor option.
********************************************************************************************************************************/

global class EmailMetricsRevenueBatch implements Database.Batchable<SObject>, Schedulable  {
    
    private Boolean processAll;
    private DateTime cutoff;
    
    // Default constructor
    public EmailMetricsRevenueBatch() {
        this(false);
    }
    
    /**
     * Constructor with control flag
     * @param processAllRecords  if true, process all records; otherwise last '30 days Window'
     */
    public EmailMetricsRevenueBatch(Boolean processAllRecords) {
        this.processAll = processAllRecords;
        if (!processAll) {
            cutoff = System.now().addDays(-30);
        }
    }
    
    // 1) Query only the last 30 days of metrics
    global Database.QueryLocator start(Database.BatchableContext bc) {
        if (processAll) {
            // process every RAF "Raffle" record
            return Database.getQueryLocator(
                'SELECT Id, Name FROM Email_Send_Metrics__c WHERE Name LIKE \'RAF%\''
            );
        }
        else {
            return Database.getQueryLocator([
                SELECT Id, Name
                FROM Email_Send_Metrics__c
                WHERE SendDateTime__c >= :cutoff
            ]);
        }
    }

    // 2) For each batch, pull the matching opportunities and update the metrics
    global void execute(Database.BatchableContext bc, List<Email_Send_Metrics__c> scope) {
        // collect all Email Name values in this batch
        Set<String> names = new Set<String>();
        for (Email_Send_Metrics__c m : scope) {
            if (m.Name != null) names.add(m.Name);
        }

        // aggregate Closed Won opportunity Amounts by UTM_Campaign__c
        Map<String, Decimal> revenueByCampaign = new Map<String, Decimal>();
        Map<String, Integer> transactionsByCampaign = new Map<String, Integer>();
   
        if (!names.isEmpty()) {
            for (AggregateResult ar : [
                SELECT UTM_Campaign__c utm, SUM(Amount) sumAmt, COUNT(Id) txnCount
                FROM Opportunity
                WHERE StageName = 'Closed Won'
                  AND UTM_Campaign__c IN :names
                GROUP BY UTM_Campaign__c
            ]) {
                String utm = (String) ar.get('utm');
                Decimal amt = (Decimal) ar.get('sumAmt');
                Long trans = (Long)    ar.get('txnCount');
                revenueByCampaign.put(utm, amt);
                transactionsByCampaign.put(utm, trans != null ? trans.intValue() : 0);
            }
        }

        // prepare updates
        List<Email_Send_Metrics__c> updates = new List<Email_Send_Metrics__c>();
        for (Email_Send_Metrics__c m : scope) {
            Decimal total = revenueByCampaign.get(m.Name);
            Integer txnCount = transactionsByCampaign.get(m.Name);
            m.Revenue_Total__c = (total != null ? total : 0);
            m.Total_Transactions__c = (txnCount != null ? txnCount: 0);
            updates.add(m);
        }

        if (!updates.isEmpty()) {
            update updates;
        }
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('EmailMetricsRevenueBatch complete');
    }
    
    global void execute(SchedulableContext sc) {
    	Database.executeBatch(new EmailMetricsRevenueBatch(false), 10);
  	}
}