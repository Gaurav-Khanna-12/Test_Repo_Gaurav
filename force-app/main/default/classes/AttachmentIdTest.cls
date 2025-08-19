/*********************************************************************************************************************************************
* @Name         AttachmentIdTest
* @Author       Daniel Reyes
* @Date         10/12/2024
* @Description  This test class validates the functionality of the AttachmentId trigger, ensuring correct handling of Attachment__c records when 
				attachments are inserted, updated, or deleted
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       10/12/2024         Initial Creation   
*********************************************************************************************************************************************/

@isTest
public class AttachmentIdTest {
    @isTest
    static void testAttachmentTrigger() {
        // Create a custom object record to associate the Attachment with
        Attachment__c testAttachmentRecord = new Attachment__c();
        insert testAttachmentRecord;

        // Test Insert
        Attachment testAttachment = new Attachment(
            ParentId = testAttachmentRecord.Id,
            Name = 'Test Attachment',
            Body = Blob.valueOf('Test Content'),
            ContentType = 'text/plain'
        );
        insert testAttachment;

        // Verify insert trigger logic
        Attachment__c updatedAttachmentRecord = [SELECT AttachmentId__c, Content_Type__c FROM Attachment__c WHERE Id = :testAttachmentRecord.Id];
        System.assertEquals(testAttachment.Id, updatedAttachmentRecord.AttachmentId__c, 'AttachmentId__c should be set on insert');
        System.assertEquals('Attachment', updatedAttachmentRecord.Content_Type__c, 'Content_Type__c should be set to "Attachment" on insert');

        // Test Update
        testAttachment.Name = 'Updated Attachment Name';
        update testAttachment;

        // Verify update trigger logic (same fields should remain unchanged)
        updatedAttachmentRecord = [SELECT AttachmentId__c, Content_Type__c FROM Attachment__c WHERE Id = :testAttachmentRecord.Id];
        System.assertEquals(testAttachment.Id, updatedAttachmentRecord.AttachmentId__c, 'AttachmentId__c should remain unchanged on update');
        System.assertEquals('Attachment', updatedAttachmentRecord.Content_Type__c, 'Content_Type__c should remain "Attachment" on update');

        // Test Delete
        delete testAttachment;

        // Verify delete trigger logic
        updatedAttachmentRecord = [SELECT AttachmentId__c, Content_Type__c FROM Attachment__c WHERE Id = :testAttachmentRecord.Id];
        System.assertEquals(null, updatedAttachmentRecord.AttachmentId__c, 'AttachmentId__c should be cleared on delete');
        System.assertEquals(null, updatedAttachmentRecord.Content_Type__c, 'Content_Type__c should be cleared on delete');
    }
}