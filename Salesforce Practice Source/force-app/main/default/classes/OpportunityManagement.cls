@RestResource(urlMapping='/Opportunitymgmt/')
global class OpportunityManagement{
    
    /*
    @HttpGet
    global static list<Opportunity> getTopOpportunities(){
        
        Map<String,String> paramsMap = RestContext.request.params;
        String stageName = paramsMap.get('stage');
       
        list<Opportunity> oppList = [select id,Account.Name,StageName,Amount from opportunity where stageName=:stageName order by amount desc limit 5];
        return oppList;
        
    }*/
    
    @HttpGet
    global static OpportunityWrapper getOpportunityAccountContact(){
         Set<Id> accId = new Set<Id>();
         list<Opportunity> oppList = [select id,Account.Name,AccountId,StageName,Amount from opportunity order by amount desc limit 5];
         for(Opportunity o : oppList){
            accId.add(o.AccountId);
        }
        list<Account> accList = [select id,Name from Account where id IN : accId];
        list<Contact> conList = [select id,lastName,AccountId from Contact where accountId in : accId];
        OpportunityWrapper ow = new OpportunityWrapper();
        ow.oppList = oppList;
        ow.accList = accList;
        ow.conList = conList;
        return ow;
    }
        
        global class OpportunityWrapper{
            global list<Opportunity> oppList;
            global list<Account> accList;
            global list<Contact> conList;
        }    
}