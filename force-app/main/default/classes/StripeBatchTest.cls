/*********************************************************************************************************************************************
* @Name         StripeBatchTest
* @Author       Daniel Reyes
* @Date         12/02/2025
* @Description  A test class that uses an HttpCalloutMock to simulate Stripe API responses. It verifies that the fetcher, processor, and 
				scheduler classes correctly insert and update payout and payment records.
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes        12/02/2025      Initial Creation                                                      
*********************************************************************************************************************************************/

@isTest
private class StripeBatchTest {

    /**
     * HttpCalloutMock implementation that simulates paging responses for normal processing.
     */
    private class StripeCalloutMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            String endpoint = req.getEndpoint();
            String jsonResponse = '';
            
            // For payouts (fetcher batch)
            if (endpoint.contains('/v1/payouts') && !endpoint.contains('/v1/balance_transactions')) {
                if (endpoint.contains('starting_after')) {
                    // Second page response
                    if (endpoint.contains('Stripe_API_CQ')) {
                        jsonResponse = '{"data": [{"id": "payout_CQ_page2","amount": 500,"type": "bank_account","currency": "usd","arrival_date": 1700002000}],"has_more": false}';
                    } else if (endpoint.contains('Stripe_API_Funraisin')) {
                        jsonResponse = '{"data": [{"id": "payout_FR_page2","amount": 800,"type": "bank_account","currency": "usd","arrival_date": 1700003000}],"has_more": false}';
                    } else {
                        jsonResponse = '{"data": [], "has_more": false}';
                    }
                } else {
                    // First page response
                    if (endpoint.contains('Stripe_API_CQ')) {
                        jsonResponse = '{"data": [{"id": "payout_CQ_page1","amount": 1000,"type": "bank_account","currency": "usd","arrival_date": 1700000000}],"has_more": true}';
                    } else if (endpoint.contains('Stripe_API_Funraisin')) {
                        jsonResponse = '{"data": [{"id": "payout_FR_page1","amount": 2000,"type": "bank_account","currency": "usd","arrival_date": 1700001000}],"has_more": true}';
                    } else {
                        jsonResponse = '{"data": [], "has_more": false}';
                    }
                }
            }
            // For balance transactions (processor batch)
            else if (endpoint.contains('/v1/balance_transactions')) {
                if (endpoint.contains('starting_after')) {
                    jsonResponse = '{"data": [{"id": "txn_page2", "source": "ch_001", "fee": 35}], "has_more": false}';
                } else {
                    jsonResponse = '{"data": [{"id": "txn_page1", "source": "ch_001", "fee": 65}], "has_more": true}';
                }
            }
            // For any other endpoints, return default
            else {
                jsonResponse = '{"data": [], "has_more": false}';
            }
            
