/*********************************************************************************************************************************************
* @Name         StripePayoutProcessorBatch
* @Author       Daniel Reyes
* @Date         12/02/2025
* @Description  Processes unprocessed Stripe_Payout__c records by calling Stripe’s balance transactions endpoint (using the correct Named 
				Credential). It aggregates fee data and updates matching npe01__OppPayment__c records with fee amounts and payout details.
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes        12/02/2025      Initial Creation   
*  1.1			   Daniel Reyes  	   17/02/2025      Payments with the same Gateway transaction id (stripe charge id/payment intent id) are
*													   now grouped. The payment with the highest amount is assigned the stripe fee, others are
*													   to $0. This is due to one transaction id being used in multiple payments, as a transaction
*													   there should only be one fee across the multiple payments. Each payment may represent a
* 													   a product line (eg donation + raffle).
*													   The payment source id (charge id typically) is now saved to "Gateway_Transaction_ID__c"
*  1.2			   Daniel Reyes		   20/02/2025	   Moved payment intent lookups to a queueable class for cases when a charge ID isn’t found, 
* 													   in order to reduce callouts and avoid exceeding the 100 callout limit on large payouts.
*********************************************************************************************************************************************/

global class StripePayoutProcessorBatch implements Database.Batchable<Stripe_Payout__c>, Database.AllowsCallouts {
    
    global Iterable<Stripe_Payout__c> start(Database.BatchableContext BC) {
        return [SELECT Id, Stripe_Payout_ID__c, Arrival_Date__c, Status__c, Stripe_Account__c
                FROM Stripe_Payout__c
                WHERE Status__c = 'New'];
    }
    
    global void execute(Database.BatchableContext BC, List<Stripe_Payout__c> scope) {
        List<npe01__OppPayment__c> paymentsToUpdate = new List<npe01__OppPayment__c>();
        List<Stripe_Payout__c> payoutsToUpdate = new List<Stripe_Payout__c>();
        
        // List to collect unmatched source details.
        List<UnmatchedSourceDetail> unmatchedSources = new List<UnmatchedSourceDetail>();
        
        for (Stripe_Payout__c payoutRecord : scope) {
            String stripePayoutId = payoutRecord.Stripe_Payout_ID__c;
            String namedCredential;
            if (payoutRecord.Stripe_Account__c == 'CQ Stripe') {
                namedCredential = 'callout:Stripe_API_CQ';
            } else if (payoutRecord.Stripe_Account__c == 'Funraisin Stripe') {
                namedCredential = 'callout:Stripe_API_Funraisin';
            } else {
                System.debug('Unknown Stripe Account for payout record: ' + payoutRecord.Id);
                payoutRecord.Status__c = 'Error';
                payoutsToUpdate.add(payoutRecord);
                continue;
            }
            
            // Build the endpoint for retrieving balance transactions.
            String baseEndpoint = namedCredential + '/v1/balance_transactions';
            String queryParams = 'payout=' + stripePayoutId + '&limit=100';
            String requestUrl = baseEndpoint + '?' + queryParams;
            Boolean hasMore = true;
            String startingAfter = null;
            
            // Map to accumulate fee amounts for each source.
            // Key = source (charge id), Value = aggregated fee in dollars
            Map<String, Decimal> feeMap = new Map<String, Decimal>();
            
            try {
                while (hasMore) {
                    HttpRequest req = new HttpRequest();
                    req.setEndpoint(requestUrl);
                    req.setMethod('GET');
                    req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
                    Http http = new Http();
                    HttpResponse res = http.send(req);
                    if (res.getStatusCode() != 200) {
                        System.debug('Error fetching balance transactions for payout ' + stripePayoutId + ': ' + res.getBody());
                        payoutRecord.Status__c = 'Error';
                        break;
                    }
                    Map<String, Object> jsonResponse = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
                    List<Object> dataList = (List<Object>) jsonResponse.get('data');
                    
                    for (Object obj : dataList) {
                        Map<String, Object> txn = (Map<String, Object>) obj;
                        if (txn.containsKey('source') && txn.get('source') != null) {
                            String sourceId = (String) txn.get('source');
                            Decimal feeCents = txn.containsKey('fee') ? Decimal.valueOf(String.valueOf(txn.get('fee'))) : 0;
                            Decimal feeDollars = feeCents / 100;
                            if (feeMap.containsKey(sourceId)) {
                                feeMap.put(sourceId, feeMap.get(sourceId) + feeDollars);
                            } else {
                                feeMap.put(sourceId, feeDollars);
                            }
                        }
                    }
                    
                    hasMore = (Boolean) jsonResponse.get('has_more');
                    if (hasMore && dataList.size() > 0) {
                        Map<String, Object> lastTxn = (Map<String, Object>) dataList.get(dataList.size() - 1);
                        startingAfter = (String) lastTxn.get('id');
                        requestUrl = baseEndpoint + '?' + queryParams + '&starting_after=' + startingAfter;
                    } else {
                        hasMore = false;
                    }
                }
            } catch (Exception e) {
                System.debug('Exception during balance transactions callout for payout ' + stripePayoutId + ': ' + e.getMessage());
                payoutRecord.Status__c = 'Error';
            }
            
            // Build a set of source IDs from feeMap.
            Set<String> sourceIds = feeMap.keySet();
            // Query payments where either of the two possible fields matches a source.
            List<npe01__OppPayment__c> payments = [SELECT Id, Gateway_Transaction_ID__c, npsp_plus__Gateway_Transaction_ID__c, 
                                                          Payment_Fee__c, npsp_plus__Payment_Fee__c, 
                                                          Gateway_Payout_Date__c, Gateway_Payout_Id__c,
                                                          npe01__Payment_Amount__c
                                                   FROM npe01__OppPayment__c
                                                   WHERE Gateway_Transaction_ID__c IN :sourceIds 
                                                      OR npsp_plus__Gateway_Transaction_ID__c IN :sourceIds];
            
            // Group payments by matching source ID.
            Map<String, List<npe01__OppPayment__c>> paymentGroupMap = new Map<String, List<npe01__OppPayment__c>>();
            for (npe01__OppPayment__c pay : payments) {
                if (pay.Gateway_Transaction_ID__c != null && sourceIds.contains(pay.Gateway_Transaction_ID__c)) {
                    if (!paymentGroupMap.containsKey(pay.Gateway_Transaction_ID__c)) {
                        paymentGroupMap.put(pay.Gateway_Transaction_ID__c, new List<npe01__OppPayment__c>());
                    }
                    paymentGroupMap.get(pay.Gateway_Transaction_ID__c).add(pay);
                }
                if (pay.npsp_plus__Gateway_Transaction_ID__c != null && sourceIds.contains(pay.npsp_plus__Gateway_Transaction_ID__c)) {
                    if (!paymentGroupMap.containsKey(pay.npsp_plus__Gateway_Transaction_ID__c)) {
                        paymentGroupMap.put(pay.npsp_plus__Gateway_Transaction_ID__c, new List<npe01__OppPayment__c>());
                    }
                    paymentGroupMap.get(pay.npsp_plus__Gateway_Transaction_ID__c).add(pay);
                }
            }
            
            // For each unmatched source, enqueue a Queueable job.
            for (String srcId : sourceIds) {
                if (!paymentGroupMap.containsKey(srcId)) {
                    unmatchedSources.add(new UnmatchedSourceDetail(srcId, feeMap.get(srcId), payoutRecord.Arrival_Date__c, stripePayoutId, namedCredential));
                }
            }
            
            // For each source, update matching payment records:
            // Find the payment with the highest npe01__Payment_Amount__c.
            // Assign the aggregated fee only to that record; set fees to zero on the others.
            for (String srcId : sourceIds) {
                if (paymentGroupMap.containsKey(srcId)) {
                    List<npe01__OppPayment__c> groupPayments = paymentGroupMap.get(srcId);
                    npe01__OppPayment__c highestPayment;
                    for (npe01__OppPayment__c p : groupPayments) {
                        if (highestPayment == null || p.npe01__Payment_Amount__c > highestPayment.npe01__Payment_Amount__c) {
                            highestPayment = p;
                        }
                    }
                    for (npe01__OppPayment__c p : groupPayments) {
                        if (p.Id == highestPayment.Id) {
                            p.Payment_Fee__c = feeMap.get(srcId);
                            p.npsp_plus__Payment_Fee__c = feeMap.get(srcId);
                        } else {
                            p.Payment_Fee__c = 0;
                            p.npsp_plus__Payment_Fee__c = 0;
                        }
                        p.Gateway_Payout_Date__c = payoutRecord.Arrival_Date__c;
                        p.Gateway_Payout_Id__c = stripePayoutId;
                        paymentsToUpdate.add(p);
                    }
                }
            }
            
            if (payoutRecord.Status__c != 'Error') {
                payoutRecord.Status__c = 'Processed';
            }
            payoutsToUpdate.add(payoutRecord);
        }
        
        if (!paymentsToUpdate.isEmpty()) {
            try {
                update paymentsToUpdate;
            } catch (Exception e) {
                System.debug('Error updating payment records: ' + e.getMessage());
            }
        }
        if (!payoutsToUpdate.isEmpty()) {
            try {
                update payoutsToUpdate;
            } catch (Exception e) {
                System.debug('Error updating payout records: ' + e.getMessage());
            }
        }
        
        // Enqueue one queueable job for all unmatched sources, if any.
        if (!unmatchedSources.isEmpty()) {
            System.enqueueJob(new StripeChargeDetailsQueueable(unmatchedSources));
        }
    }
    
    global void finish(Database.BatchableContext BC) {
        System.debug('StripePayoutProcessorBatch finished processing payouts.');
    }
}