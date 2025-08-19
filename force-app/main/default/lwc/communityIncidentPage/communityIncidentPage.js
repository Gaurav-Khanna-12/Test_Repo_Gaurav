import { LightningElement, wire, track } from 'lwc';
import checkIncidentAccess from '@salesforce/apex/CommunityLoginController.checkIncidentAccess';
import fatchIncident from '@salesforce/apex/CommunityLoginController.fatchIncidentRecord';
import updateIncident from '@salesforce/apex/CommunityLoginController.updateCommentIncident';
import userInfo from '@salesforce/apex/CommunityLoginController.avtarUser';
import headerblueImg from '@salesforce/resourceUrl/CQ_blueImage';
//Custom Label
import incidents from '@salesforce/label/c.CQ_Incidents';
import addNewBtn from '@salesforce/label/c.CQ_Add_New_btn';
import downloadIncident from '@salesforce/label/c.CQ_Download_Incident';
import incidentIdtableHeader from '@salesforce/label/c.CQ_Incident_ID_table_header';
import incidentDateTimetableHeader from '@salesforce/label/c.CQ_Incident_Date_Time_table_header';
import incidentTypeTableHeader from '@salesforce/label/c.CQ_Incident_Type_table_header';
import severityTableHeader from '@salesforce/label/c.CQ_Severity_table_header';
import statusTableHeader from '@salesforce/label/c.CQ_Status_table_header';
import reporternameTableheader from '@salesforce/label/c.CQ_Reporters_Name_table_header';
import affectedPerson from '@salesforce/label/c.CQ_Affected_Person';
import actionTableHeader from '@salesforce/label/c.CQ_Action_table_header';
import LightningAlert from 'lightning/alert';
import partialFont from '@salesforce/resourceUrl/campQualityCss';
import { loadStyle } from 'lightning/platformResourceLoader';

export default class CommunityIncidentPage extends LightningElement {

     // Resource for the blue header image.
    headerblueImg = headerblueImg;

    label = {
        incidents,
        addNewBtn,
        downloadIncident,
        incidentIdtableHeader,
        incidentDateTimetableHeader,
        incidentTypeTableHeader,
        severityTableHeader,
        statusTableHeader,
        reporternameTableheader,
        actionTableHeader,
        affectedPerson
    }

    // Arrays and variables to store incident data and manage UI states.
    @track username;
    @track incidentDataAccess = [];
    error;
    @track recordId = {};
    showDetails;
    userTimeZone;
    waitForRes = false;
    openRecord = false;
    record = {
        Name:'',
        Incident_Date_Time__c: '',
        RecordType: { Name: '' },
        Severity__c: '',
        Status__c: '',
        Stakeholder_s_Involved__c: '',
        Stakeholder_s_Other__c: '',
        Incident_Location__c: '',
        Incident_description__c: '',
        Were_emergency_services_required__c: '',
        Was_first_aid_required__c: '',
        First_Aid_provided__c: '',
        First_Aider__c: '',
        Incident_Type__c: '',
        Type_of_Behaviour__c: '',
        Observed_Triggers__c: '',
        Staff_Volunteers_Involved__c: '',
        Injuries_sustained__c: '',
        Nature_of_bodily_injury__c: '',
        Emergency_Contact_Notified__c: '',
        Call_Details__c: '',
        Supervisor_Name__c: '',
        Supervisor_Notified_Date__c: '',
        Actions_taken__c: '',
        Volunteer_Comments__c: '',
        Reporters_Name__c: '',
        Affected_Person__c: '',
    };
    @track comment;


    storeSessionUserId;
    //Calling the function in connectedCallback
    connectedCallback(){
        this.userTimeZone = Intl.DateTimeFormat().resolvedOptions().timeZone;
        if(sessionStorage.getItem('userId') != undefined){
            this.storeSessionUserId = sessionStorage.getItem('userId');
            this.incidentAccess();
            this.getUseInfo();
        }
        this.loadMrOrangeStyles();
         // HIGHLIGHTED CHANGE START: Listen for browser back button
        window.addEventListener('popstate', this.handlePopState);
        // HIGHLIGHTED CHANGE END
    }

