/*

@RestResource(urlmapping='/Accountmgmt/')
global class Accountmgmt {
    @httpGet
    global static list<Account> getTopAccounts(){
        // Creating params so that we can filter it out using api eg in postman : {{_endpoint}}/services/apexrest/:urlMapping?Industry=Energy
        Map<String,String> paramsMap = RestContext.request.params;
        String accountIndustry = paramsMap.get('Industry');
               
        list<Account> accList = [select id,name,annualrevenue,industry from Account where annualrevenue!=null and industry =:accountIndustry order by annualrevenue desc limit 10];  
	
		return accList;
	}
}

*/


@RestResource(urlmapping='/Accountmgmt/')
global class Accountmgmt {
    @httpGet
    global static AccountWrapper getTopAccounts(){
        // Creating params so that we can filter it out using api eg in postman : {{_endpoint}}/services/apexrest/:urlMapping?Industry=Energy
        Map<String,String> paramsMap = RestContext.request.params;
        String accountIndustry = paramsMap.get('Industry');
        
        set<Id> accId = new set<Id>();
        
        list<Account> accList = [select id,name,annualrevenue,industry from Account where annualrevenue!=null and industry =:accountIndustry order by annualrevenue desc limit 10];  
        
        for(Account a : accList){
         accId.add(a.Id);   
        }
        
        list<Contact> conList = [select lastname,title,email,accountid from contact where accountid in :accId];
        list<Case> caseList = [select Origin,Subject,Status,AccountId from case where AccountId in : accId];
        
        AccountWrapper acw = new AccountWrapper();
        
        acw.accountList = accList;
        acw.caseList = caseList;
        acw.contactList = conList;
        
        return acw;
    }
    
	/*
    @HttpPost
    global static string createAccount(string accname,string accindustry,string accrating){
        
        Account a = new Account();
        a.name = accname;
        a.Industry = accindustry;
        a.Rating = accrating;
        
        try{
            insert a;
            return 'account created successfully';
        }
        catch(dmlexception e)
        {
            return e.getMessage();
        }
    }
    */
    
     @HttpPost
    global static string createAccountAndContact(AccountInformation information){
        
        Account accountRecord = information.accountRecord;
        Contact contactRecord = information.contactRecord;
        
        try{
            insert accountRecord;
            contactRecord.AccountId = accountRecord.Id;
            insert contactRecord;
            return 'Account and contact created';
        }
        catch(DMLException e){
            return e.getMessage();
        }
        
    }
    
    @HttpDelete
    global static string deleteAccount(){
        Map<String,String> paramsMap = RestContext.request.params;
        String accId = paramsMap.get('accId');
        list<Account> accList = [Select id from account where id =:accId];
        if(!accList.isEmpty()){
            delete accList;
            return 'Account deleted succesfully';
        }
        else{
            return 'No such account found';
        }
    }
    
    // Creating wrapper class to send related records and its used for complex logic or when u want to send multiple records at once in one call
	global class AccountWrapper{
    	global list<Account> accountList;
    	global list<Case> caseList;
    	global list<Contact> contactList;
	}
    
    // Creating other Wrapper class to create multiple records using getters and setters
    global class AccountInformation{
        global Account accountRecord {get;set;}
        global Contact contactRecord {get;set;}
    }
}