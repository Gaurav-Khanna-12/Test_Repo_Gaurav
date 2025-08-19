/*********************************************************************************************************************************************
* @Name         StripePayoutFetcherBatch
* @Author       Daniel Reyes
* @Date         12/02/2025
* @Description  Retrieves new, paid payouts from Stripe for two accounts using Named Credentials. It processes API responses (with pagination) 
				and upserts payout details (ID, amount, type, currency, arrival date, status, and account) into the custom object 
				Stripe_Payout__c.
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes        12/02/2025      Initial Creation                                                      
*********************************************************************************************************************************************/

global class StripePayoutFetcherBatch implements Database.Batchable<String>, Database.AllowsCallouts {
    
    // Number of days in the past to retrieve payouts.
    global Integer daysToRetrieve;

    // Constructor with default value of 1 day.
    global StripePayoutFetcherBatch(Integer daysToRetrieveParam) {
        daysToRetrieve = daysToRetrieveParam;
    }
    
    // Overload constructor so you can also call without parameters (defaults to 1 day)
    global StripePayoutFetcherBatch() {
        this(1);
    }
    
    global Iterable<String> start(Database.BatchableContext BC) {
        // We only need one “batch execution” because we do all callouts inside execute.
        return new List<String>{ 'start' };
    }
    
    global void execute(Database.BatchableContext BC, List<String> scope) {
        // Define the two Stripe accounts you support.
        List<String> stripeAccounts = new List<String>{ 'CQ Stripe', 'Funraisin Stripe' };
        List<Stripe_Payout__c> payoutsToUpsert = new List<Stripe_Payout__c>();
        
        // Calculate Unix timestamp for the requested period.
        Long nowSeconds = DateTime.now().getTime() / 1000;
        Long daysInSeconds = daysToRetrieve * 24 * 60 * 60;
        Long startTimestamp = nowSeconds - daysInSeconds;
        
        // Loop through each Stripe account.
        for (String account : stripeAccounts) {
            // Determine the correct Named Credential.d
            String namedCredential;
            if (account == 'CQ Stripe') {
                namedCredential = 'callout:Stripe_API_CQ';
            } else if (account == 'Funraisin Stripe') {
                namedCredential = 'callout:Stripe_API_Funraisin';
            } else {
                System.debug('Unknown Stripe Account: ' + account);
                continue;
            }
            
            // Build the base endpoint URL.
            String baseEndpoint = namedCredential + '/v1/payouts';
            String queryParams = 'status=paid&created[gte]=' + startTimestamp + '&limit=100';
            String requestUrl = baseEndpoint + '?' + queryParams;
            Boolean hasMore = true;
            String startingAfter = null;
            
            // Loop through paged results.
            while (hasMore) {
                try {
                    HttpRequest req = new HttpRequest();
                    req.setEndpoint(requestUrl);
                    req.setMethod('GET');
                    req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
                    // The Named Credential handles authentication.
                    
                    Http http = new Http();
                    HttpResponse res = http.send(req);
                    
                    if (res.getStatusCode() != 200) {
                        System.debug('Error fetching payouts from Stripe for account ' + account + ': ' + res.getBody());
                        break;
                    }
                    
                    // Parse the JSON response.
                    Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                    List<Object> dataList = (List<Object>) jsonResponse.get('data');
                    
                    // Process each payout.
                    for (Object obj : dataList) {
                        Map<String, Object> payoutData = (Map<String, Object>) obj;
                        String stripePayoutId = (String) payoutData.get('id');
                        Decimal amount = 0;
                        if (payoutData.containsKey('amount')) {
                            // Convert from cents to dollars.
                            amount = Decimal.valueOf(String.valueOf(payoutData.get('amount'))) / 100;
                        }
                        String typeVal = payoutData.containsKey('type') ? (String) payoutData.get('type') : null;
                        String currencyVal = payoutData.containsKey('currency') ? (String) payoutData.get('currency') : null;
                        Date arrivalDate;
                        if (payoutData.containsKey('arrival_date')) {
                            Long arrivalTimestamp = Long.valueOf(String.valueOf(payoutData.get('arrival_date')));
                            arrivalDate = DateTime.newInstance(arrivalTimestamp * 1000).date();
                        }
                        
                        // Create a new payout record.
                        Stripe_Payout__c payoutRecord = new Stripe_Payout__c();
                        payoutRecord.Stripe_Payout_ID__c = stripePayoutId;
                        payoutRecord.Amount__c = amount;
                        payoutRecord.Type__c = typeVal;
                        payoutRecord.Currency__c = currencyVal;
                        payoutRecord.Arrival_Date__c = arrivalDate;
                        payoutRecord.Status__c = 'New';
                        payoutRecord.Stripe_Account__c = account;
                        
                        payoutsToUpsert.add(payoutRecord);
                    }
                    
                    // Check for additional pages.
                    hasMore = (Boolean) jsonResponse.get('has_more');
                    if (hasMore && dataList.size() > 0) {
                        Map<String, Object> lastPayout = (Map<String, Object>) dataList.get(dataList.size() - 1);
                        startingAfter = (String) lastPayout.get('id');
                        requestUrl = baseEndpoint + '?' + queryParams + '&starting_after=' + startingAfter;
                    } else {
                        hasMore = false;
                    }
                } catch (Exception e) {
                    System.debug('Exception during Stripe payout fetch for account ' + account + ': ' + e.getMessage());
                    break;
                }
            } // end while paging for this account
        } // end for each account
        
        // Filter candidate records: query existing records by Stripe_Payout_ID__c.
        Set<String> candidateIds = new Set<String>();
        for (Stripe_Payout__c rec : payoutsToUpsert) {
            candidateIds.add(rec.Stripe_Payout_ID__c);
        }
        // Query existing payout records
        Map<String, Stripe_Payout__c> existingPayouts = new Map<String, Stripe_Payout__c>();
        for (Stripe_Payout__c existing : [SELECT Stripe_Payout_ID__c FROM Stripe_Payout__c WHERE Stripe_Payout_ID__c IN :candidateIds]) {
            existingPayouts.put(existing.Stripe_Payout_ID__c, existing);
        }
        
        // Only insert candidate records that do not already exist.
        List<Stripe_Payout__c> payoutsToInsert = new List<Stripe_Payout__c>();
        for (Stripe_Payout__c rec : payoutsToUpsert) {
            if (!existingPayouts.containsKey(rec.Stripe_Payout_ID__c)) {
                payoutsToInsert.add(rec);
            }
        }
        
        if (!payoutsToInsert.isEmpty()) {
            try {
                insert payoutsToInsert;
            } catch (Exception e) {
                System.debug('Error inserting payout records: ' + e.getMessage());
            }
        }
        // Bulk upsert all payout records.
        /*
        if (!payoutsToUpsert.isEmpty()) {
            try {
                upsert payoutsToUpsert Stripe_Payout__c.Stripe_Payout_ID__c;
            } catch (Exception e) {
                System.debug('Error upserting payout records: ' + e.getMessage());
            }
        }
		*/
    }
    
    global void finish(Database.BatchableContext BC) {
        System.debug('StripePayoutFetcherBatch finished processing payouts.');
    }
}