    // HIGHLIGHTED CHANGE START: Remove event listener on disconnect
    disconnectedCallback() {
        window.removeEventListener('popstate', this.handlePopState);
    }
    // HIGHLIGHTED CHANGE END

    // HIGHLIGHTED CHANGE START: Handle browser back button
    handlePopState = (event) => {
        if (this.openRecord) {
            this.closedDetails();
            window.history.pushState({ incidentOpen: false }, '');
        }
    };
    

    @track sortBy = '';
    @track sortDirection = 'asc';

    handleSort(event) {
    const field = event.currentTarget.dataset.field;
    
    if (this.sortBy === field) {
        this.sortDirection = this.sortDirection === 'asc' ? 'desc' : 'asc';
    } else {
        this.sortBy = field;
        this.sortDirection = 'asc';
    }

    const cloneData = [...this.incidentDataAccess];
    cloneData.sort((a, b) => {
    let valA = a[field];
    let valB = b[field];

    // Normalize undefined or null
    valA = valA !== undefined && valA !== null ? valA : '';
    valB = valB !== undefined && valB !== null ? valB : '';

    // Try to detect if values are numeric
    const isNumber = !isNaN(parseFloat(valA)) && !isNaN(parseFloat(valB));

    // Convert strings to lowercase for case-insensitive comparison
    if (typeof valA === 'string') valA = valA.toLowerCase();
    if (typeof valB === 'string') valB = valB.toLowerCase();

    let result = 0;

    if (isNumber) {
        result = parseFloat(valA) - parseFloat(valB);
    } else if (valA > valB) {
        result = 1;
    } else if (valA < valB) {
        result = -1;
    }

    return this.sortDirection === 'asc' ? result : -result;
});


    this.incidentDataAccess = cloneData;
}
    getSortIconName(field) {
        if (this.sortBy !== field) {
            return 'utility:arrowup'; // default neutral
        }
        return this.sortDirection === 'asc' ? 'utility:arrowup' : 'utility:arrowdown';
    }


    loadMrOrangeStyles() {
        if (location.origin.includes('partial')) {
            loadStyle(this, partialFont + '/campqualityCss/partialFont.css')
                .then(() => {
                    // Stylesheet loaded successfully
                   // console.log('font lodded');
                })
                .catch(error => {
                    // Handle error if stylesheet fails to load
                  //  console.error('Error loading MrOrange stylesheet: ', error);
                });
        }
        else {
            loadStyle(this, partialFont + '/campqualityCss/productionFont.css')
                .then(() => {
                    // Stylesheet loaded successfully
                    //console.log('font lodded');
                })
                .catch(error => {
                    // Handle error if stylesheet fails to load
                   // console.error('Error loading MrOrange stylesheet: ', error);
                });
        }
    }

