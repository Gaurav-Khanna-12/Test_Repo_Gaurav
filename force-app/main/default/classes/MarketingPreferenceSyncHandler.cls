public with sharing class MarketingPreferenceSyncHandler implements Queueable, Database.AllowsCallouts {
    public Map<Marketing_Preference__c, List<String>> prefs;

    public MarketingPreferenceSyncHandler(Map<Marketing_Preference__c, List<String>> prefs) {
        this.prefs = prefs;
    }

    public void execute(QueueableContext context) {
        // run a dummy request for SOAP requests
        MarketingCloudRequest.performDummyRequest();
        
        Map<String, String> listIDs = retrieveListIDs();
        
        Integer count = 0;
        List<Marketing_Preference__c> mpList = new List<Marketing_Preference__c>(this.prefs.keySet());
        while (!mpList.isEmpty() && count < 8) {
            Marketing_Preference__c mp = mpList.remove(0);
            
            List<String> updateMPs = this.prefs.get(mp);
            for (String l : updateMPs) {
                String status = (Boolean)mp.get(l) ? 'Active' : 'Unsubscribed';

                if (l == 'unsubscribed_edm__c') {
                    changeSubscriptionStatus(mp, '0', status, true);
                }
                else {
                    String listId = listIDs.get(formatListName(l));
                    changeSubscriptionStatus(mp, listId, status, false);
                }
            }

            this.prefs.remove(mp);
            count += 1;
        }

        if (!this.prefs.isEmpty()) {
            System.enqueueJob(new MarketingPreferenceSyncHandler(this.prefs));
        }
    }

    /**
     *  @description retrieve all List IDs from Marketing Cloud
     */
    public Map<String, String> retrieveListIDs() {
        String soapBody = 
        '<Body>' +
        '<RetrieveRequestMsg xmlns="http://exacttarget.com/wsdl/partnerAPI">' +
        '<RetrieveRequest>' +
        '<ObjectType>List</ObjectType>' +
        '<Properties>ListName</Properties>' +
        '<Properties>ID</Properties>' +
        '<Filter xsi:type="SimpleFilterPart" xmlns:ns1="http://exacttarget.com/wsdl/partnerAPI">' +
        '<Property>ListClassification</Property>' +
        '<SimpleOperator>equals</SimpleOperator>' +
        '<Value>PublicationList</Value>' +
        '</Filter>' +
        '</RetrieveRequest>' +
        '</RetrieveRequestMsg>' +
        '</Body>';
        
        String soapResponse = MarketingCloudRequest.executeSOAPCallout(soapBody, 'Retrieve');
        return parseListXML(soapResponse);
    }

    /**
     *  @description SOAP callout to change subscription status
     */
    public void changeSubscriptionStatus(Marketing_Preference__c mp, String listId, String status, Boolean allSubscribers) {
        String contactEmail = mp.Email__c;
        String contactID = mp.Contact__c;

        // for those unsubscribing to ALL lists
        String allSubStatus = '';
        if (allSubscribers == true) {
            allSubStatus = '                <Status>' + status + '</Status>';
        }

        String soapRequestCreate = ''
        + '    <Body>'
        + '        <CreateRequest xmlns="http://exacttarget.com/wsdl/partnerAPI">'
        + '            <Options>'
        + '                <SaveOptions>'
        + '                    <SaveOption>'
        + '                        <PropertyName>*</PropertyName>'
        + '                        <SaveAction>UpdateAdd</SaveAction>'
        + '                    </SaveOption>'
        + '                </SaveOptions>'
        + '            </Options>'
        + '            <Objects xsi:type="Subscriber">'
        + '                <PartnerKey xsi:nil="true"/>'
        + '                <ObjectID xsi:nil="true"/>'
        + '                <EmailAddress>' + contactEmail + '</EmailAddress>'
        + '                <SubscriberKey>' + contactID + '</SubscriberKey>'
        + allSubStatus
        + '                <Lists>'
        + '                    <PartnerKey xsi:nil="true"/>'
        + '                    <ObjectID xsi:nil="true"/>'
        + '                    <ID>' + listId + '</ID>'
        + '                    <Status>' + status + '</Status>'
        + '                    <Action>Upsert</Action>'
        + '                </Lists>'
        + '            </Objects>'
        + '        </CreateRequest>'
        + '    </Body>';

        MarketingCloudRequest.executeSOAPCallout(soapRequestCreate, 'Create');
    }

    /**
     *  @description format list name to match Marketing Cloud dictionary
     */
    public static String formatListName(String listName) {
        Integer index = listName.indexOf('edm_opt_in__c');
        String unformattedName = (index != -1) ? listName.substring(0, index) : listName;
        List<String> parts = unformattedName.split('_');
    
        String result = '';
        Set<String> lowercaseWords = new Set<String>{'and'};
    
        for (String part : parts) {
            if (String.isNotBlank(part)) {
                String formattedPart = part.substring(0, 1).toUpperCase() + part.substring(1).toLowerCase();
                
                if (lowercaseWords.contains(part.toLowerCase())) {
                    formattedPart = part.toLowerCase();
                }
                result += formattedPart + ' ';
            }
        }
        result = result.trim();
    
        if (result == 'Fundraising and Appeal') {
            result += 's';
        }
        return result;
    }
    

    /**
     *  @description parse the List XML to readable dicts
     */
    public Map<String, String> parseListXML(String xmlRes) {
        Map<String, String> listInfo = new Map<String, String>();

        try {
            Dom.Document doc = new Dom.Document();
            doc.load(xmlRes);

            Dom.XMLNode envelope = doc.getRootElement();
            Dom.XMLNode body = envelope.getChildElement('Body', 'http://schemas.xmlsoap.org/soap/envelope/');
            Dom.XMLNode retrieveResponseMsg = body.getChildElement('RetrieveResponseMsg', 'http://exacttarget.com/wsdl/partnerAPI');
            List<Dom.XMLNode> results = retrieveResponseMsg.getChildElements();

            for (Dom.XMLNode result : results) {
                if ('Results'.equals(result.getName())) {
                    String id = null;
                    String listName = null;
                    
                    for (Dom.XMLNode childNode : result.getChildElements()) {
                        if ('ID'.equals(childNode.getName())) {
                            id = childNode.getText();
                        } 
                        else if ('ListName'.equals(childNode.getName())) {
                            listName = childNode.getText();
                        }
                    }
                    if (id != null && listName != null) {
                        listInfo.put(listName, id);
                    }
                }
            }
        }

        catch (Exception e) {
            System.debug('Error parsing SOAP response: ' + e.getMessage());
        }

        return listInfo;
    }
}