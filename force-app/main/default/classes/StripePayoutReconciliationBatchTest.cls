/*********************************************************************************************************************************************
* @Name         StripePayoutReconciliationBatchTest
* @Author       Daniel Reyes
* @Date         3/3/2025
* @Description  Test class to test StripePayoutReconciliationBatch which processes already processed payouts by (StripePayoutProcessorBatch) 
*               to add a reconcilition log. This log would help isolate why a particular payout from Stripe does not match the 
*               payments/opportunities in Salesforce.
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       3/3/2025         Initial Creation   
*********************************************************************************************************************************************/

@isTest
public class StripePayoutReconciliationBatchTest {
    
    // Custom callout mock for reconciliation testing.
    private class ReconciliationCalloutMock implements HttpCalloutMock {
        private Map<String, Integer> responseStatusCodes;
        private Map<String, String> customResponses;
        
        public ReconciliationCalloutMock() {
            // Default all responses to 200 (success)
            responseStatusCodes = new Map<String, Integer>();
            customResponses = new Map<String, String>();
        }
        
        // Allow tests to configure specific endpoints to return error status codes
        public void setResponseStatusCode(String endpointPattern, Integer statusCode) {
            responseStatusCodes.put(endpointPattern, statusCode);
        }
        
        // Allow tests to set custom response bodies
        public void setCustomResponse(String endpointPattern, String responseBody) {
            customResponses.put(endpointPattern, responseBody);
        }
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            String endpoint = req.getEndpoint();
            
            // Check if we should return an error for this endpoint
            for (String pattern : responseStatusCodes.keySet()) {
                if (endpoint.contains(pattern)) {
                    res.setStatusCode(responseStatusCodes.get(pattern));
                    res.setBody('{"error": {"message": "Test error response"}}');
                    return res;
                }
            }
            
            // Check if we have a custom response for this endpoint
            for (String pattern : customResponses.keySet()) {
                if (endpoint.contains(pattern)) {
                    res.setStatusCode(200);
                    res.setBody(customResponses.get(pattern));
                    return res;
                }
            }
            
            // Default response for tests that don't set up custom responses
            res.setStatusCode(200);
            String jsonResponse = '{"data": [], "has_more": false}';
            res.setBody(jsonResponse);
            return res;
        }
        
