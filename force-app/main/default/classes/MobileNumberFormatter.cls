/*********************************************************************************************************************************************
* @Name         MobileNumberFormatter
* @Author       Daniel Reyes
* @Date         5/12/2024
* @Description  A utility class to clean up mobile numbers to a standardised format of +<Country Code><Number>"
*
********************************************************************************************************************************************** 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       5/12/2024         Initial Creation   
*  1.1             Daniel Reyes       6/12/2024         Added another allowance for some numbers having country code twice. 
*********************************************************************************************************************************************/

public class MobileNumberFormatter {
    // Function to clean and format the mobile number
    public static String cleanAndFormatMobile(String mobile) {
        if (String.isEmpty(mobile)) {
            return null;
        }
        
        if (mobile.startsWith('+61')) {
            if (mobile.contains('(61')) {
                mobile = mobile.replace('(61', '').replace(')', '');
            }
            if (mobile.startsWith('+6161')) {
                mobile = mobile.replaceFirst('\\+6161', '+61');
            }
        }

        // Remove all non-numeric characters except the '+' sign
        String cleanedNumber = mobile.replaceAll('[^0-9+]', '');

        // Validate length
        if (cleanedNumber.length() > 15 || cleanedNumber.length() < 9) {
            return ''; // Exclude numbers outside valid range
        }

        // Check for Australian numbers
        if (cleanedNumber.startsWith('04')) {
            // Replace '04' with '+614'
            cleanedNumber = '+61' + cleanedNumber.substring(1);
        } else if (cleanedNumber.startsWith('4') && cleanedNumber.length() == 9) {
            // Prefix '4XXXXXXXX' with '+61'
            cleanedNumber = '+61' + cleanedNumber;
        } else if (cleanedNumber.startsWith('+610')) {
            // Replace '+610' with '+61'
            cleanedNumber = '+61' + cleanedNumber.substring(4);
        } else if (cleanedNumber.startsWith('610')) {
            // Replace '610' with '+61'
            cleanedNumber = '+61' + cleanedNumber.substring(3);
        } else if (cleanedNumber.startsWith('61') && !cleanedNumber.startsWith('+')) {
            // Add '+' in front of '61XXXXXXXXX'
            cleanedNumber = '+' + cleanedNumber;
        } else if (cleanedNumber.startsWith('02') || cleanedNumber.startsWith('03') ||
                   cleanedNumber.startsWith('07') || cleanedNumber.startsWith('08') ||
                   cleanedNumber.startsWith('+612') || cleanedNumber.startsWith('+613') ||
                   cleanedNumber.startsWith('+617') || cleanedNumber.startsWith('+618')) {
            // Exclude Australian landlines
            return '';
        } else if (cleanedNumber.startsWith('+64')) {
            // Already a New Zealand number
            return cleanedNumber;
        } else if (cleanedNumber.startsWith('64')) {
            // Prefix '64XXXXXXXXX' with '+64'
            cleanedNumber = '+64' + cleanedNumber.substring(2);
        } else if (!cleanedNumber.startsWith('+')) {
            // For all other numbers, assume international and add '+'
            cleanedNumber = '+' + cleanedNumber;
        }

        // Allow any number that starts with '+' and has at least 9 digits
        if (cleanedNumber.startsWith('+') && cleanedNumber.replaceAll('[^0-9]', '').length() >= 9) {
            return cleanedNumber;
        }

        return ''; // Exclude anything not valid
    }
}