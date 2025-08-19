/********************************************************************************************
* @Name         CampTicketUtil
* @Author       Daniel Reyes
* @Date         25/02/2023
* @Description  This apex class is used to map ticket types to age ranges. Used on 
*               FamilyInvitationsController and CampQuality class.
******************************************************************************************* 
MODIFICATION LOG
* Version          Developer          Date               Description
*
*  1.0             Daniel Reyes       25/02/2025         Initial creation  
********************************************************************************************/ 

public class CampTicketUtil {
    // A simple wrapper to hold the age range values.
    public class AgeRange {
        public Integer ageFrom;
        public Integer ageTo;
        
        public AgeRange(Integer ageFrom, Integer ageTo) {
            this.ageFrom = ageFrom;
            this.ageTo = ageTo;
        }
    }
    
    public static AgeRange getAgeRange(String ticketType) {
        if(ticketType == 'Mini Camp') {
            return new AgeRange(4, 6);
        } else if(ticketType == 'Jnr Camp') {
            return new AgeRange(6, 9);
        } else if(ticketType == 'Middle Camp') {
            return new AgeRange(10, 13);
        } else if(ticketType == 'Joint Junior and Middle Camp') {
            return new AgeRange(7, 13);
        } else if(ticketType == 'Joint Mini Jun and Middle') {
            return new AgeRange(4, 13);
        } else if(ticketType == 'Virtual Camp') {
            return new AgeRange(7, 15);
        } else if(ticketType == 'Teens 13- 15') {
            return new AgeRange(13, 15);
        } else if(ticketType == 'Leadership 15-17') {
            return new AgeRange(15, 17);
        }
        // default case
        return new AgeRange(0, 0);
    }
}