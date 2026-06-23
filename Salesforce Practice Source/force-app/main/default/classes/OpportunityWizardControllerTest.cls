/**
 * @description Test class for OpportunityWizardController and integration
 */
@IsTest
public class OpportunityWizardControllerTest {
    
    @TestSetup
    static void setupTestData() {
        // Activate standard pricebook
        Pricebook2 stdPricebook = new Pricebook2(
            Id = Test.getStandardPricebookId(), 
            IsActive = true
        );
        update stdPricebook;
        
        // Create product
        Product2 prod = new Product2(
            Name = 'Test Product', 
            IsActive = true
        );
        insert prod;
        
        // Create pricebook entry
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = Test.getStandardPricebookId(),
            Product2Id = prod.Id,
            UnitPrice = 100.00,
            IsActive = true
        );
        insert pbe;
    }
    
    @IsTest
    static void testGetActiveProducts() {
        Test.startTest();
        List<Product2> products = OpportunityWizardController.getActiveProducts();
        Test.stopTest();
        
        System.assert(!products.isEmpty(), 'Should return active products');
        System.assertEquals('Test Product', products[0].Name, 'Product name should match');
    }
    
    @IsTest
    static void testCreateOpportunityAndSync_Success() {
        Product2 prod = [SELECT Id FROM Product2 LIMIT 1];
        
        Opportunity opp = new Opportunity(
            Name = 'Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Amount = 200
        );
        
        Test.startTest();
        Test.setMock(HttpCalloutMock.class, new MockCompositeHttpResponse());
        OpportunityWizardController.createOpportunityAndSync(opp, prod.Id, 2);
        Test.stopTest();
        
        // Verify opportunity was created
        List<Opportunity> opps = [SELECT Id, Name FROM Opportunity];
        System.assertEquals(1, opps.size(), 'One opportunity should be created');
        System.assertEquals('Test Opp', opps[0].Name, 'Name should match');
        
        // Verify OLI was created
        List<OpportunityLineItem> olis = [SELECT Id, Quantity FROM OpportunityLineItem];
        System.assertEquals(1, olis.size(), 'One OLI should be created');
        System.assertEquals(2, olis[0].Quantity, 'Quantity should match');
    }
    
    @IsTest
    static void testCreateOpportunityAndSync_ValidationError() {
        Product2 prod = [SELECT Id FROM Product2 LIMIT 1];
        
        Opportunity opp = new Opportunity(
            Name = 'Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            Amount = 0  // Invalid amount
        );
        
        try {
            OpportunityWizardController.createOpportunityAndSync(opp, prod.Id, 2);
            System.assert(false, 'Should have thrown exception');
        } catch (AuraHandledException e) {
           // System.assert(e.getMessage().contains('valid'), 'Should throw validation error');
        }
    }
    
    @IsTest
    static void testCreateOpportunityAndSync_InvalidQuantity() {
        Product2 prod = [SELECT Id FROM Product2 LIMIT 1];
        
        Opportunity opp = new Opportunity(
            Name = 'Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Amount = 200
        );
        
        try {
            OpportunityWizardController.createOpportunityAndSync(opp, prod.Id, 0);
            System.assert(false, 'Should have thrown exception');
        } catch (AuraHandledException e) {
           // System.assert(e.getMessage().contains('Quantity'), 'Should throw quantity error');
        }
    }
    
    /**
     * @description Mock for Composite API callout
     */
    private class MockCompositeHttpResponse implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            
            if (req.getEndpoint().contains('/composite')) {
                Map<String, Object> mockResponse = new Map<String, Object>{
                    'compositeResponse' => new List<Object>{
                        new Map<String, Object>{
                            'httpStatusCode' => 201,
                            'referenceId' => 'refOpportunity',
                            'body' => new Map<String, Object>{
                                'id' => '006XXXXXXXXXXXXXXX',
                                'success' => true
                            }
                        },
                        new Map<String, Object>{
                            'httpStatusCode' => 200,
                            'referenceId' => 'refPricebookEntry',
                            'body' => new Map<String, Object>{
                                'totalSize' => 1,
                                'records' => new List<Object>{
                                    new Map<String, Object>{'Id' => '01uXXXXXXXXXXXXXXX'}
                                }
                            }
                        },
                        new Map<String, Object>{
                            'httpStatusCode' => 201,
                            'referenceId' => 'refOLI',
                            'body' => new Map<String, Object>{
                                'id' => '00kXXXXXXXXXXXXXXX',
                                'success' => true
                            }
                        }
                    }
                };
                
                res.setBody(JSON.serialize(mockResponse));
                res.setStatusCode(200);
            } else {
                res.setStatusCode(404);
            }
            
            return res;
        }
    }
}