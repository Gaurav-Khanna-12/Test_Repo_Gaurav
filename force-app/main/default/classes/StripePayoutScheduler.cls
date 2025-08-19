/*********************************************************************************************************************************************
* @Name         StripePayoutScheduler
* @Author       Daniel Reyes
* @Date         12/02/2025
* @Description  A schedulable class that orchestrates the payout workflow by executing the fetcher batch followed by the processor batch, 
				ensuring Stripe payout data is retrieved and processed automatically on a schedule.
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes        12/02/2025      Initial Creation                                                      
*********************************************************************************************************************************************/

global class StripePayoutScheduler implements Schedulable {
    global void execute(SchedulableContext sc) {
        // Execute the fetcher batch.
        Database.executeBatch(new StripePayoutFetcherBatch(), 1);
        
        // Then execute the processor batch.
        Database.executeBatch(new StripePayoutProcessorBatch(), 1);
    }
}