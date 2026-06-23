/**
 * @description Controller for Opportunity Wizard LWC
 * Handles Product listing, Opportunity creation, OpportunityLineItem creation, and integration sync
 */
public with sharing class OpportunityWizardController {
    
    /**
     * @description Get all active products with their standard price
     * @return List<Product2> active products
     */
    @AuraEnabled
    public static List<Product2> getActiveProducts() {
        if (!Schema.sObjectType.Product2.isAccessible()) {
            throw new AuraHandledException('You do not have access to Products.');
        }
        
        return [
            SELECT Id, Name, 
                (SELECT UnitPrice FROM PricebookEntries WHERE Pricebook2.IsStandard = true LIMIT 1)
            FROM Product2
            WHERE IsActive = true
            ORDER BY Name
        ];
    }
    
    /**
     * @description Create Opportunity, OpportunityLineItem, and trigger sync
     * @param opp Opportunity object
     * @param productId Product Id
     * @param quantity Quantity
     */
    @AuraEnabled
    public static void createOpportunityAndSync(Opportunity opp, Id productId, Decimal quantity) {
        if (!Schema.sObjectType.Opportunity.isCreateable()) {
            throw new AuraHandledException('You do not have permission to create Opportunities.');
        }
        
        if (!Schema.sObjectType.OpportunityLineItem.isCreateable()) {
            throw new AuraHandledException('You do not have permission to create Opportunity Line Items.');
        }
        
        if (String.isBlank(opp.Name) || opp.Amount <= 0 || opp.CloseDate == null) {
            throw new AuraHandledException('Opportunity Name, Amount, and Close Date must be valid.');
        }
        
        if (quantity <= 0) {
            throw new AuraHandledException('Quantity must be greater than zero.');
        }
        
        // Create Opportunity
        insert opp;
        
        // Get PricebookEntry
        PricebookEntry pbe = [
            SELECT Id, UnitPrice
            FROM PricebookEntry
            WHERE Pricebook2.IsStandard = true AND Product2Id = :productId
            LIMIT 1
        ];
        
        // Create OpportunityLineItem
        OpportunityLineItem oli = new OpportunityLineItem(
            OpportunityId = opp.Id,
        PricebookEntryId = pbe.Id,
        Quantity = quantity,
        TotalPrice = quantity * pbe.UnitPrice
            );
        insert oli;
        
        // Trigger sync to target org
        OpportunityIntegrationService.syncRecordsToTargetOrg(opp.Id, oli.Id, productId);
    }
}