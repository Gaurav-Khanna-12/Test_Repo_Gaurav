/*********************************************************************************************************************************************
* @Name         StripeChargeDetailsQueueable
* @Author       Daniel Reyes
* @Date         12/02/2025
* @Description  Retrieves the payment_intent for a given Stripe charge using the Stripe API, then updates the corresponding Payment record(s) 
* 				in Salesforce.
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       20/02/2025      	 Initial Creation   
*********************************************************************************************************************************************/

global class StripeChargeDetailsQueueable implements Queueable, Database.AllowsCallouts {
    private List<UnmatchedSourceDetail> unmatchedSources;
    private static final Integer MAX_CALLOUTS_PER_JOB = 90;
    
    public StripeChargeDetailsQueueable(List<UnmatchedSourceDetail> unmatchedSources) {
        this.unmatchedSources = unmatchedSources;
    }
    
    public void execute(QueueableContext context) {
        List<UnmatchedSourceDetail> remainingSources = new List<UnmatchedSourceDetail>();
        Integer calloutCounter = 0;
        List<npe01__OppPayment__c> updatesToPerform = new List<npe01__OppPayment__c>();

        for(UnmatchedSourceDetail detail : unmatchedSources) {
            // If we've reached the max callouts for this job, add remaining items for later processing.
            if(calloutCounter >= MAX_CALLOUTS_PER_JOB) {
                remainingSources.add(detail);
                continue;
            }
            

            try {
                HttpRequest chargeReq = new HttpRequest();
                String chargeUrl = detail.namedCredential + '/v1/charges/' + detail.srcId + '?expand[]=payment_intent';
                chargeReq.setEndpoint(chargeUrl);
                chargeReq.setMethod('GET');
                chargeReq.setHeader('Content-Type', 'application/x-www-form-urlencoded');
                Http http = new Http();
                HttpResponse chargeRes = http.send(chargeReq);

                calloutCounter++;

                if (chargeRes.getStatusCode() == 200) {
                    Map<String, Object> chargeData = (Map<String, Object>) JSON.deserializeUntyped(chargeRes.getBody());
                    if (chargeData.containsKey('payment_intent') && chargeData.get('payment_intent') != null) {
                        Map<String, Object> piData = (Map<String, Object>) chargeData.get('payment_intent');
                        String paymentIntentId = (String) piData.get('id');
                        if (paymentIntentId != null) {
                            // Query payment records matching paymentIntentId.
                            List<npe01__OppPayment__c> piPayments = [SELECT Id, Gateway_Transaction_ID__c, npsp_plus__Gateway_Transaction_ID__c, 
                                                                            Payment_Fee__c, npsp_plus__Payment_Fee__c, 
                                                                            Gateway_Payout_Date__c, Gateway_Payout_Id__c,
                                                                            npe01__Payment_Amount__c
                                                                     FROM npe01__OppPayment__c
                                                                     WHERE Gateway_Transaction_ID__c = :paymentIntentId 
                                                                        OR npsp_plus__Gateway_Transaction_ID__c = :paymentIntentId];
                            if (!piPayments.isEmpty()) {
                                npe01__OppPayment__c highestPayment;
                                for(npe01__OppPayment__c p : piPayments) {
                                    if (highestPayment == null || p.npe01__Payment_Amount__c > highestPayment.npe01__Payment_Amount__c) {
                                        highestPayment = p;
                                    }
                                }
                                for(npe01__OppPayment__c p : piPayments) {
                                    if (p.Id == highestPayment.Id) {
                                        p.Payment_Fee__c = detail.feeValue;
                                        p.npsp_plus__Payment_Fee__c = detail.feeValue;
                                    } else {
                                        p.Payment_Fee__c = 0;
                                        p.npsp_plus__Payment_Fee__c = 0;
                                    }
                                    p.Gateway_Payout_Date__c = detail.arrivalDate;
                                    p.Gateway_Payout_Id__c = detail.stripePayoutId;
                                    p.Gateway_Transaction_ID__c = detail.srcId;
                                }
                                updatesToPerform.addAll(piPayments);
                            }
                        }
                    }
                }
            } catch (Exception ex) {
                System.debug('Exception in StripeChargeDetailsQueueable for source ' + detail.srcId + ': ' + ex.getMessage());
            }
        }

        // Update records after processing the current batch.
        if (!updatesToPerform.isEmpty()) {
            update updatesToPerform;
        }

        // If there are remaining sources, chain another job.
        if (!remainingSources.isEmpty()) {
            System.enqueueJob(new StripeChargeDetailsQueueable(remainingSources));
        }
    }
}