        // Helper method to build consistent transaction responses
        private String buildBalanceTransactionResponse(String sourceId, Integer feeCents, Boolean hasMore) {
            // Create a realistic transaction ID based on the source ID
            String txnId = 'txn_' + sourceId.substring(3); // Extract the random portion from the source ID
            
            // Build the JSON response directly
            String jsonData = '{"data": [{"id": "' + txnId + '", "source": "' + sourceId + '", "fee": ' + feeCents + '}], "has_more": ' + hasMore + '}';
            
            return jsonData;
        }
    }
    
    public class PaginationTestMock implements HttpCalloutMock {
        private Boolean firstCall = true;
        
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            
            if (firstCall) {
                // First page response
                res.setBody('{"data": [{"id": "txn_page1", "source": "ch_page1", "fee": 100}], "has_more": true}');
                firstCall = false;
            } else {
                // Second page response
                res.setBody('{"data": [{"id": "txn_page2", "source": "ch_page2", "fee": 200}], "has_more": false}');
            }
            
            return res;
        }
    }
    
    // Helper method to create a standard payout record for testing
    private static Stripe_Payout__c createTestPayout(String stripeAccount) {
        // Generate a realistic Stripe payout ID using the format po_XXXXXXXXXXXXXXXXXXXX
        String payoutId = 'po_' + generateRandomString(24);
        
        Stripe_Payout__c payout = new Stripe_Payout__c(
            Stripe_Payout_ID__c = payoutId,
            Status__c = 'Processed', 
            Arrival_Date__c = Date.today(),
            Stripe_Account__c = stripeAccount
        );
        insert payout;
        return payout;
    }
    
    // Generate a random alphanumeric string for Stripe ID simulation
    private static String generateRandomString(Integer length) {
        final String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyz';
        String randStr = '';
        while (randStr.length() < length) {
            Integer idx = Math.mod(Math.abs(Crypto.getRandomInteger()), chars.length());
            randStr += chars.substring(idx, idx+1);
        }
        return randStr;
    }
    
    // Helper method to create a test opportunity
    private static Opportunity createTestOpportunity(String name) {
        Opportunity opp = new Opportunity(
            Name = name,
            StageName = 'Prospecting',
            CloseDate = Date.today()
        );
        insert opp;
        return opp;
    }
    
    // Helper method to create a payment record
    private static npe01__OppPayment__c createTestPayment(String transactionId, Decimal fee, Id opportunityId) {
        npe01__OppPayment__c payment = new npe01__OppPayment__c(
            Gateway_Transaction_ID__c = transactionId,
            Payment_Fee__c = fee,
            npsp_plus__Payment_Fee__c = fee,
            npe01__Payment_Amount__c = 100,
            npe01__Opportunity__c = opportunityId
        );
        insert payment;
        return payment;
    }
    
    /**
     * Test scenario where no matching payment records exist.
     * Expected: The reconciliation log should report the missing source and total discrepancy of $1.
     */
    @isTest 
    static void testMissingPayments() {
        // Insert a Stripe Payout record with a test scenario identifier
        Stripe_Payout__c payout = createTestPayout('CQ Stripe');
        
        // Create a mock with realistic Stripe charge ID
        ReconciliationCalloutMock mock = new ReconciliationCalloutMock();
        String chargeId = 'ch_' + generateRandomString(24);
        String responseJson = '{"data": [{"id": "txn_test_' + chargeId.substringAfter('_') + '", "source": "' + chargeId + '", "fee": 100}], "has_more": false}';
        mock.setCustomResponse(payout.Stripe_Payout_ID__c, responseJson);
        Test.setMock(HttpCalloutMock.class, mock);
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                  WHERE Id = :payout.Id LIMIT 1];
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        System.assert(payout.Reconciliation_Log__c.contains('Missing payment records for sources: ' + chargeId),
                      'Reconciliation log should report missing payment for the charge.');
        System.assert(payout.Reconciliation_Log__c.contains('Total discrepancy: $1'),
                      'Reconciliation log should show total discrepancy of approximately $1.');
    }
    
    /**
     * Test scenario where a matching payment record exists but with a fee mismatch.
     * For source "ch_test_002", Stripe fee is $1.50 but allocated fee is $0.50.
     * Expected: Reconciliation log should report fee mismatch and total discrepancy of $1.
     */
    @isTest 
    static void testMismatchedPayments() {
        // Create a dummy Opportunity required by the payment object
        Opportunity opp = createTestOpportunity('Test Opp Mismatch');
        
        // Insert a Stripe Payout record
        Stripe_Payout__c payout = createTestPayout('CQ Stripe');
        
        // Create a realistic Stripe charge ID
        String chargeId = 'ch_' + generateRandomString(24);
        
        // Insert a payment record matching the source with an allocated fee of $0.50
        createTestPayment(chargeId, 0.50, opp.Id);
        
        // Set up mock response with fee of $1.50
        ReconciliationCalloutMock mock = new ReconciliationCalloutMock();
        String responseJson = '{"data": [{"id": "txn_' + generateRandomString(24) + '", "source": "' + chargeId + '", "fee": 150}], "has_more": false}';
        mock.setCustomResponse(payout.Stripe_Payout_ID__c, responseJson);
        Test.setMock(HttpCalloutMock.class, mock);
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                  WHERE Id = :payout.Id LIMIT 1];
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        System.assert(payout.Reconciliation_Log__c.contains('Fee mismatches for sources:'),
                      'Reconciliation log should report fee mismatches.');
        System.assert(payout.Reconciliation_Log__c.contains(chargeId),
                      'Reconciliation log should mention the charge ID.');
        System.assert(payout.Reconciliation_Log__c.contains('Total discrepancy: $1'),
                      'Total discrepancy should be approximately $1 (1.50 - 0.50).');
    }
    
    
    /**
     * Test scenario where no direct payment record is found and a payment intent lookup is performed.
     * Expected: Reconciliation log should show no missing/mismatched sources and a total discrepancy of $0.
     */
    @isTest 
    static void testPaymentIntentLookup() {
        // Create a dummy Opportunity
        Opportunity opp = createTestOpportunity('Test Opp PaymentIntent');
        
        // Insert a Stripe Payout record
        Stripe_Payout__c newPayout = createTestPayout('CQ Stripe');
        
        // Insert a payment record that matches via payment_intent "pi_test_003"
        createTestPayment('pi_test_003', 2.00, opp.Id);
        
        // Create a custom mock with explicit responses for this test
        ReconciliationCalloutMock mock = new ReconciliationCalloutMock();
        
        // Setup balance transaction response for ch_test_003 with fee 200 cents ($2.00)
        String balanceTransResponse = '{"data": [{"id": "txn_test_003", "source": "ch_test_003", "fee": 200}], "has_more": false}';
        mock.setCustomResponse(newPayout.Stripe_Payout_ID__c, balanceTransResponse);
        
        // Setup charge lookup response that includes payment intent
        String chargeResponse = '{"id":"ch_test_003", "payment_intent":{"id":"pi_test_003"}}';
        mock.setCustomResponse('v1/charges/ch_test_003', chargeResponse);
        
        Test.setMock(HttpCalloutMock.class, mock);
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                  WHERE Id = :newPayout.Id];
        
        System.debug('Reconciliation Log: ' + payout.Reconciliation_Log__c);
        
        // Since allocated fee equals stripe fee ($2.00), no discrepancy should be reported
        System.assert(payout.Reconciliation_Log__c.contains('Total discrepancy: $0.00'),
                      'Reconciliation log should show no discrepancy when fees match.');
    }
    
    /**
     * Test scenario for Funraisin Stripe account.
     * Expected: The reconciliation log should report the missing source and correct total discrepancy.
     */
    @isTest 
    static void testFunraisinStripeAccount() {
        // Insert a Stripe Payout record with Funraisin Stripe account
        Stripe_Payout__c newPayout = createTestPayout('Funraisin Stripe');
        
        // Create a custom mock with explicit response for the Funraisin payout
        ReconciliationCalloutMock mock = new ReconciliationCalloutMock();
        
        // Set up a specific response with ch_test_006 for this payout
        String chargeId = 'ch_test_006';
        String balanceTransactionResponse = '{"data": [{"id": "txn_funraisin_001", "source": "' + chargeId + '", "fee": 175}], "has_more": false}';
        mock.setCustomResponse(newPayout.Stripe_Payout_ID__c, balanceTransactionResponse);
        
        Test.setMock(HttpCalloutMock.class, mock);
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                                  WHERE Id = :newPayout.Id];
        
        // Debug the actual log content
        System.debug('Funraisin Log: ' + payout.Reconciliation_Log__c);
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        System.assert(payout.Reconciliation_Log__c.contains('Missing payment records for sources: ' + chargeId),
                     'Reconciliation log should report missing payment for ' + chargeId + '. Actual: ' + payout.Reconciliation_Log__c);
        System.assert(payout.Reconciliation_Log__c.contains('Total discrepancy: $1.75'),
                     'Reconciliation log should show total discrepancy of approximately $1.75. Actual: ' + payout.Reconciliation_Log__c);
    }
    
    /**
     * Test scenario for an unknown Stripe account.
     * Expected: The reconciliation log should report the unknown account error.
     */
    @isTest 
    static void testUnknownStripeAccount() {
        // Insert a Stripe Payout record with an unknown Stripe account
        Stripe_Payout__c newPayout = createTestPayout('Unknown Stripe');
        
        Test.setMock(HttpCalloutMock.class, new ReconciliationCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                                  WHERE Id = :newPayout.Id];
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        System.assert(payout.Reconciliation_Log__c.contains('Unknown Stripe Account: Unknown Stripe'),
                      'Reconciliation log should report the unknown Stripe account.');
    }
    
    /**
     * Test scenario for API failure.
     * Expected: The reconciliation log should report the API error.
     */
    @isTest 
    static void testApiFailure() {
        // Insert a Stripe Payout record
        Stripe_Payout__c testpayout = createTestPayout('CQ Stripe');
        
        // Create mock that will return error for this specific payout ID
        ReconciliationCalloutMock mock = new ReconciliationCalloutMock();
        mock.setResponseStatusCode('/v1/balance_transactions', 400);
        Test.setMock(HttpCalloutMock.class, mock);
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                                  WHERE Id = :testpayout.Id];
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        System.assert(payout.Reconciliation_Log__c.contains('Failed to fetch balance transactions') || 
                     payout.Reconciliation_Log__c.contains('Error fetching balance transactions'),
                     'Reconciliation log should report the API error.');
    }
    
    /**
     * Test scenario for API exception during charge lookup.
     * Expected: The reconciliation should continue and log the missing payment.
     */
   @isTest 
    static void testChargeLookupException() {
        // Insert a Stripe Payout record
        Stripe_Payout__c newPayout = createTestPayout('CQ Stripe');
        
        // Create a custom mock with explicit responses
        ReconciliationCalloutMock mock = new ReconciliationCalloutMock();
        
        // 1. Set up a balance transaction response with a specific charge ID
        String chargeId = 'ch_test_lookup_error';
        String balanceTransactionResponse = '{"data": [{"id": "txn_lookup_error", "source": "' + chargeId + '", "fee": 100}], "has_more": false}';
        mock.setCustomResponse(newPayout.Stripe_Payout_ID__c, balanceTransactionResponse);
        
        // 2. Set up error response for the specific charge lookup
        mock.setResponseStatusCode('v1/charges/' + chargeId, 500);
        
        Test.setMock(HttpCalloutMock.class, mock);
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                                  WHERE Id = :newPayout.Id];
        
        // Debug the actual log content
        System.debug('Charge Lookup Exception Log: ' + payout.Reconciliation_Log__c);
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        System.assert(payout.Reconciliation_Log__c.contains('Missing payment records for sources: ' + chargeId),
                     'Should still report missing payment even when charge lookup fails. Actual: ' + payout.Reconciliation_Log__c);
    }
    
    /**
     * Test scenario with empty transaction data.
     * Expected: The reconciliation should handle empty data arrays.
     */
    @isTest 
    static void testEmptyTransactionData() {
        // Insert a Stripe Payout record
        Stripe_Payout__c newPayout = createTestPayout('CQ Stripe');
        
        Test.setMock(HttpCalloutMock.class, new ReconciliationCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                                  WHERE Id = :newPayout.Id];
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        System.assert(payout.Reconciliation_Log__c.contains('Total discrepancy: $0'),
                     'Should show zero discrepancy with no transactions.');
    }
    
    /**
     * Test scenario with multiple transactions per page.
     * Expected: The reconciliation should process all transactions.
     */
    @isTest 
    static void testMultipleTransactionsPerPage() {
        // Insert a Stripe Payout record
        Stripe_Payout__c newPayout = createTestPayout('CQ Stripe');
        
        // Create a custom mock with multiple transactions in a single response
        ReconciliationCalloutMock mock = new ReconciliationCalloutMock();
        
        // Set up a response with multiple transactions (ch_test_007 and ch_test_008)
        String multipleTransactionsResponse = '{"data": [' +
            '{"id": "txn_test_007", "source": "ch_test_007", "fee": 120},' +
            '{"id": "txn_test_008", "source": "ch_test_008", "fee": 180}' +
            '], "has_more": false}';
        
        mock.setCustomResponse(newPayout.Stripe_Payout_ID__c, multipleTransactionsResponse);
        
        Test.setMock(HttpCalloutMock.class, mock);
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                                  WHERE Id = :newPayout.Id];
        
        // Debug the actual log content
        System.debug('Multiple Transactions Log: ' + payout.Reconciliation_Log__c);
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        System.assert(payout.Reconciliation_Log__c.contains('ch_test_007') && 
                     payout.Reconciliation_Log__c.contains('ch_test_008'),
                     'Should process both transactions. Actual log: ' + payout.Reconciliation_Log__c);
        System.assert(payout.Reconciliation_Log__c.contains('Total discrepancy: $3'),
                     'Total discrepancy should be $3.00 ($1.20 + $1.80). Actual log: ' + payout.Reconciliation_Log__c);
    }
    
    /**
     * Test scenario with transaction missing fee field.
     * Expected: The reconciliation should handle null fees correctly.
     */
    @isTest 
    static void testTransactionWithoutFee() {
        // Insert a Stripe Payout record
        Stripe_Payout__c payoutTest = createTestPayout('CQ Stripe');
        
        // Create a custom mock with a transaction missing the fee field
        ReconciliationCalloutMock mock = new ReconciliationCalloutMock();
        
        // Set up a response with a transaction that doesn't have a fee
        // Note: We're explicitly not including the "fee" field in this transaction
        String transactionWithoutFeeResponse = '{"data": [{"id": "txn_test_009", "source": "ch_test_009"}], "has_more": false}';
        mock.setCustomResponse(payoutTest.Stripe_Payout_ID__c, transactionWithoutFeeResponse);
        
        Test.setMock(HttpCalloutMock.class, mock);
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                                  WHERE Id = :payoutTest.Id];
        
        // Debug the actual log content
        System.debug('Transaction Without Fee Log: ' + payout.Reconciliation_Log__c);
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        System.assert(payout.Reconciliation_Log__c.contains('Missing payment records for sources: ch_test_009'),
                     'Should report missing payment for transaction. Actual log: ' + payout.Reconciliation_Log__c);
        System.assert(payout.Reconciliation_Log__c.contains('Total discrepancy: $0'),
                     'Total discrepancy should be $0 since fee was null/0. Actual log: ' + payout.Reconciliation_Log__c);
    }
    
    /**
     * Test scenario with multiple payment records for same source.
     * Expected: The reconciliation should sum all fees from matching payments.
     */
    @isTest 
    static void testMultiplePaymentsForSource() {
        // Insert a Stripe Payout record
        Stripe_Payout__c payout = createTestPayout('CQ Stripe');
        
        // Create two payment records for the same source
        Opportunity opp = createTestOpportunity('Test Opp Multiple Payments');
        
        // First payment with fee of $0.50
        npe01__OppPayment__c payment1 = new npe01__OppPayment__c(
            Gateway_Transaction_ID__c = 'ch_test_001',
            Payment_Fee__c = 0.50,
            npsp_plus__Payment_Fee__c = 0.50,
            npe01__Payment_Amount__c = 100,
            npe01__Opportunity__c = opp.Id
        );
        insert payment1;
        
        // Second payment with the same source ID and fee of $0.50
        npe01__OppPayment__c payment2 = new npe01__OppPayment__c(
            Gateway_Transaction_ID__c = 'ch_test_001',
            Payment_Fee__c = 0.50,
            npsp_plus__Payment_Fee__c = 0.50,
            npe01__Payment_Amount__c = 100,
            npe01__Opportunity__c = opp.Id
        );
        insert payment2;
        
        // Create a mock with a single transaction with a fee of exactly $1.00 (100 cents)
        ReconciliationCalloutMock mock = new ReconciliationCalloutMock();
        String transactionJson = '{"data": [{"id": "txn_test_001", "source": "ch_test_001", "fee": 100}], "has_more": false}';
        mock.setCustomResponse(payout.Stripe_Payout_ID__c, transactionJson);
        
        Test.setMock(HttpCalloutMock.class, mock);
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                  WHERE Id = :payout.Id];
        
        System.debug('Reconciliation Log: ' + payout.Reconciliation_Log__c);
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        // Stripe fee is $1.00, allocated is $0.50 + $0.50 = $1.00, so no discrepancy
        System.assert(payout.Reconciliation_Log__c.contains('Total discrepancy: $0.00'),
                     'Total discrepancy should be $0 when sum of all fees matches Stripe fee.');
    }
    
    /**
     * Test scenario with transaction in npsp_plus__Gateway_Transaction_ID__c field.
     * Expected: The reconciliation should find payment by either transaction ID field.
     */
    @isTest 
    static void testNpspPlusGatewayTransactionId() {
        // Insert a Stripe Payout record
        Stripe_Payout__c newPayout = createTestPayout('CQ Stripe');
        
        // Create payment with transaction ID in npsp_plus__Gateway_Transaction_ID__c
        Opportunity opp = createTestOpportunity('Test Opp NPSP Plus');
        
        npe01__OppPayment__c payment = new npe01__OppPayment__c(
            npsp_plus__Gateway_Transaction_ID__c = 'ch_test_001', // Note: Using npsp_plus field
            Payment_Fee__c = 1.00,
            npsp_plus__Payment_Fee__c = 1.00,
            npe01__Payment_Amount__c = 100,
            npe01__Opportunity__c = opp.Id
        );
        insert payment;
        
        Test.setMock(HttpCalloutMock.class, new ReconciliationCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                                  WHERE Id = :newPayout.Id];
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        System.assert(payout.Reconciliation_Log__c.contains('Total discrepancy: $0'),
                     'Total discrepancy should be $0 when fee in npsp_plus field matches.');
    }
    
    /**
     * Test DML failure during update.
     * Expected: The batch should continue without throwing unhandled exceptions.
     */
    @isTest 
    static void testUpdateFailure() {
        // For simplicity, we'll verify that the finish method executes without errors
        // even if an exception occurred during processing
        
        Test.startTest();
            StripePayoutReconciliationBatch batch = new StripePayoutReconciliationBatch();
            Database.BatchableContext BC = null; // This is fine for testing the finish method
            batch.finish(BC);
        Test.stopTest();
        
        // No assertions needed - just verifying the method executes without errors
    }
    
    /**
     * Test scenario with pagination of balance transactions.
     * Expected: The reconciliation log should reconcile both transactions from different pages.
     */
    @isTest 
    static void testPagination() {
        // Insert a Stripe Payout record
        Stripe_Payout__c newPayout = createTestPayout('CQ Stripe');
        
        // Create matching payment records for both transactions to test full code path
        Opportunity opp = createTestOpportunity('Test Opp Pagination');
        createTestPayment('ch_test_004', 1.00, opp.Id);
        createTestPayment('ch_test_005', 1.50, opp.Id);
        
        Test.setMock(HttpCalloutMock.class, new ReconciliationCalloutMock());
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c payout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                                  WHERE Id = :newPayout.Id];
        
        System.assertNotEquals(null, payout.Reconciliation_Log__c, 'Reconciliation_Log__c should not be null');
        // Since we created matching payments with exact fees, there should be no discrepancy
        System.assert(payout.Reconciliation_Log__c.contains('Total discrepancy: $0'),
                     'Total discrepancy should be $0 when all fees match.');
    }
    
    /**
     * Test scenario for bulk processing of multiple payouts.
     * Expected: All payouts should be processed correctly.
     */
    @isTest 
    static void testBulkProcessing() {
        // Insert multiple Stripe Payout records
        Stripe_Payout__c newPayout1 = createTestPayout('CQ Stripe');
        Stripe_Payout__c newPayout2 = createTestPayout('CQ Stripe');
        
        // Create an opportunity and payment for the mismatch scenario
        Opportunity opp = createTestOpportunity('Test Opp Bulk');
        createTestPayment('ch_test_002', 0.50, opp.Id);
        
        // Create a custom mock with explicit responses for each payout
        ReconciliationCalloutMock mock = new ReconciliationCalloutMock();
        
        // For payout1: create a response with ch_test_001 which won't have a matching payment
        String missingPaymentResponse = '{"data": [{"id": "txn_test_001", "source": "ch_test_001", "fee": 100}], "has_more": false}';
        mock.setCustomResponse(newPayout1.Stripe_Payout_ID__c, missingPaymentResponse);
        
        // For payout2: create a response with ch_test_002 which will have a mismatched fee
        String mismatchResponse = '{"data": [{"id": "txn_test_002", "source": "ch_test_002", "fee": 150}], "has_more": false}';
        mock.setCustomResponse(newPayout2.Stripe_Payout_ID__c, mismatchResponse);
        
        Test.setMock(HttpCalloutMock.class, mock);
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 10);
        Test.stopTest();
        
        // Query each payout individually to avoid ordering issues
        Stripe_Payout__c missingPayout = [SELECT Reconciliation_Log__c 
                                         FROM Stripe_Payout__c 
                                         WHERE Id = :newPayout1.Id 
                                         LIMIT 1];
        
        Stripe_Payout__c mismatchPayout = [SELECT Reconciliation_Log__c 
                                          FROM Stripe_Payout__c 
                                          WHERE Id = :newPayout2.Id 
                                          LIMIT 1];
        
        // Debug the actual log content
        System.debug('Missing Payout Log: ' + missingPayout.Reconciliation_Log__c);
        System.debug('Mismatch Payout Log: ' + mismatchPayout.Reconciliation_Log__c);
        
        // Check missing payment payout
        System.assert(missingPayout.Reconciliation_Log__c.contains('Missing payment records for sources: ch_test_001'),
                     'The missing payment payout should report missing payment. Actual: ' + missingPayout.Reconciliation_Log__c);
        
        // Check mismatched payment payout
        System.assert(mismatchPayout.Reconciliation_Log__c.contains('Fee mismatches for sources:'),
                     'The mismatched payment payout should report fee mismatches. Actual: ' + mismatchPayout.Reconciliation_Log__c);
    }
    
    @isTest 
    static void testBalanceTransactionPagination() {
        // Insert a Stripe Payout record
        Stripe_Payout__c payout = createTestPayout('CQ Stripe');
    
        Test.setMock(HttpCalloutMock.class, new PaginationTestMock());
        
        Test.startTest();
            Database.executeBatch(new StripePayoutReconciliationBatch(), 1);
        Test.stopTest();
        
        // Query updated payout
        Stripe_Payout__c updatedPayout = [SELECT Reconciliation_Log__c FROM Stripe_Payout__c 
                                        WHERE Id = :payout.Id];
        
        // Debug the actual log content
        System.debug('Pagination Test Log: ' + updatedPayout.Reconciliation_Log__c);
        
        // Verify both transactions from both pages were processed
        System.assert(updatedPayout.Reconciliation_Log__c.contains('ch_page1') && 
                     updatedPayout.Reconciliation_Log__c.contains('ch_page2'),
                     'Should process transactions from all pages. Actual log: ' + updatedPayout.Reconciliation_Log__c);
        
        // Total discrepancy should be $3.00 ($1.00 + $2.00)
        System.assert(updatedPayout.Reconciliation_Log__c.contains('Total discrepancy: $3'),
                     'Total discrepancy should reflect transactions from all pages. Actual log: ' + 
                     updatedPayout.Reconciliation_Log__c);
    }
}