            res.setBody(jsonResponse);
            res.setStatusCode(200);
            return res;
        }
    }
    
    /**
     * HttpCalloutMock that simulates an exception.
     */
    private class ExceptionCalloutMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Simulated callout exception');
        }
    }
    
    /**
     * HttpCalloutMock for Payment Intent scenario.
     * When the batch calls the balance transactions endpoint, it returns a transaction with source "ch_not_matched".
     * When the batch calls the charge details endpoint, it returns a charge JSON that includes a payment_intent with id "pi_123".
     */
    private class PaymentIntentCalloutMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            String endpoint = req.getEndpoint();
            String jsonResponse = '';
            
            // If the callout is for balance transactions (and not for charges)
            if (endpoint.contains('/v1/balance_transactions') && !endpoint.contains('/v1/charges/')) {
                // Return a balance transaction with a source that doesn't match any payment record
                jsonResponse = '{"data": [{"id": "txn_pi", "source": "ch_not_matched", "fee": 100}], "has_more": false}';
            }
            // If the callout is for charge details (i.e. endpoint contains '/v1/charges/')
            else if (endpoint.contains('/v1/charges/')) {
                // Simulate a charge response that includes a payment_intent object.
                jsonResponse = '{"id": "ch_not_matched", "payment_intent": {"id": "pi_123"}}';
            }
            else {
                jsonResponse = '{"data": [], "has_more": false}';
            }
            
            res.setBody(jsonResponse);
            res.setStatusCode(200);
            return res;
        }
    }
    
    /**
     * Test the StripePayoutFetcherBatch with paging.
     * Expects 4 payout records (2 per account).
     */
    @isTest 
    static void testFetcherBatch() {
        Test.setMock(HttpCalloutMock.class, new StripeCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutFetcherBatch(), 1);
        Test.stopTest();
        
        List<Stripe_Payout__c> payouts = [SELECT Stripe_Payout_ID__c, Stripe_Account__c, Amount__c, 
                                                  Type__c, Currency__c, Arrival_Date__c, Status__c 
                                           FROM Stripe_Payout__c];
        System.assertEquals(4, payouts.size(), 'There should be 4 payout records due to paging.');
    }
    
    /**
     * Test the normal operation of StripePayoutProcessorBatch with paging.
     * Simulates two pages of balance transactions so that fees (65+35) sum to $1.00.
     */
    @isTest 
    static void testProcessorBatch() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today()
        );
        insert opp;
        
        Date arrivalDate = Date.today();
        Stripe_Payout__c payout = new Stripe_Payout__c(
            Stripe_Payout_ID__c = 'payout_test_001',
            Amount__c = 10,
            Type__c = 'bank_account',
            Currency__c = 'usd',
            Arrival_Date__c = arrivalDate,
            Status__c = 'New',
            Stripe_Account__c = 'CQ Stripe'
        );
        insert payout;
        
        npe01__OppPayment__c payment = new npe01__OppPayment__c(
            Gateway_Transaction_ID__c = 'ch_001',
            npe01__Opportunity__c = opp.Id
        );
        insert payment;
        
        Test.setMock(HttpCalloutMock.class, new StripeCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutProcessorBatch(), 1);
        Test.stopTest();
        
        Stripe_Payout__c processedPayout = [SELECT Status__c FROM Stripe_Payout__c WHERE Id = :payout.Id];
        System.assertEquals('Processed', processedPayout.Status__c, 'Payout should be marked as Processed');
        
        npe01__OppPayment__c updatedPayment = [SELECT Payment_Fee__c, npsp_plus__Payment_Fee__c, 
                                                        Gateway_Payout_Date__c, Gateway_Payout_Id__c 
                                                 FROM npe01__OppPayment__c WHERE Id = :payment.Id];
        System.assertEquals(1.0, updatedPayment.Payment_Fee__c, 'Payment fee should be 1.0');
    }
    
    /**
     * Test the processor batch branch for an invalid Stripe account.
     * Creates a payout record with an invalid account value and asserts it is marked as Error.
     */
    @isTest 
    static void testProcessorBatchInvalidAccount() {
        Stripe_Payout__c invalidPayout = new Stripe_Payout__c(
            Stripe_Payout_ID__c = 'payout_invalid_001',
            Amount__c = 10,
            Type__c = 'bank_account',
            Currency__c = 'usd',
            Arrival_Date__c = Date.today(),
            Status__c = 'New',
            Stripe_Account__c = 'Invalid Account'
        );
        insert invalidPayout;
        
        Test.setMock(HttpCalloutMock.class, new StripeCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutProcessorBatch(), 1);
        Test.stopTest();
        
        Stripe_Payout__c processed = [SELECT Status__c FROM Stripe_Payout__c 
                                      WHERE Stripe_Payout_ID__c = 'payout_invalid_001' LIMIT 1];
        System.assertEquals('Error', processed.Status__c, 'Payout with invalid account should be marked as Error.');
    }
    
    /**
     * Test the exception branch in the StripePayoutFetcherBatch.
     * Uses ExceptionCalloutMock to simulate a callout exception and verifies that no payout records are created.
     */
    @isTest 
    static void testFetcherBatchException() {
        delete [SELECT Id FROM Stripe_Payout__c];
        
        Test.setMock(HttpCalloutMock.class, new ExceptionCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutFetcherBatch(), 1);
        Test.stopTest();
        
        List<Stripe_Payout__c> payouts = [SELECT Id FROM Stripe_Payout__c];
        System.assertEquals(0, payouts.size(), 'No payout records should be inserted when an exception occurs.');
    }
    
    /**
     * Test the exception branch in the StripePayoutProcessorBatch.
     * Uses ExceptionCalloutMock to simulate an exception during the balance transactions callout.
     * Expects the payout record to be marked as Error.
     */
    @isTest 
    static void testProcessorBatchException() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity Exception',
            StageName = 'Prospecting',
            CloseDate = Date.today()
        );
        insert opp;
        
        Stripe_Payout__c payout = new Stripe_Payout__c(
            Stripe_Payout_ID__c = 'payout_exception_001',
            Amount__c = 10,
            Type__c = 'bank_account',
            Currency__c = 'usd',
            Arrival_Date__c = Date.today(),
            Status__c = 'New',
            Stripe_Account__c = 'CQ Stripe'
        );
        insert payout;
        
        npe01__OppPayment__c payment = new npe01__OppPayment__c(
            Gateway_Transaction_ID__c = 'ch_001',
            npe01__Opportunity__c = opp.Id
        );
        insert payment;
        
        Test.setMock(HttpCalloutMock.class, new ExceptionCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutProcessorBatch(), 1);
        Test.stopTest();
        
        Stripe_Payout__c processedPayout = [SELECT Status__c FROM Stripe_Payout__c WHERE Id = :payout.Id];
        System.assertEquals('Error', processedPayout.Status__c, 'Payout should be marked as Error when an exception occurs.');
    }
    
    /**
     * Test the Payment Intent mapping in the StripePayoutProcessorBatch.
     * Simulates a balance transaction with source "ch_not_matched" so that the batch calls the charge endpoint.
     * The charge callout returns a payment_intent id ("pi_123"), and a payment record is created with that id.
     * Verifies that the payment record is updated with fee and payout details.
     */
    @isTest 
    static void testProcessorBatchUsingPaymentIntentMapping() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity PaymentIntent',
            StageName = 'Prospecting',
            CloseDate = Date.today()
        );
        insert opp;
        
        // Create a payout record.
        Date arrivalDate = Date.today();
        Stripe_Payout__c payout = new Stripe_Payout__c(
            Stripe_Payout_ID__c = 'payout_pi_001',
            Amount__c = 10,
            Type__c = 'bank_account',
            Currency__c = 'usd',
            Arrival_Date__c = arrivalDate,
            Status__c = 'New',
            Stripe_Account__c = 'CQ Stripe'
        );
        insert payout;
        
        // Create a payment record that does not have the source ("ch_not_matched") but has the payment intent "pi_123".
        npe01__OppPayment__c payment = new npe01__OppPayment__c(
            npsp_plus__Gateway_Transaction_ID__c = 'pi_123',
            npe01__Opportunity__c = opp.Id
        );
        insert payment;
        
        // Use our PaymentIntentCalloutMock to simulate balance transaction and charge details.
        Test.setMock(HttpCalloutMock.class, new PaymentIntentCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutProcessorBatch(), 1);
        Test.stopTest();
        
        // Verify that the payment record is updated with the fee and payout details.
        npe01__OppPayment__c updatedPayment = [SELECT Payment_Fee__c, npsp_plus__Payment_Fee__c, 
                                                        Gateway_Payout_Date__c, Gateway_Payout_Id__c 
                                                 FROM npe01__OppPayment__c WHERE Id = :payment.Id];
        // Fee from the balance transaction is 100 cents => $1.00.
        System.assertEquals(1.0, updatedPayment.Payment_Fee__c, 'Payment fee should be 1.0 via payment_intent mapping.');
        System.assertEquals(1.0, updatedPayment.npsp_plus__Payment_Fee__c, 'npsp_plus Payment fee should be 1.0 via payment_intent mapping.');
        System.assertEquals(arrivalDate, updatedPayment.Gateway_Payout_Date__c, 'Gateway payout date should match.');
        System.assertEquals('payout_pi_001', updatedPayment.Gateway_Payout_Id__c, 'Gateway payout id should match.');
    }
    
    /**
     * Test the StripePayoutScheduler.
     * Calls the scheduler’s execute method directly so both batches run synchronously.
     * Verifies that the payment record is updated with the aggregated fee.
     */
    @isTest 
    static void testScheduler() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity Scheduler',
            StageName = 'Prospecting',
            CloseDate = Date.today()
        );
        insert opp;
        
        Date arrivalDate = Date.today();
        Stripe_Payout__c payout = new Stripe_Payout__c(
            Stripe_Payout_ID__c = 'payout_test_scheduler',
            Amount__c = 15,
            Type__c = 'bank_account',
            Currency__c = 'usd',
            Arrival_Date__c = arrivalDate,
            Status__c = 'New',
            Stripe_Account__c = 'Funraisin Stripe'
        );
        insert payout;
        
        npe01__OppPayment__c payment = new npe01__OppPayment__c(
            Gateway_Transaction_ID__c = 'ch_001',
            npe01__Opportunity__c = opp.Id
        );
        insert payment;
        
        Test.setMock(HttpCalloutMock.class, new StripeCalloutMock());
        Test.startTest();
            new StripePayoutScheduler().execute(null);
        Test.stopTest();
        
        npe01__OppPayment__c updatedPayment = [SELECT Payment_Fee__c FROM npe01__OppPayment__c WHERE Id = :payment.Id];
        System.assertEquals(1.0, updatedPayment.Payment_Fee__c, 'Payment fee should be 1.0 from scheduler test');
    }
    
    @isTest 
    static void testProcessorBatchMultiplePayments() {
        // Create a dummy Opportunity (required by the payment record)
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity Multiple',
            StageName = 'Prospecting',
            CloseDate = Date.today()
        );
        insert opp;
        
        // Create a payout record.
        Date arrivalDate = Date.today();
        Stripe_Payout__c payout = new Stripe_Payout__c(
            Stripe_Payout_ID__c = 'payout_test_multiple_001',
            Amount__c = 10,
            Type__c = 'bank_account',
            Currency__c = 'aud',
            Arrival_Date__c = arrivalDate,
            Status__c = 'New',
            Stripe_Account__c = 'CQ Stripe'
        );
        insert payout;
        
        // Create two payment records with the same source "ch_001" but different amounts.
        // Payment1 has a lower amount (100) and Payment2 has a higher amount (200)
        npe01__OppPayment__c payment1 = new npe01__OppPayment__c(
            Gateway_Transaction_ID__c = 'ch_001',
            npe01__Payment_Amount__c = 100,
            npe01__Opportunity__c = opp.Id
        );
        npe01__OppPayment__c payment2 = new npe01__OppPayment__c(
            Gateway_Transaction_ID__c = 'ch_001',
            npe01__Payment_Amount__c = 200,
            npe01__Opportunity__c = opp.Id
        );
        insert new List<npe01__OppPayment__c>{payment1, payment2};
        
        // Use the normal callout mock that returns balance transactions for source "ch_001".
        // According to our mock, two pages will return fees of 65 and 35 cents, totaling $1.00.
        Test.setMock(HttpCalloutMock.class, new StripeCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutProcessorBatch(), 1);
        Test.stopTest();
        
        // Query the payment records.
        List<npe01__OppPayment__c> updatedPayments = [SELECT Id, Payment_Fee__c, npsp_plus__Payment_Fee__c, 
                                                             Gateway_Payout_Date__c, Gateway_Payout_Id__c,
                                                             npe01__Payment_Amount__c
                                                      FROM npe01__OppPayment__c
                                                      WHERE Id IN :new List<Id>{payment1.Id, payment2.Id}];
        
        // Verify that the payment with the highest amount receives the fee (1.0)
        // and the lower payment's fee fields are set to zero.
        for(npe01__OppPayment__c pay : updatedPayments) {
           if(pay.npe01__Payment_Amount__c == 200) { // Highest payment
               System.assertEquals(1.0, pay.Payment_Fee__c, 'Highest payment should receive fee 1.0');
               System.assertEquals(1.0, pay.npsp_plus__Payment_Fee__c, 'Highest payment should receive fee 1.0');
           } else {
               System.assertEquals(0, pay.Payment_Fee__c, 'Lower payment should have fee 0');
               System.assertEquals(0, pay.npsp_plus__Payment_Fee__c, 'Lower payment should have fee 0');
           }
           // Verify that the payout details are updated on all records.
           System.assertEquals(arrivalDate, pay.Gateway_Payout_Date__c, 'Payout date should match');
           System.assertEquals('payout_test_multiple_001', pay.Gateway_Payout_Id__c, 'Payout id should match');
        }
    }

}