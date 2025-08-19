/*********************************************************************************************************************************************
* @Name         MobileNumberCleanupBatchTest
* @Author       Daniel Reyes
* @Date         5/12/2024
* @Description  A test for the batch class to clean all mobile numbers on the contact
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       5/12/2024         Initial Creation   
*********************************************************************************************************************************************/

@IsTest
public class MobileNumberCleanupBatchTest {
    
    @IsTest(SeeAllData=false)
    static void testBatchMobileNumberCleanup() {
        // Get the Account record type ID for "Family"
        Id familyRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Family').getRecordTypeId();

        // Create test Account with "Family" record type
        Account testAccount = new Account(Name = 'Test Family Account', RecordTypeId = familyRecordTypeId);
        insert testAccount;

        // Create test Contacts
        List<Contact> testContacts = new List<Contact>{
            new Contact(FirstName = 'John', LastName = 'Doe', MobilePhone = '61423296650', Email = 'john.doe@test.com', AccountId = testAccount.Id),
            new Contact(FirstName = 'Jane', LastName = 'Smith', MobilePhone = '614 2329 6650', Email = 'jane.smith@test.com', AccountId = testAccount.Id),
            new Contact(FirstName = 'Alan', LastName = 'Turing', MobilePhone = '61(4) 2329 6650', Email = 'alan.turing@test.com', AccountId = testAccount.Id),
            new Contact(FirstName = 'Grace', LastName = 'Hopper', MobilePhone = '610423296650', Email = 'grace.hopper@test.com', AccountId = testAccount.Id),
            new Contact(FirstName = 'Ada', LastName = 'Lovelace', MobilePhone = '423296650', Email = 'ada.lovelace@test.com', AccountId = testAccount.Id),
            new Contact(FirstName = 'Nikola', LastName = 'Tesla', MobilePhone = '0423296650', Email = 'nikola.tesla@test.com', AccountId = testAccount.Id),
            new Contact(FirstName = 'Albert', LastName = 'Einstein', MobilePhone = '+61423296650', Email = 'albert.einstein@test.com', AccountId = testAccount.Id),
            new Contact(FirstName = 'Marie', LastName = 'Curie', MobilePhone = '+64423296650', Email = 'marie.curie@test.com', AccountId = testAccount.Id),
            new Contact(FirstName = 'Charles', LastName = 'Darwin', MobilePhone = '1234567890', Email = 'charles.darwin@test.com', AccountId = testAccount.Id),
            new Contact(FirstName = 'Null', LastName = 'Example', MobilePhone = null, Email = 'null.example@test.com', AccountId = testAccount.Id) // Null test case
        };
        insert testContacts;

        // Run the batch class
        MobileNumberCleanupBatch batch = new MobileNumberCleanupBatch();
        Database.executeBatch(batch);

        // Expected results using email as the key
        Map<String, String> expectedResults = new Map<String, String>{
            'john.doe@test.com' => '+61423296650',
            'jane.smith@test.com' => '+61423296650',
            'alan.turing@test.com' => '+61423296650',
            'grace.hopper@test.com' => '+61423296650',
            'ada.lovelace@test.com' => '+61423296650',
            'nikola.tesla@test.com' => '+61423296650',
            'albert.einstein@test.com' => '+61423296650',
            'marie.curie@test.com' => '+64423296650',
            'charles.darwin@test.com' => '+1234567890',
            'null.example@test.com' => null
        };

         // Retrieve only the test contacts
        List<Contact> updatedContacts = [
            SELECT Id, Email, MobilePhone, FirstName, LastName
            FROM Contact 
            WHERE AccountId = :testAccount.Id
        ];
        
        for (Contact c : updatedContacts) {
            if (expectedResults.containsKey(c.Email)) {
                String expected = expectedResults.get(c.Email);
                System.assertEquals(expected, c.MobilePhone,
                    'Test failed for Contact with Email: ' + c.Email);
            } else {
                //System.debug('Unexpected email in test: ' + c.Email);
                System.assert(false, 'Unexpected email in test: ' + c.Email + ';' +c.FirstName + ';' + c.LastName + ';' + c.Id);
            }
        }
    }
}