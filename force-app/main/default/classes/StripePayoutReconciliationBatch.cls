/*********************************************************************************************************************************************
* @Name         StripePayoutReconciliationBatch
* @Author       Daniel Reyes
* @Date         3/3/2025
* @Description  Batch class to processed already processed payouts by (StripePayoutProcessorBatch) to add a reconcilition log. This log would
*               help isolate why a particular payout from Stripe does not match the payments/opportunities in Salesforce.
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       3/3/2025         Initial Creation   
*********************************************************************************************************************************************/

global class StripePayoutReconciliationBatch implements Database.Batchable<Stripe_Payout__c>, Database.AllowsCallouts, Schedulable {
    // Configurable settings - could be moved to Custom Metadata Type or Custom Setting
    private static final Integer DAYS_TO_PROCESS = 4;
    private static final Integer STRIPE_API_LIMIT = 100;
    private static final Map<String, String> STRIPE_ACCOUNT_CREDENTIALS = new Map<String, String>{
        'CQ Stripe' => 'callout:Stripe_API_CQ',
        'Funraisin Stripe' => 'callout:Stripe_API_Funraisin'
    };
    
    // A counter for callouts that persists across method calls
    private Integer calloutCounter = 0;
    // A constant for max callouts allowed
    private static final Integer MAX_CALLOUTS = 95; // Leave a buffer of 5 for safety
    
    global Iterable<Stripe_Payout__c> start(Database.BatchableContext BC) {

        Date cutoffDate = Date.today().addDays(-DAYS_TO_PROCESS);        
        
        return [SELECT Id, Stripe_Payout_ID__c, Arrival_Date__c, Reconciliation_Log__c, Stripe_Account__c
                FROM Stripe_Payout__c
                WHERE Status__c = 'Processed' AND Arrival_Date__c >= :cutoffDate];
        
    }
    
    global void execute(Database.BatchableContext BC, List<Stripe_Payout__c> scope) {
        // Reset callout counter for each execute batch
        calloutCounter = 0;
        
        // Collect payouts that need to be updated
        List<Stripe_Payout__c> payoutsToUpdate = new List<Stripe_Payout__c>();
        
        // Process each payout
        for (Stripe_Payout__c payoutRecord : scope) {
            try {
                processPayoutRecord(payoutRecord);
                payoutRecord.Status__c = 'Reconciled';
                payoutsToUpdate.add(payoutRecord);
            } catch (Exception e) {
                payoutRecord.Reconciliation_Log__c = 'Error during processing: ' + e.getMessage();
                payoutRecord.Status__c = 'Reconciled';
                payoutsToUpdate.add(payoutRecord);
                System.debug(LoggingLevel.ERROR, 'Error processing payout ' + payoutRecord.Stripe_Payout_ID__c + 
                             ': ' + e.getMessage() + '\n' + e.getStackTraceString());
            }
        }
        
        // Bulk update all payouts at once
        if (!payoutsToUpdate.isEmpty()) {
            try {
                update payoutsToUpdate;
            } catch (Exception ex) {
                System.debug(LoggingLevel.ERROR, 'Error updating payout records: ' + ex.getMessage() + 
                             '\n' + ex.getStackTraceString());
            }
        }
    }
    
    private void processPayoutRecord(Stripe_Payout__c payoutRecord) {
        // Validate and get the named credential for the Stripe account
        String namedCredential = getNamedCredentialForStripeAccount(payoutRecord);
        if (namedCredential == null) {
            payoutRecord.Reconciliation_Log__c = 'Unknown Stripe Account: ' + payoutRecord.Stripe_Account__c;
            return;
        }
        
        // Retrieve all transaction data for this payout
        Map<String, Decimal> feeMap = fetchBalanceTransactionsForPayout(payoutRecord.Stripe_Payout_ID__c, namedCredential);
        
        // If we couldn't fetch the transactions, the log will already be set in the fetchBalanceTransactions method
        if (feeMap == null) {
            payoutRecord.Reconciliation_Log__c = 'Failed to fetch balance transactions';
            return;
        }
        
        // Reconcile the fee data with payment records
        reconcileWithPaymentRecords(payoutRecord, feeMap, namedCredential);
    }
    
    private String getNamedCredentialForStripeAccount(Stripe_Payout__c payoutRecord) {
        return STRIPE_ACCOUNT_CREDENTIALS.get(payoutRecord.Stripe_Account__c);
    }
    
    private Map<String, Decimal> fetchBalanceTransactionsForPayout(String stripePayoutId, String namedCredential) {
        Map<String, Decimal> feeMap = new Map<String, Decimal>();
        String baseEndpoint = namedCredential + '/v1/balance_transactions';
        String queryParams = 'payout=' + stripePayoutId + '&limit=' + STRIPE_API_LIMIT;
        String requestUrl = baseEndpoint + '?' + queryParams;
        Boolean hasMore = true;
        String startingAfter = null;
        
        while (hasMore) {
            // FIX: Check if we're approaching callout limit
            if (calloutCounter >= MAX_CALLOUTS) {
                System.debug(LoggingLevel.WARN, 'Approaching callout limit. Stopping transaction retrieval.');
                break;
            }
            
            HttpRequest req = new HttpRequest();
            req.setEndpoint(requestUrl);
            req.setMethod('GET');
            req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
            Http http = new Http();
            
            try {
                HttpResponse res = http.send(req);
                // FIX: Increment counter
                calloutCounter++;
                
                if (res.getStatusCode() != 200) {
                    System.debug(LoggingLevel.ERROR, 'Error fetching balance transactions for payout ' + 
                                 stripePayoutId + ': ' + res.getBody());
                    return null;
                }
                
                Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                
                // Process the transaction data
                processTransactionData(jsonResponse, feeMap);
                
                // Check if there are more results to fetch
                hasMore = jsonResponse.containsKey('has_more') ? (Boolean) jsonResponse.get('has_more') : false;
                if (hasMore) {
                    List<Object> dataList = (List<Object>) jsonResponse.get('data');
                    if (dataList != null && !dataList.isEmpty()) {
                        Map<String, Object> lastTxn = (Map<String, Object>) dataList.get(dataList.size() - 1);
                        startingAfter = (String) lastTxn.get('id');
                        requestUrl = baseEndpoint + '?' + queryParams + '&starting_after=' + startingAfter;
                    } else {
                        hasMore = false;
                    }
                }
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, 'Exception during balance transactions callout for payout ' + 
                             stripePayoutId + ': ' + e.getMessage() + '\n' + e.getStackTraceString());
                return null;
            }
        }
        
        return feeMap;
    }
    
    private void processTransactionData(Map<String, Object> jsonResponse, Map<String, Decimal> feeMap) {
        if (!jsonResponse.containsKey('data')) {
            return;
        }
        
        List<Object> dataList = (List<Object>) jsonResponse.get('data');
        if (dataList == null) {
            return;
        }
        
        for (Object obj : dataList) {
            Map<String, Object> txn = (Map<String, Object>) obj;
            if (txn.containsKey('source') && txn.get('source') != null) {
                String sourceId = (String) txn.get('source');
                Decimal feeCents = txn.containsKey('fee') ? Decimal.valueOf(String.valueOf(txn.get('fee'))) : 0;
                Decimal feeDollars = feeCents / 100;
                
                // Add to fee map
                if (feeMap.containsKey(sourceId)) {
                    feeMap.put(sourceId, feeMap.get(sourceId) + feeDollars);
                } else {
                    feeMap.put(sourceId, feeDollars);
                }
            }
        }
    }
    
    private void reconcileWithPaymentRecords(Stripe_Payout__c payoutRecord, Map<String, Decimal> feeMap, String namedCredential) {
        // Prepare lists to track reconciliation results
        List<String> missingSources = new List<String>();
        List<String> mismatchedSources = new List<String>();
        Decimal totalDiscrepancy = 0;
        
        // Get all source IDs to query in bulk
        Set<String> allSourceIds = feeMap.keySet();
        
        // Collect all payment intent IDs that we need to fetch
        Set<String> sourceIdsToCheckForPaymentIntent = new Set<String>();
        
        // First pass: query all payments directly matching source IDs
        Map<String, List<npe01__OppPayment__c>> paymentsBySourceId = queryPaymentsBySourceIds(allSourceIds);
        
        // Identify sources without matching payments
        for (String sourceId : allSourceIds) {
            if (!paymentsBySourceId.containsKey(sourceId)) {
                sourceIdsToCheckForPaymentIntent.add(sourceId);
            }
        }
        
        // Second pass: for sources without direct matches, check for payment intents
        Map<String, String> paymentIntentBySource = new Map<String, String>();
        if (!sourceIdsToCheckForPaymentIntent.isEmpty()) {
            paymentIntentBySource = getPaymentIntentsForSources(sourceIdsToCheckForPaymentIntent, namedCredential);
            
            // Query for payments matching these payment intents
            if (!paymentIntentBySource.isEmpty()) {
                Map<String, List<npe01__OppPayment__c>> paymentsByPaymentIntent = 
                    queryPaymentsBySourceIds(new Set<String>(paymentIntentBySource.values()));
                
                // Map payment intent records back to their source IDs
                for (String sourceId : paymentIntentBySource.keySet()) {
                    String paymentIntentId = paymentIntentBySource.get(sourceId);
                    if (paymentsByPaymentIntent.containsKey(paymentIntentId)) {
                        paymentsBySourceId.put(sourceId, paymentsByPaymentIntent.get(paymentIntentId));
                    }
                }
            }
        }
        
        // Final reconciliation
        for (String sourceId : feeMap.keySet()) {
            Decimal stripeFee = feeMap.get(sourceId);
            
            if (!paymentsBySourceId.containsKey(sourceId)) {
                missingSources.add(sourceId);
                totalDiscrepancy += stripeFee;
            } else {
                Decimal allocatedFee = 0;
                for (npe01__OppPayment__c payment : paymentsBySourceId.get(sourceId)) {
                    allocatedFee += (payment.Payment_Fee__c != null ? payment.Payment_Fee__c : 0);
                }
                
                if (allocatedFee != stripeFee) {
                    mismatchedSources.add(sourceId + ' (Stripe: ' + stripeFee + ', Allocated: ' + allocatedFee + ')');
                    totalDiscrepancy += (stripeFee - allocatedFee);
                }
            }
        }
        
        // Build the reconciliation log message
        String logMessage = buildReconciliationLogMessage(missingSources, mismatchedSources, totalDiscrepancy);
        payoutRecord.Reconciliation_Log__c = logMessage;
    }
    
    private Map<String, List<npe01__OppPayment__c>> queryPaymentsBySourceIds(Set<String> sourceIds) {
        if (sourceIds.isEmpty()) {
            return new Map<String, List<npe01__OppPayment__c>>();
        }
        
        Map<String, List<npe01__OppPayment__c>> result = new Map<String, List<npe01__OppPayment__c>>();
        
        // Query payments by Gateway Transaction ID
        for (npe01__OppPayment__c payment : [SELECT Id, Payment_Fee__c, npsp_plus__Payment_Fee__c, 
                                             Gateway_Transaction_ID__c, npsp_plus__Gateway_Transaction_ID__c
                                             FROM npe01__OppPayment__c
                                             WHERE Gateway_Transaction_ID__c IN :sourceIds
                                                OR npsp_plus__Gateway_Transaction_ID__c IN :sourceIds]) {
            // Check which field matched and add to the appropriate list
            if (payment.Gateway_Transaction_ID__c != null && sourceIds.contains(payment.Gateway_Transaction_ID__c)) {
                if (!result.containsKey(payment.Gateway_Transaction_ID__c)) {
                    result.put(payment.Gateway_Transaction_ID__c, new List<npe01__OppPayment__c>());
                }
                result.get(payment.Gateway_Transaction_ID__c).add(payment);
            }
            
            if (payment.npsp_plus__Gateway_Transaction_ID__c != null && 
                sourceIds.contains(payment.npsp_plus__Gateway_Transaction_ID__c)) {
                if (!result.containsKey(payment.npsp_plus__Gateway_Transaction_ID__c)) {
                    result.put(payment.npsp_plus__Gateway_Transaction_ID__c, new List<npe01__OppPayment__c>());
                }
                result.get(payment.npsp_plus__Gateway_Transaction_ID__c).add(payment);
            }
        }
        
        return result;
    }
    
    private Map<String, String> getPaymentIntentsForSources(Set<String> sourceIds, String namedCredential) {
        Map<String, String> paymentIntentBySource = new Map<String, String>();
        
        // To avoid hitting callout limits, we need to process in batches
        List<String> sourceIdList = new List<String>(sourceIds);
        
        // FIX: Use the class variable for tracking callouts
        for (String sourceId : sourceIdList) {
            // FIX: Check if we're approaching the limit
            if (calloutCounter >= MAX_CALLOUTS) {
                System.debug(LoggingLevel.WARN, 'Approaching callout limit. Processed ' + calloutCounter + 
                            ' callouts. ' + (sourceIdList.size() - sourceIdList.indexOf(sourceId)) + 
                            ' sources remain unprocessed.');
                break;
            }
            
            try {
                HttpRequest chargeReq = new HttpRequest();
                String chargeUrl = namedCredential + '/v1/charges/' + sourceId + '?expand[]=payment_intent';
                chargeReq.setEndpoint(chargeUrl);
                chargeReq.setMethod('GET');
                chargeReq.setHeader('Content-Type', 'application/x-www-form-urlencoded');
                Http http = new Http();
                
                HttpResponse chargeRes = http.send(chargeReq);
                // FIX: Increment counter
                calloutCounter++;
                
                if (chargeRes.getStatusCode() == 200) {
                    Map<String, Object> chargeData = (Map<String, Object>) JSON.deserializeUntyped(chargeRes.getBody());
                    if (chargeData.containsKey('payment_intent') && chargeData.get('payment_intent') != null) {
                        Map<String, Object> piData = (Map<String, Object>) chargeData.get('payment_intent');
                        if (piData != null && piData.containsKey('id')) {
                            String paymentIntentId = (String) piData.get('id');
                            if (paymentIntentId != null) {
                                paymentIntentBySource.put(sourceId, paymentIntentId);
                            }
                        }
                    }
                }
            } catch (Exception ex) {
                System.debug(LoggingLevel.ERROR, 'Error retrieving charge details for source ' + sourceId + 
                             ': ' + ex.getMessage() + '\n' + ex.getStackTraceString());
            }
        }
        
        return paymentIntentBySource;
    }
    
    private String buildReconciliationLogMessage(List<String> missingSources, List<String> mismatchedSources, Decimal totalDiscrepancy) {
        String logMessage = '';
        
        if (!missingSources.isEmpty()) {
            logMessage += 'Missing payment records for sources: ' + String.join(missingSources, ', ') + '. ';
        }
        
        if (!mismatchedSources.isEmpty()) {
            logMessage += 'Fee mismatches for sources: ' + String.join(mismatchedSources, ', ') + '. ';
        }
        
        logMessage += 'Total discrepancy: $' + totalDiscrepancy.setScale(2);
        
        // Add timestamp for audit purposes
        logMessage += ' (Reconciled: ' + DateTime.now().format() + ')';
        
        return logMessage;
    }
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new StripePayoutReconciliationBatch(), 25);
    }

    global void finish(Database.BatchableContext BC) {
        // Consider adding email notification or chatter post for completion status
        System.debug(LoggingLevel.INFO, 'StripePayoutReconciliationBatch finished processing payouts.');
    }
}