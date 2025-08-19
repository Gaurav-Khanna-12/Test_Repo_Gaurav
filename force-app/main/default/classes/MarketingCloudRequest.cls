public with sharing class MarketingCloudRequest {
    /**
     *  @description Execute an REST API callout to Marketing Cloud
     */
    public static String executeRestCallout(String endpoint, String method, String payload) {
        Http http = new Http();
        HttpRequest request = new HttpRequest();

        request.setEndpoint('callout:MarketingCloudRest' + endpoint);
        request.setMethod(method);
        request.setTimeout(20000);
        request.setHeader('Content-Type', 'application/json;charset=UTF-8');
		if (method != 'GET') {
			request.setBody(payload);
		}

        HttpResponse response = http.send(request);
        return response.getBody();
    }

    /**
     *  @description Execute a SOAP API callout to Marketing Cloud
     */
    public static String executeSOAPCallout(String soapBody, String action) {
        String soapEnvelopeTemplate = '<Envelope xmlns="http://schemas.xmlsoap.org/soap/envelope/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">';
		soapEnvelopeTemplate += '<Header>';
		soapEnvelopeTemplate += '<fueloauth>{!$Credential.OAuthToken}</fueloauth>';
		soapEnvelopeTemplate += '</Header>';
		soapEnvelopeTemplate += soapBody;
		soapEnvelopeTemplate += '</Envelope>';

        System.debug(soapEnvelopeTemplate);
        System.debug('envelope abovee');

		Http http = new Http();
		HttpRequest request = new HttpRequest();

		request.setTimeout(60000);
		request.setEndpoint('callout:MarketingCloudSOAP');
		request.setMethod('POST');
		request.setHeader('SOAPAction', action);
		request.setHeader('Accept', 'text/xml');
		request.setHeader('Content-type', 'text/xml');
		request.setBody(soapEnvelopeTemplate);

        HttpResponse response = http.send(request);
        System.debug(response.getBody());
        return response.getBody();
    }

    /**
     *  @description Named credentials cannot automatically refresh access tokens in SOAP requests, hence, refresh in a dummy REST service
     */
    public static void performDummyRequest() {
        executeRestCallout('/contacts/v1/schema', 'GET', '');
    }
}