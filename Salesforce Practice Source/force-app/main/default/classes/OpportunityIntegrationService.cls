/**
 * @description Service class to handle integration with Target Org using REST API
 * Uses single composite API call for better performance
 */
public with sharing class OpportunityIntegrationService {
    
    private static final String NAMED_CREDENTIAL = 'callout:TargetOrgCredential';
    
    /**
     * @description Async method to sync Opportunity and OpportunityLineItem to Target Org
     * Uses Composite API to make single callout instead of 3 separate calls
     * @param opportunityId Opportunity Id
     * @param opportunityLineItemId OLI Id
     * @param sourceProductId Product2 Id from source org
     */
    @future(callout=true)
    public static void syncRecordsToTargetOrg(Id opportunityId, Id opportunityLineItemId, Id sourceProductId) {
        try {
            if (!Schema.sObjectType.Opportunity.isAccessible() ||
            !Schema.sObjectType.OpportunityLineItem.isAccessible()) {
                return;
            }
            
            // Query source records
            Opportunity opp = [
                SELECT Id, Name, Amount, CloseDate, StageName
                FROM Opportunity
                WHERE Id = :opportunityId
                LIMIT 1
            ];
            
            OpportunityLineItem oli = [
                SELECT Id, Quantity, UnitPrice, TotalPrice
                FROM OpportunityLineItem
                WHERE Id = :opportunityLineItemId
                LIMIT 1
            ];
            
            // Get Product Name for matching
            Product2 prod = [
                SELECT Id, Name 
                FROM Product2 
                WHERE Id = :sourceProductId 
                LIMIT 1
            ];
            
            // Use Composite API - single callout for all 3 operations
            createRecordsViaCompositeAPI(opp, oli, prod);
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Integration Error: ' + e.getMessage());
        }
    }
    
    /**
     * @description Create Opportunity, fetch PricebookEntry, and create OLI using Composite API
     * All 3 operations in a single HTTP callout
     * @param opp Opportunity record
     * @param oli OpportunityLineItem record
     * @param prod Product2 record
     */
    private static void createRecordsViaCompositeAPI(Opportunity opp, OpportunityLineItem oli, Product2 prod) {
        // Build composite request with 3 subrequests
        Map<String, Object> compositeRequest = new Map<String, Object>{
            'allOrNone' => true,
            'compositeRequest' => new List<Object>{
                // Subrequest 1: Create Opportunity in Target
                new Map<String, Object>{
                    'method' => 'POST',
                    'url' => '/services/data/v59.0/sobjects/Opportunity',
                    'referenceId' => 'refOpportunity',
                    'body' => new Map<String, Object>{
                        'Name' => opp.Name,
                        'Amount' => opp.Amount,
                        'CloseDate' => String.valueOf(opp.CloseDate),
                        'StageName' => opp.StageName
                    }
                },
                // Subrequest 2: Query PricebookEntry by Product Name
                new Map<String, Object>{
                    'method' => 'GET',
                    'url' => '/services/data/v59.0/query?q=SELECT+Id+FROM+PricebookEntry+WHERE+Product2.Name=\'' +
                        EncodingUtil.urlEncode(prod.Name, 'UTF-8') +
                        '\'+AND+Pricebook2.IsStandard=true+LIMIT+1',
                    'referenceId' => 'refPricebookEntry'
                },
                // Subrequest 3: Create OpportunityLineItem in Target
                new Map<String, Object>{
                    'method' => 'POST',
                    'url' => '/services/data/v59.0/sobjects/OpportunityLineItem',
                    'referenceId' => 'refOLI',
                    'body' => new Map<String, Object>{
                        'OpportunityId' => '@{refOpportunity.id}',
                        'PricebookEntryId' => '@{refPricebookEntry.records[0].Id}',
                        'Quantity' => oli.Quantity,
                        'UnitPrice' => oli.UnitPrice
                    }
                }
            }
        };
        
        String jsonBody = JSON.serialize(compositeRequest);
        
        HttpRequest req = new HttpRequest();
        req.setEndpoint(NAMED_CREDENTIAL + '/services/data/v59.0/composite');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(jsonBody);
        req.setTimeout(120000);
        
        Http http = new Http();
        HttpResponse res = http.send(req);
        
        if (res.getStatusCode() == 200) {
            Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            List<Object> compositeResponse = (List<Object>) responseMap.get('compositeResponse');
            
            Boolean allSucceeded = true;
            for (Object subResponse : compositeResponse) {
                Map<String, Object> subResponseMap = (Map<String, Object>) subResponse;
                Integer statusCode = (Integer) subResponseMap.get('httpStatusCode');
                if (statusCode < 200 || statusCode >= 300) {
                    allSucceeded = false;
                    System.debug(LoggingLevel.ERROR, 'Subrequest failed: ' + subResponseMap.get('body'));
                }
            }
            
            if (allSucceeded) {
                System.debug(LoggingLevel.INFO, 'All records synced successfully to Target Org');
            }
        } else {
            System.debug(LoggingLevel.ERROR, 'Composite API Error: ' + res.getBody());
        }
    }
}