    trimIncidentId;
    hideIncidentType = false;
    showMessage = false;
    //Invokes the checkIncidentAccess Apex method to check user access to incidents.
    incidentAccess(){
       // console.log('--==> ', this.storeSessionUserId);
        checkIncidentAccess({recUserId : this.storeSessionUserId})
        .then(result=>{
           // console.log('console Result line 124---'+ result);
           // console.log('console Result line 124---'+ JSON.stringify(result));
           // console.log('--result.length--'+ result.length);
            if(!result.includes('No access') && result.length > 0){

            
            this.incidentDataAccess = JSON.parse(result);
            //console.log('---incidentDataAccess---'+ JSON.stringify(this.incidentDataAccess));
            let modifiedIncidentData = [];
            for(const ele of this.incidentDataAccess){
                let objData = {
                    Name : ele.Name,
                    Incident_Type__c : ele.Incident_Type__c,
                    Severity__c : ele.Severity__c,
                    Status__c : ele.Status__c,
                    Reporters_Name__c : ele.Reporters_Name__c,
                    Reporters_Name__c : ele.Reporters_Name__c,
                    Id : ele.Id,
                    Affected_Person__c : ele.Affected_Person__c,
                    hideIncidentType : false
                };


               // console.log('===ele==='+ JSON.stringify(ele));
                if (
                    ele.Incident_Date_Time__c !== undefined && 
                    ele.Incident_Date_Time__c !== '' && 
                    ele.Incident_Date_Time__c.trim().length > 0
                ) {
                    // Convert string to Date object
                    let dateObj = new Date(ele.Incident_Date_Time__c);
                
                    // Define options for correct date and time format
                    let options = { 
                        timeZone: this.userTimeZone, // Ensures proper timezone conversion
                        day: "2-digit", 
                        month: "short", // Converts "03" to "Mar"
                        year: "numeric", 
                        hour: "2-digit", 
                        minute: "2-digit", 
                        hour12: false 
                    };
                    
                  let formattedParts = new Intl.DateTimeFormat("en-AU", options).formatToParts(dateObj);
                    let day = formattedParts.find(part => part.type === "day").value;
                    let month = formattedParts.find(part => part.type === "month").value;
                    let year = formattedParts.find(part => part.type === "year").value;
                    let hour = formattedParts.find(part => part.type === "hour").value;
                    let minute = formattedParts.find(part => part.type === "minute").value;
                    // let dayPeriod = formattedParts.find(part => part.type === "dayPeriod").value;
                        
                    // Combine into the final format: "DD MMM YYYY HH:MM"
                    objData.Incident_Date_Time__c = `${day} ${month} ${year} / ${hour}:${minute}`;
                }                
                
                

                if(ele.Incident_Type__c != 'Customer/Client Complaint' && ele.RecordType.DeveloperName != 'Complaint'){
                   // console.log('---ele.Incident_Type__c line 155--- '+ ele.Incident_Type__c);
                    objData.hideIncidentType = true;
                }
                else{
                    objData.hideIncidentType = false;

                    // this.hideIncidentType = false;
                    //console.log('---ele.Incident_Type__c  line 161---'+ JSON.stringify(objData.hideIncidentType));
                }
                modifiedIncidentData.push(objData);
               // console.log('modifiedIncidentData---166-------'+ modifiedIncidentData);
                // if()

            }
            this.incidentDataAccess = modifiedIncidentData;
           // console.log('---this.incidentDataAccess2'+ JSON.stringify(this.incidentDataAccess));
            }
           else if((this.incidentDataAccess == null || this.incidentDataAccess == undefined || this.incidentDataAccess == '' || this.incidentDataAccess.length === 0 || result.includes('No access'))){
                this.showMessage = true;
            }
        })
        .catch(error=>{
            this.error = error;
           // console.log('---error---'+error);
        })
    }

