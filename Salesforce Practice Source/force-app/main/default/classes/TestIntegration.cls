/**
 * @description Test class to check Named Credential connection
 */
public class TestIntegration {
    
    /**
     * @description Test callout to validate Named Credential
     */
    public static void testConnection() {
        try {
            Http http = new Http();
            HttpRequest req = new HttpRequest();
            req.setEndpoint('callout:TargetOrgCredential/services/data/v59.0/sobjects/Account/describe');
            req.setMethod('GET');
            req.setHeader('Content-Type', 'application/json');
            
            HttpResponse res = http.send(req);
            if (res.getStatusCode() == 200) {
                System.debug(LoggingLevel.INFO, 'SUCCESS! Named Credential is working!');
            } else {
                System.debug(LoggingLevel.WARN, 'ERROR: ' + res.getBody());
            }
            
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Exception: ' + e.getMessage());
        }
    }
}