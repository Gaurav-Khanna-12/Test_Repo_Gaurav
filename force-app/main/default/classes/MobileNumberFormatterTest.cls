/*********************************************************************************************************************************************
* @Name         MobileNumberFormatter
* @Author       Daniel Reyes
* @Date         5/12/2024
* @Description  A test class to test the MobileNumberFormatter utility class to clean up mobile numbers to a standardised format of +<Country Code><Number>"
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       5/12/2024         Initial Creation   
*  1.1             Daniel Reyes       6/12/2024         Added another allowance for some numbers having country code twice. 
*********************************************************************************************************************************************/

@IsTest
public class MobileNumberFormatterTest {
    @IsTest
    static void testCleanAndFormatMobile() {
        // Test data
        Map<String, String> testCases = new Map<String, String>{
            '61423296650' => '+61423296650',
            '614 2329 6650' => '+61423296650',
            '61(4) 2329 6650' => '+61423296650',
            '61(04) 2329 6650' => '+61423296650',
            '+61(04) 2329 6650' => '+61423296650',
            '610423296650' => '+61423296650',
            '423296650' => '+61423296650',
            '0423296650' => '+61423296650',
            '(04)23296650' => '+61423296650',
            '+61423296650' => '+61423296650',
            '+64(4)23 296650' => '+64423296650',
            '+123456 7890' => '+1234567890', // Number from another country
            '001423296650' => '+001423296650',
            'o61423296650' => '+61423296650',
            'iMessage & FaceTime number'=> '',
            'johndoe@test.com'=> '',
            '11111'=> '',
            '1234567890123456'=> '',
            '+61(614) 511-54934'=>'+61451154934',
            '+6161451154934'=>'+61451154934'
        };

        // Iterate through each test case
        for (String input : testCases.keySet()) {
            String expected = testCases.get(input);
            String result = MobileNumberFormatter.cleanAndFormatMobile(input);
            System.assertEquals(expected, result, 'Test failed for input: ' + input);
        }
    }
}