    defaultBehaviour = false;
    typeOfBeha;
    storingdatetime;
    hideIncidentTypeInDetail = true;
    //Handles the click event for viewing incident details.
    viewhandle(event) {
        this.recordId = event.target.dataset.id;
        fatchIncident({ recordId: this.recordId })
            .then(result => {                              
                this.openRecord = true;
                 window.history.pushState({ incidentOpen: true }, '');
              //  console.log('Innner result---'+ JSON.stringify(result));
                Object.keys(this.record).forEach(field => {
                    // Check if the field exists in the incomingData object
                    if (result.hasOwnProperty(field)) {
                        // Assign the value from incomingData to incidentObject
                        this.record[field] = result[field];
                        if(this.record[field] === 'Customer/Client Complaint'){
                            this.hideIncidentTypeInDetail = true;
                           // console.log('Inside if 197---'+ this.record[field])
                        }
                        else{
                            this.hideIncidentTypeInDetail = false;
                            //console.log('Inside else  201---'+ this.record[field])
                        }
                        //console.log('---this.record[field]----'+ this.record[field])
                        //console.log('---this.record[field]2----'+ JSON.stringify(this.record[field]));
                    }
                    else{
                        // Clear out the field if it doesn't exist in result
                         this.record[field] = '';
                    }
                
            if (result.Incident_Date_Time__c) {
            let dateObj = new Date(result.Incident_Date_Time__c);
            let options = { 
                timeZone: this.userTimeZone, 
                day: "2-digit", 
                month: "short", 
                year: "numeric", 
                hour: "2-digit", 
                minute: "2-digit", 
                hour12: false 
            };

            let formattedParts = new Intl.DateTimeFormat("en-AU", options).formatToParts(dateObj);
            let day = formattedParts.find(part => part.type === "day").value;
            let month = formattedParts.find(part => part.type === "month").value;
            let year = formattedParts.find(part => part.type === "year").value;
            let hour = formattedParts.find(part => part.type === "hour").value;
            let minute = formattedParts.find(part => part.type === "minute").value;
            // let dayPeriod = formattedParts.find(part => part.type === "dayPeriod").value;

            // dateObj.Incident_Date_Time__c = `${day} ${month} ${year} ${hour}:${minute}`;
            this.record.Incident_Date_Time__c = `${day} ${month} ${year} / ${hour}:${minute} `;

            // this.record[Incident_Date_Time__c] = dateObj;
            // result.Incident_Date_Time__c = dateObj;
            // record.Incident_Date_Time__c = dateObj;
            // console.log('Date time in incident view mode is ===>' + record.Incident_Date_Time__c);
            // console.log('Date time in incident view mode is ===>' + result.Incident_Date_Time__c);
            // console.log('Date time obj ==> ' + dateObj.Incident_Date_Time__c );
             }
                });
            //Default behaviour 
            //    if(result.Type_of_Behaviour__c == undefined){
            //         this.defaultBehaviour = true;
            //         this.typeOfBeha = 'Bullying or Harassment';
            //    }

                
        // First format the date
       

        // Then assign to record
        // Object.keys(this.record).forEach(field => {
        //     this.record[field] = result.hasOwnProperty(field) ? result[field] : '';
        // });

                                    

        })
            .catch(error => {
               // console.log('error = ' + JSON.stringify(error));
            })
    }
    //Closes the incident details modal.
      closedDetails() {
    this.openRecord = false;

    // Delay scroll to allow DOM to update
    setTimeout(() => {
        // Try scrolling window
        window.scrollTo({ top: 0, behavior: 'smooth' });

        // OR: scroll a specific container if needed
        // const el = document.querySelector('.scroll-container');
        // if (el) el.scrollTo({ top: 0, behavior: 'smooth' });
    }, 100);

    // Handle history change
    if (window.history.state && window.history.state.incidentOpen) {
        window.history.back();
    }
}


    //Handles the change event for the comment input field.
    changeCommentHandler(event) {
      this.comment = event.target.value;
    }



    getUseInfo(){
           userInfo({reocrdId : this.storeSessionUserId})
           .then(result=>{
               this.username = result.Name;
           })
           .catch(error=>{
             //  console.log('-error--'+ JSON.stringify(error));
           })
    }


    //Handles the save action for updating incident comments.
    handleSave() {
       this.waitForRes = false;
      
    const d = new Date();
    d.setUTCDate(d.getUTCDate());
    const forDate = d.toString().substring(0,d.toString().indexOf('('));
    const newComment = this.comment;

    const updatedComments =`${this.record.Volunteer_Comments__c}\n===${forDate} (${this.username})===\n${newComment}`;
    updateIncident({ comment: updatedComments, recordId: this.recordId })
        .then(result => {
            this.waitForRes = false;
            this.handleAlertClick(result);
        })
        .catch(error => {
            this.waitForRes = false;
        });
    }
    //Handles the opening of the Lightning Alert modal.
    async handleAlertClick(msg) {
        await LightningAlert.open({
            message: msg,
            theme: 'success',
            variant: 'headerless', // this is the header text
        });
         this.openRecord = false;
         window.scrollTo({ top: 0, behavior: 'smooth' });
    }

    get incidentIdSortIcon() {
    return this.getSortIconName('Name');
    }

    get incidentDateSortIcon() {
    return this.getSortIconName('Incident_Date_Time__c');
    }

    get incidentTypeSortIcon() {
        return this.getSortIconName('Incident_Type__c');
    }

    get affectedPersonSortIcon() {
        return this.getSortIconName('Affected_Person__c');
    }

    get reporterNameSortIcon() {
        return this.getSortIconName('Reporters_Name__c');
    }

    getSortIconName(field) {
    if (this.sortBy !== field) {
        return 'utility:arrowup'; // neutral default
    }
    return this.sortDirection === 'asc' ? 'utility:arrowup' : 'utility:arrowdown';
}


}