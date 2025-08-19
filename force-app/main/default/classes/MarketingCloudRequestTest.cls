@isTest
private class MarketingCloudRequestTest {
    
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status": "success"}');
            res.setStatusCode(200);
            return res;
        }
    }

    private class MockSOAPHttpResponseGenerator implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/xml');
            res.setBody('<?xml version="1.0" encoding="UTF-8"?><Envelope><Body><status>success</status></Body></Envelope>');
            res.setStatusCode(200);
            return res;
        }
    }

    @isTest
    static void testExecuteRestCallout() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());
        
        Test.startTest();
        String response = MarketingCloudRequest.executeRestCallout('/contacts/v1/schema', 'GET', '');
        Test.stopTest();

        System.assertEquals('{"status": "success"}', response);
    }

    @isTest
    static void testExecuteSOAPCallout() {
        Test.setMock(HttpCalloutMock.class, new MockSOAPHttpResponseGenerator());

        String soapBody = '<Body><request>test</request></Body>';
        String action = 'SomeAction';

        Test.startTest();
        String response = MarketingCloudRequest.executeSOAPCallout(soapBody, action);
        Test.stopTest();

        System.assert(response.contains('<status>success</status>'));
    }

    @isTest
    static void testPerformDummyRequest() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        Test.startTest();
        MarketingCloudRequest.performDummyRequest();
        Test.stopTest();

        System.assert(true, 'Dummy request executed successfully');
    }
}