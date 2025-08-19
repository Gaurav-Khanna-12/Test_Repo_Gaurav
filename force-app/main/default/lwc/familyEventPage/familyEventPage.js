import { LightningElement, track, wire } from 'lwc';
//Import apex methods, static resources and custom labels
import fetchevents from '@salesforce/apex/FamilyEventController.fetchEvents';
import familyEventdetails from '@salesforce/apex/FamilyEventController.familyEventdetails';
import getContactImage from '@salesforce/apex/FamilyEventController.getContactImage';
import noevent from '@salesforce/label/c.CQ_No_Events';
import eventHeading from '@salesforce/label/c.CQ_Event_Heading';
import longDescription from '@salesforce/schema/Special_Needs__c.Long_Description__c';
import shirtSize from '@salesforce/schema/Contact.Shirt_Size__c';
import eventDetails from '@salesforce/label/c.CQ_Event_details';
import headerImg from '@salesforce/resourceUrl/CQ_SkyBlueHeader';
import noEvent from '@salesforce/resourceUrl/CampQuality_Empty_Event';
import noReqEvent from '@salesforce/resourceUrl/CampQuality_Empty_RequestAttend_Event';
import checkIcon from '@salesforce/resourceUrl/CQ_Event_Check_Icon';
import calendaricon from '@salesforce/resourceUrl/CQ_Event_Calendar_Icon';
import locationicon from '@salesforce/resourceUrl/CQ_Event_Location_Icon';
import requestToAttendImage from '@salesforce/resourceUrl/RequestToAttendImage';
import CustomArrow from '@salesforce/resourceUrl/CQ_Event_Custom_Arrow';
import updateStatus from '@salesforce/apex/FamilyEventController.updateEventDetails';
import swimAbility from '@salesforce/schema/Contact.Swimming_Ability__c';
import getConfirmBtnData from '@salesforce/apex/FamilyEventController.getConfirmBtnData';
import getConDatafortable from '@salesforce/apex/FamilyEventController.getConDatafortable';
import getAccountDatatab from '@salesforce/apex/FamilyEventController.getAccountDatatable';
import updateAccountData from '@salesforce/apex/FamilyEventController.updateAccountData';
import updatetableData from '@salesforce/apex/FamilyEventController.updatetableData';
import preferredSessionPicklist from '@salesforce/apex/FamilyEventController.preferredSessionPicklist';
import transportLocationPic from '@salesforce/apex/FamilyEventController.transportLocationPic';
import transportLocationHome from '@salesforce/apex/FamilyEventController.transportLocationHome';
import declineEvent from '@salesforce/apex/FamilyEventController.declineEvent';
import { getPicklistValues } from "lightning/uiObjectInfoApi";
import home_Locations from '@salesforce/schema/Campaign.Available_Getting_Home_Locations__c';
import camp_Locations from '@salesforce/schema/Campaign.Available_Getting_to_Camp_Locations__c';
import { RefreshEvent } from 'lightning/refresh';
import partialFont from '@salesforce/resourceUrl/campQualityCss';
import { loadStyle } from 'lightning/platformResourceLoader';
import LightningAlert from 'lightning/alert';
import getContentVersion from '@salesforce/apex/FamilyEventController.contentVersion';
import contentVersionforEvent from '@salesforce/apex/FamilyEventController.contentVersionforEvent';
import getAttendencePicklistValues from '@salesforce/apex/FamilyEventController.getFamAttPicklistValues';
import City from '@salesforce/schema/Asset.City';
import Street from '@salesforce/schema/Asset.Street';
import { getRecord } from 'lightning/uiRecordApi';
import getFamilyProfiledata from '@salesforce/apex/FamilyMyProfilePageController.getFamilyProfiledata';
import getDeclinedReasonPicklistValues from '@salesforce/apex/FamilyEventController.getDeclinedReasonPicklistValues';
import getfamliymemberAttendance from '@salesforce/apex/FamilyMyProfilePageController.getfamliymemberAttendance';
import getAdditionalSupportValues from '@salesforce/apex/FamilyEventController.getAdditionalSupportValues';
import getPicklistValuesforFamilyAttendance from '@salesforce/apex/FamilyEventController.getPicklistValuesforFamilyAttendance';
import getTableBtnData from '@salesforce/apex/FamilyEventController.getTableBtnData';
import getEmergencyContact from '@salesforce/apex/FamilyEventController.getEmergencyContact';
export default class FamilyEventPage extends LightningElement {
    @track selectedPreferredLocations = [];
    @track selectedFamilyInterest = [];
    @track preferredLocation = [];
    @track familyInterest = [];
    @track savedData = {};
    //Declare the variables, array 
    CustomArrow = CustomArrow;
    checkImg = checkIcon;
    locationimg = locationicon;
    reImage = requestToAttendImage;
    calendarimg = calendaricon;
    NoReqEveent = noReqEvent;
    NoEventImg = noEvent;
    headerSkyBlueImg = headerImg;
    waitForRes = false;
    sessionNotSelected = false;
    title;
    backBtn = false;
    label = {
        noevent,
        eventHeading,
        eventDetails
    }
    @track events = [];
    isComplete = false;
    hasEvent = false;
    familyAttId;
    showUpdatePanel = false;
    eventDetails = false;
    showConfirmAlert = false;
    commentNullError = false;
    @track eventDetail;
    @track conData = [];
    tableAccountFieldData = {
        emergency_Contact: '',
        emergency_Contact_Phone: '',
        emergency_Contact_Mobile: '',
        emergency_Contact_Relationship: '',
        family_Member_On_Treatment: true,
        mediaTakePhoprocessEventData: true,
        mediaparticipant: true,
        mediaSharingPhoto: true,
        consent: true,
        regisPeriodName: '',
        behavioralExpectations: true,
    };
    error;
    swimOptions = [];
    swimAbility = '';
    shirtOptions = [];
    homeOptions = [];
    home_Locations = '';
    campOptions = [];
    camp_Locations = '';
    // optionsPickList = [];
    optionsDroppList = [];
    shirtSize = '';
    specNeedsPick;
    Attendence = '';
    AttendenceValue = [];
    @track familyData = {
        email: '',
        street: '',
        postalCode: '',
        country: '',
        city: '',
        state: '',
        preferredEventLocations: '',
        familyInterest: '',
        phone: '',
        mobilePhone: '',
        shirtSize: '',
        swimmingAbility: '',
        name: '',
        relationship: '',
        birthday: '',
        conId: '',
        contactList: [],
        lastUpdatedDate: '',
        mediaOptInTakeVideoPhotos: false,

        mediaOptInShareParticipants: false,
        mediaPermissionPublic2019: false,
        mediaOptInShareParticipantsChild: false,
        mediaPermissionPublic2019Child: false,
        imageOptInPermissionCorporateChild: false,
        mediapermissioncorporate2019: false
    };
    @track btnConfirmdata = {
        shirtSize: '',
        swimmingAbility: '',
        specialCelebration: '',
        transportPickUpRequired: '',
        transportDropOffRequired: '',
        eventtransportAccOrNot: '',
        homeTransportAcceptOrNot: '',
        medicalComments: '',
        medicationAndVitaminsOptionsvalue: '',
        OTCStandard: '',
        childImmunisationScheduleCurrent: '',
        currentlyonTreatment: '',
        MedicationandVitamins: '',
        hasCentralLine: '',
        hasPortacath: '',
        dietList: [],
        speNeedList: [],
        speNeedDelete: [],
        id: '',
        hideLocationField: '',
        memId: '',
        requiresMedicationOrVitamins: ''
        //Attendence:''
    }
    @track requestEvents = [];
    @track requestToAttendEvents = [];
    @track isModalOpen = false;
    @track yesNoOption = [{
        label: 'Yes', value: 'Yes',
    },
    {
        label: 'No', value: 'No'
    }];
        relationshipOptions = [
        { label: "Grandmother", value: "Grandmother" },
        { label: "Grandfather", value: "Grandfather" },
        { label: "Godparent", value: "Godparent" },
        { label: "Aunt", value: "Aunt" },
        { label: "Uncle", value: "Uncle" },
        { label: "Sister", value: "Sister" },
        { label: "Brother", value: "Brother" },
        { label: "Step-sister", value: "Step-sister" },
        { label: "Step-brother", value: "Step-brother" },
        { label: "Son", value: "Son" },
        { label: "Daughter", value: "Daughter" },
        { label: "Cousin", value: "Cousin" },
        { label: "Mother", value: "Mother" },
        { label: "Father", value: "Father" },
        { label: "Parent/Legal Guardian", value: "Parent/Legal Guardian" },
        { label: "Step-mother", value: "Step-mother" },
        { label: "Step-father", value: "Step-father" },
        { label: "Spouse / Partner", value: "Spouse / Partner" },
        { label: "Family Friend", value: "Family Friend" },
        { label: "Neighbour", value: "Neighbour" },
        { label: "Nanny / Babysitter", value: "Nanny / Babysitter" },
        { label: "Carer / Support Worker", value: "Carer / Support Worker" },
        { label: "Foster Care", value: "Foster Care" }
    ];

    isLoading = false;
    @track contactData = [];  // This will hold the contact data with image URLs
    getStatusInfo(status) {
        const STATUS_INFO = {
            'Accepted': { label: 'Request Accepted', icon: 'utility:success', backgroundColor: 'slds-theme_success ' },
            'Declined': { label: 'Declined by you', icon: 'utility:error', backgroundColor: 'slds-theme_error ' },
            'Request to Attend': { label: 'Request Pending', icon: 'utility:clock', backgroundColor: 'slds-theme_warning ' }
        };
        return STATUS_INFO[status?.trim()] || { label: status, icon: 'utility:question', backgroundColor: 'slds-theme_default' };
    }


    getEventClasses(event) {
        const statusInfo = event.statusInfo || [];
        return statusInfo.map(status => `status-badge badge-overaly ${status.backgroundColor}`).join(' ');
    }

    statusBadgeClass(status) {
        const statusInfo = this.getStatusInfo(status);
        return `status-badge ${statusInfo.backgroundColor}`;
    };
    @track yesNoOptionMedical = [
        { label: '--Please Select--', value: '' },
        { label: 'Yes', value: 'Yes' },
        { label: 'No', value: 'No' }
    ];

    @track medicationAndVitaminsOptions = [
        {
            label: 'Option #1 (our preferred option):\nMedication will be prepared in a Webster Pack organised through your pharmacist (dosette boxes can be used if dispensed by the hospital pharmacy and sealed with clear instructions from the pharmacy),\nor medication that is provided as part of a signed management plan which the child will have a copy of with their medication on camp.',
            value: 'Webster Pack'
        },
        {
            label: 'Option #2:\nMedication will be handed in its original packaging with the dosage and child’s name. Please include an ice brick if required.\nFor Option #2 you will need to get your doctor to complete the Doctors Consent and Medication Chart for medications, vitamins, & asthma puffers/epi pens without a signed management plan. This form will be emailed to you if your child is accepted for camp.',
            value: 'Original Packaging'
        }
    ];
    OpenHome() {
        window.open('/familyportal/?page=home', '_self');
    }
    OpenEvent() {
        window.open('/familyportal/?page=event', '_self');
    }
    openGateway() {
        window.open('/familyportal/?page=retreat', '_self');
    }
    @track showMap = false;
    handleTabClick(event) {
        console.log('Tab clicked:', event.currentTarget.dataset.tab);
        const tab = event.currentTarget.dataset.tab;
        if (tab === 'map') {
            console.log('Showing map');
            this.showMap = true;
        } else if (tab === 'event') {
            console.log('Showing event details');
            this.showMap = false;
        }
    }
    get eventTabClass() {
        return `slds_customAnchor header-padding ${this.showMap ? '' : 'active-tab'}`;
    }
    get mapTabClass() {
        return `slds_customAnchor header-padding ${this.showMap ? 'active-tab' : ''}`;
    }

    get hasMarkers() {
        return Array.isArray(this.addressMarkers) &&
            this.addressMarkers.some(marker =>
                marker.location && Object.keys(marker.location).length > 0
            );
    }
    @track showDeclineModal = false;
    handleDeclineClick() {
        this.showDeclineModal = true;
    }
    closeModal2() {
        this.showDeclineModal = false;
    }
    @wire(getDeclinedReasonPicklistValues)
    wiredDeclinedReasonPicklist({ error, data }) {
        if (data) {
            // Map the list of maps to SelectOption format
            this.declinedReasonOptions = data.map(option => ({
                label: option.label,
                value: option.value
            }));
        } else if (error) {
            console.error('Error fetching picklist values:', error);
        }
    }
    handleDietDescriptionChange2(event) {
        this.selectedDeclinedReason = event.detail.value;
        this.showErrorMessage = false; // Hide error message when a valid reason is selected
        console.log('Selected declined reason:', this.selectedDeclinedReason);
    }
    handleDeclineEvent2() {
        // Make sure a reason is selected
        const combobox = this.template.querySelector('lightning-combobox');
        if (this.selectedDeclinedReason) {
            // Reset custom validity
            combobox.setCustomValidity('');
            this.showErrorMessage = false; // Hide error messages

            // Call Apex to update the Campaign and Family Attendance record
            declineEvent({ campaignId: this.campaignId, cancelReason: this.selectedDeclinedReason })
                .then(result => {
                    console.log('Campaign status updated successfully');
                    this.callEventWithId();
                    // Optionally, close modals or update UI
                    this.cancelationwindow = false;
                    this.isRequestToAttend = false;
                })
                .catch(error => {
                    this.cancelationwindow = false;
                    console.error('Error updating campaign status:', error);
                });
        } else {
            // Show error message if no reason is selected
            combobox.setCustomValidity('Please select a reason for declining');
            combobox.reportValidity(); // Trigger the error message to appear
            this.showErrorMessage = true;
        }
    }
    cancelReason = '';
    DeclineEventApex() {
        declineEvent({ campaignId: this.campaignId, cancelReason: this.cancelReason })
            .then(result => {
                console.log('Event Declined Successfully');
                this.callEventWithId();
                this.showDeclineModal = false;
                this.showDeclineModal = false;
                // Handle the result if needed (e.g., success message)
                // Optionally, show a success toast or update UI
            })
            .catch(error => {
                this.showDeclineModal = false;
                // Handle the error if something goes wrong
                console.error('Error in declining the event:', error);
                // Optionally, show an error toast or update UI with error message
            });
    }


    // Index tracking for diet list
    keyIndexdiet = 0;
    @track dietForCon = [
    ]
    // Index tracking for special needs list
    keyIndex = 0;
    @track specialFOrCon = [
    ]

    hideDietFields = false;
    hideSpecialNeedFields = false;
    isAgeCamp = false;

    updateRegHandle(event) {
        let regId = event.target.dataset.id;
        console.log('Updating Registration:', regId);
    }

    cancelHandle(event) {
        let regId = event.target.dataset.id;
        console.log('Cancelling Registration:', regId);
    }

    //Get the shirtSize picklist values from the database by the record type
    @wire(getPicklistValues, {
        recordTypeId: "012280000007dCj",
        fieldApiName: shirtSize
    })
    wiredTypePicklistValuesShirt({ error, data }) {
        if (data) {
            // Map the data values to an array of options
            this.shirtOptions = data.values.map(option => {
                return {
                    label: option.label,
                    value: option.value
                };
            });
        }

        // If there is an error
        else if (error) {
        }
    }
    ContactUS() {
        window.open('/familyportal/?page=contactus', '_self');
    }

    //Get additional support picklist values from the database by the record type
    additionalSupport = [];
    //Get the swimAbility picklist values from the database by the record type
    @wire(getPicklistValues, {
        recordTypeId: "012280000007dCj",
        fieldApiName: swimAbility
    })
    wiredTypePicklistValuesSwim({ error, data }) {
        if (data) {
            // Map the data values to an array of options
            this.swimOptions = data.values.map(option => {
                return {
                    label: option.label,
                    value: option.value
                };
            });
        }

        // If there is an error
        else if (error) {
        }
    }

    handlemedicationAndVitaminsOptions(event) {
        // this.medicationAndVitaminsOptionsvalue = event.target.value;
    }

    @wire(getAttendencePicklistValues, {})
    // Define a wired property for rating picklist values
    wiredRatingPicklistValues({ error, data }) {
        // If data is returned from the wire function
        if (data) {
            // Map the data to an array of options
            this.AttendenceValue = data.map(option => {
                console.log('this.AttendenceValue' + this.AttendenceValue);
                return {
                    label: option.label,
                    value: option.value
                };
            });
        }
        // If there is an error
        else if (error) {
            // Log the error to the console
            console.error(error);
        }
    }

    // Function to handle changes in the swim ability and shirt size selection
    handleSwimAbilityChange(event) {
        this.btnConfirmdata.swimmingAbility = event.target.value;
    }
    handleShirtSizeChange(event) {
        this.btnConfirmdata.shirtSize = event.target.value;
    }
    stopPropagation(event) {
        event.stopPropagation();
    }
    // handleAttendenceChange(event) {
    //     this.btnConfirmdata.Attendence = event.target.value;
    // }
    storeSessionUserId;
    parameters = {};
    setSesForEveDetail;
    allowUpdates = false;
    connectedCallback() {
        this.currentStep = 0;
        if (sessionStorage.getItem('OTP') != undefined) {
            this.storeSessionUserId = sessionStorage.getItem('OTP');
            //this.storeSessionUserId= 'F5Yp1TgLLX3ZTM1EfcqpqfIZb4PFAODy14Wy6w2YSIurMS5WB7U3YdZmv6vzEqZ2';
            console.log('🔑 Found session user ID, loading profile data...');
            this.getFamilyEventsData();
            this.getProfileData();
        } else {
            console.log('⚠️ No session user ID found - using sample data');
            this.loadMrOrangeStyles();
        }
        if (sessionStorage.getItem('OTP') != undefined) {
            this.storeSessionUserId = sessionStorage.getItem('OTP');
            console.log('line 246--' + this.storeSessionUserId);
            this.getFamilyEventsData();
            this.parameters = this.getQueryParameters();
            console.log('--this.parameters line 248---' + JSON.stringify(this.parameters));
            if (this.parameters.Id != undefined) {
                this.campaignId = this.parameters.Id;
                console.log('Inside 250 line---' + this.campaignId);
                this.callEventWithId();
                this.setSesForEveDetail = sessionStorage.setItem('urlParameter', this.parameters.Id);
            }
        }
    }
    loadMrOrangeStyles() {
        let urlName;
        if (location.origin.includes('partial')) {
            urlName = '/campqualityCss/partialFont.css';
        }
        else {
            urlName = '/campqualityCss/productionFont.css';
        }

        loadStyle(this, partialFont + urlName)
            .then(() => {
                // Stylesheet loaded successfully
            })
            .catch(error => {
                // Handle error if stylesheet fails to load
                console.error('Error loading MrOrange stylesheet: ', error);
            });
    }

    getQueryParameters() {

        var params = {};
        var search = location.search.substring(1);
        if (search) {
            params = JSON.parse('{"' + search.replace(/&/g, '","').replace(/=/g, '":"') + '"}', (key, value) => {
                return key === "" ? value : decodeURIComponent(value)
            });
        }
        return params;
    }

    @track versionData;

    async loadContentVersion2(contentVersionId) {
        try {
            const result = await contentVersionforEvent({ contentVerId: contentVersionId });
            return result;
        } catch (error) {
            // Handle errors here
            console.error('Error in loadContentVersion2:', error);
        }
    }

    @track versionData;

    async loadContentVersion(contentVersionId) {
        try {
            const result = await getContentVersion({ contentVerId: contentVersionId });
            return result;
        } catch (error) {
            return undefined;
        }
    }

    eventImage = '';
    @track addressMarkers = [];

    async getFamilyEventsData() {
        this.waitForRes = true;
        this.events = [];
        this.hasEvent = false;
        this.hasRequestEvents = false;
        this.isLoading = true;

        try {
            const result = await fetchevents({ recUserId: this.storeSessionUserId });
            console.log('Raw result from Apex:', result);

            const newEvents = [];
            const requestToAttendEvents = [];

            for (const ele of result) {
                const cleanEle = JSON.parse(JSON.stringify(ele));
                console.log('Cleaned event data:', cleanEle);

                console.log('Cleaned event data Image:', cleanEle.bolbData);


                const objData = {
                    Event_Type__c: cleanEle.camp?.Event_Type__c || '',
                    StartDate: this.formatDateString(cleanEle.camp?.StartDate),
                    EndDate: this.formatDateString(cleanEle.camp?.EndDate, false),
                    Event_time__c: cleanEle.camp?.Event_time__c || '',
                    RVSP__c: cleanEle.camp?.RVSP__c || '',
                    Portal_Title__c: cleanEle.camp?.Portal_Title__c || '',
                    Id: cleanEle.camp?.Id || '',
                    bolbData: Array.isArray(cleanEle.bolbData) ? cleanEle.bolbData : [],
                    isblobData: cleanEle.bolbData?.length > 0,
                    attendanceValues: Array.isArray(cleanEle.attendanceValues) ? cleanEle.attendanceValues : [],
                };

                objData.hasRequestToAttend = objData.attendanceValues.includes('Invited');

                if (Array.isArray(objData.attendanceValues) && objData.attendanceValues.length > 0) {
                    objData.statusInfo = objData.attendanceValues.map(status => this.getStatusInfo(status));
                    objData.eventClasses = this.getEventClasses(objData);
                } else {
                    objData.statusInfo = [];
                }

                // Load image blobs if needed
                if (objData.isblobData) {
                    const blobPromises = objData.bolbData.map(item => this.loadContentVersion(item));
                    const resolvedBlobs = (await Promise.all(blobPromises)).filter(Boolean);
                    objData.bolbData = resolvedBlobs;
                    objData.isblobData = resolvedBlobs.length > 0;
                }

                if (objData.hasRequestToAttend) {
                    requestToAttendEvents.push(objData);
                } else {
                    newEvents.push(objData);
                }
            }

            this.events = newEvents;
            this.requestEvents = requestToAttendEvents;
            this.hasEvent = newEvents.length > 0;
            this.hasRequestEvents = requestToAttendEvents.length > 0;
            this.isLoading = false;
        } catch (error) {
            console.error(' Error fetching family events:', JSON.parse(JSON.stringify(error)));
        } finally {
            console.log('final Data---> ', JSON.stringify(this.requestEvents));
            console.log('event data(not coming anynway?---- ', JSON.stringify(this.events));
            this.waitForRes = false;
            this.isLoading = false;
        }
    }
    formatDateString(dateStr, includeYear = true) {
        if (!dateStr) return '';

        const [year, month, day] = dateStr.split('-').map(Number);
        const dateObj = new Date(year, month - 1, day);

        const dayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
        const monthNames = [
            'January', 'February', 'March', 'April', 'May', 'June', 'July',
            'August', 'September', 'October', 'November', 'December'
        ];

        const dayOfWeek = dayNames[dateObj.getDay()];
        const dayOrdinal = [1, 21, 31].includes(day) ? 'st'
            : [2, 22].includes(day) ? 'nd'
                : [3, 23].includes(day) ? 'rd'
                    : 'th';

        if (includeYear) {
            return `${dayOfWeek}, ${day}${dayOrdinal} ${monthNames[month - 1]} ${year}`;
        } else {
            return `${dayOfWeek}, ${day}${dayOrdinal} ${monthNames[month - 1]}`;
        }
    }
    // Function to handle changes in the diet combo box values
    handleChangediet(event) {
        // Extracting the record ID and selected value from the event
        const recordId = event.target.dataset.recordid;
        const selectedValue = event.target.value;
        if (event.target.name === 'dietName') {
            // Find the item in dietForCon with the matching recordId
            let itemToUpdate = this.btnConfirmdata.dietList.find(item => item.id == recordId);

            if (itemToUpdate) {
                // Update the dietDescription property of the item
                itemToUpdate.dietDescription = selectedValue;

                // You may want to update dietForCon to trigger reactivity in the template
                this.btnConfirmdata.dietList = [...this.btnConfirmdata.dietList];
            }
        }
        if (event.target.name === 'dietComment') {
            // Find the item in dietForCon with the matching recordId
            let itemToUpdate = this.btnConfirmdata.dietList.find(item => item.id == recordId);

            if (itemToUpdate) {
                // Update the dietComment property of the item
                itemToUpdate.dietComment = selectedValue;
                // You may want to update dietForCon to trigger reactivity in the template
                this.btnConfirmdata.dietList = [...this.btnConfirmdata.dietList];
            }
        }
    }

    // Function to handle changes in the special need combo box values
    handleChange(event) {
        // Extracting the record ID and selected value from the event
        let recordId = event.target.dataset.recordid;
        let selectedValue = event.target.value;
        if (event.target.name === 'speNeedDes') {
            // Find the item in dietForCon with the matching recordId
            let itemToUpdate = this.btnConfirmdata.speNeedList.find(item => item.id == recordId);
            if (itemToUpdate) {
                // Update the dietDescription property of the item
                itemToUpdate.specNeedDescription = selectedValue;
                // Triggering reactivity in the template by updating 'speNeedList'
                this.btnConfirmdata.speNeedList = [...this.btnConfirmdata.speNeedList];
            }
        }
        if (event.target.name === 'speNeedCom') {
            // Finding the item in 'btnConfirmdata.speNeedList' with the matching recordId
            let itemToUpdate = this.btnConfirmdata.speNeedList.find(item => item.id == recordId);

            if (itemToUpdate) {
                // Update the specNeedComment property of the item
                itemToUpdate.specNeedComment = selectedValue;
                // Triggering reactivity in the template by updating 'speNeedList'
                this.btnConfirmdata.speNeedList = [...this.btnConfirmdata.speNeedList];
            }
        }
    }
    campaignId;
    campIdUrl;
    eventDetailsHandleDirect(event) {
        const eventId = event.currentTarget.dataset.id;
        this.campaignId = eventId;
        this.campIdUrl = '/familyportal/?page=event&Id=' + this.campaignId;
        window.open(this.campIdUrl, '_self');
    }
    @track bolbData = [];
    async callEventWithId() {
        try {
            this.eventDetails = true;
            console.log('line 533 camp id---' + this.campaignId);
            console.log('line 536--' + this.storeSessionUserId);
            console.log(this.campaignId);
            console.log(this.storeSessionUserId);
            const result = await familyEventdetails({ campId: this.campaignId, recUserId: this.storeSessionUserId });
            this.waitForRes = false;
            this.eventDetail = result;
            console.log('Line 537--' + JSON.stringify(result));
            if (result.EventDuration != undefined) {
                this.eventDetail.EventDuration = this.formatDuration(result.EventDuration);
            }
            if (result.startDate != undefined) {
                this.eventDetail.startDate = this.dayFormatfunction(result.startDate);
            }

            if (result.endDate != undefined) {
                this.eventDetail.endDate = this.dayFormatfunction(result.endDate);
            }
            this.eventOptions = result.eventOptions;
            this.groupEventOptions(result.eventOptions);
            if (Array.isArray(result.addressMarkers)) {
                this.addressMarkers = result.addressMarkers;
            } else {
                this.addressMarkers = [];
            }
            this.hasWhatToBringOptions = this.whatToBringOptions && this.whatToBringOptions.length > 0;
            this.hasIncludedOptions = this.includedOptions && this.includedOptions.length > 0;
            this.hasExcludedOptions = this.excludedOptions && this.excludedOptions.length > 0;

            if (result.familyattendance && Array.isArray(result.familyattendance)) {
                result.familyattendance.forEach(att => {
                    const status = att.FA_00000__c;
                    if (status === 'Accepted') {
                        this.isAccepted = true;
                    } else if (status === 'Declined') {
                        this.isDeclined = true;
                    } else if (status === 'Request to Attend') {
                        this.isRequestToAttend = true;
                    }
                });
            }
            // console.log('MAP Issues-->'+ JSON.stringify(this.addressMarkers));
            if (result.recordTypeName == 'Age_Camp') {
                this.isAgeCamp = true;
                // console.log('result line 504----' + result);
                this.OTCStandardError = false;
                this.currentlyonTreatmentError = false;
                this.requiresMedicationOrVitaminsError = false;
                this.hasCentralLineError = false;
                this.hasPortacathError = false;
                this.childImmunisationScheduleCurrentError = false;
            }
            if (result.blobEventImages !== undefined && result.blobEventImages.length > 0) {
                for (const item of result.blobEventImages) {
                    if (item.bolbData && typeof item.bolbData[Symbol.iterator] === 'function') {
                        for (const ele of item.bolbData) {
                            const imageData = await this.loadContentVersion2(ele); // Await the result here
                            if (imageData !== undefined) {
                                this.bolbData.push('data:image/png;base64,' + imageData);
                            }
                        }
                    }
                }
            }
            this.hasEvent = false;
            this.backBtn = true;
        } catch (error) {
            // Handle errors here
            console.error('Error message:', error.message);
            console.error('Stack trace:', error.stack);
            this.waitForRes = false;

        }
    }
    groupEventOptions(eventOptions) {
        this.whatToBringOptions = eventOptions.filter(option => option.Option_Type__c == 'What to bring');
        this.includedOptions = eventOptions.filter(option => option.Option_Type__c == 'Included');
        this.excludedOptions = eventOptions.filter(option => option.Option_Type__c == 'Excluded');
    }

    get attendance() {
        return (this.eventDetail.familyattendance && this.eventDetail.familyattendance.length)
            ? this.eventDetail.familyattendance[0]
            : null;
    }

    get isInvited() {
        return this.attendance?.FA_00000__c === 'Invited';
    }
    get attendanceStatusInfo() {
        return this.getStatusInfo(this.attendance?.FA_00000__c);
    }

    get attendanceClasses() {
        return this.statusBadgeClass(this.attendance?.FA_00000__c);
    }

    statusBadgeClass(status) {
        const info = this.getStatusInfo(status);
        return `status-badge-2 ${info.backgroundColor}`;
    }
    formatDuration(hours) {
        let days = Math.floor(hours / 24);
        let remainingHours = hours % 24;
        let durationString = '';
        if (days > 0) {
            durationString += `${days} day${days > 1 ? 's' : ''}`;
        }
        if (remainingHours > 0 || days === 0) {
            if (durationString) {
                durationString += ' and ';
            }
            durationString += `${remainingHours} hour${remainingHours !== 1 ? 's' : ''}`;
        }
        return durationString.trim();
    }


    dayFormatfunction(datetoFormat) {
        let dateComponents = datetoFormat.split('-');
        let year = dateComponents[2];
        let monthIndex = parseInt(dateComponents[1]) - 1;
        let day = parseInt(dateComponents[0]);

        // Create a Date object to get the day of the week
        let inputDate = new Date(year, monthIndex, day);

        // Define an array for day names
        const dayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

        // Get the day of the week
        let dayOfWeek = dayNames[inputDate.getDay()];


        // Define an array for month names
        const monthNames = [
            'January', 'February', 'March', 'April', 'May', 'June', 'July',
            'August', 'September', 'October', 'November', 'December'
        ];

        // Get the month name
        let month = monthNames[monthIndex];

        // Convert day to ordinal form (1st, 2nd, 3rd, etc.)
        let dayOrdinal = '';
        if (day === 1 || day === 21 || day === 31) {
            dayOrdinal = 'st';
        } else if (day === 2 || day === 22) {
            dayOrdinal = 'nd';
        } else if (day === 3 || day === 23) {
            dayOrdinal = 'rd';
        } else {
            dayOrdinal = 'th';
        }

        return `${dayOfWeek}, ${day}${dayOrdinal} ${month}`;
    }
    // Function to handle going back from event details.
    // backHandle() {
    //     // Updating flags to control the visibility of different components
    //     this.eventDetails = false;
    //     this.hasEvent = true;
    //     this.showUpdatePanel = false;
    //     this.backBtn = false;
    // }
    callHandle;

    // Function to update the status to 'Declined' for a family attendance
    updateStatusDeclined(event) {
        // const tilt = event.target.dataset.value;
        this.customModalOpen = true;
        //this.callHandle = 'Declined';
        console.log('this.dataget ' + this.callHandle);
        this.title = "Declined Event Invitation";
        console.log('this.title: ' + this.title);
        this.customQue = false;
        this.showPickList = true;
        this.customModalValidation = false;
        this.familyAttId = event.target.dataset.id;
    }
    handleDeclined() {
        // Setting a flag to indicate that the component is waiting for a response
        this.showUpdatePanel = false;
        this.customModalOpen = false;
        this.waitForRes = true;
        // Calling the 'updateStatus' Apex method with Family Attendance Id, status, and cancel reason
        updateStatus({ famiAttId: this.familyAttId, status: 'Declined', cancelReason: '', cancelResasonPicklist: this.cancelReasPicValue })
            .then(result => {
                // Handling the result by triggering an alert and resetting the 'waitForRes' flag
                this.handleAlertClick('Declined');
                this.waitForRes = false;
                this.callEventWithId();
            })
            .catch(error => {
                // Resetting the 'waitForRes' flag in case of an error
                console.log('Error2=>' + JSON.stringify(error));
                this.waitForRes = false;
            })
    }
    @track getfamAttId;
    @track pickListValueSession = [{ label: 'Select an Option', value: '', selected: false }];
    hideSessionDropdown = false;
    // Function to handle updating registration details
    updateRegHandle(event) {
        this.getAllowUpdate();
        console.log('allowed updates at 642', this.allowUpdates);
        this.conData = [];
        this.getfamAttId = event.target.dataset.id;
        window.scrollTo(0, document.body.scrollHeight - 50);
        // Setting a flag to indicate that the component is waiting for a response
        this.showUpdatePanel = true;
        // Calling the 'getConDatafortable' Apex method to retrieve registration details
        getConDatafortable({ familyAttId: this.getfamAttId })
            // Processing each item in the result to create formatted data
            .then(result => {
                result.forEach(item => {
                    let data = {
                        Family_Member_Type__c: item.Contact__r.Family_Member_Type__c,
                        Swimming_Ability__c: item.Contact__r.Swimming_Ability__c,
                        AccountId: item.Contact__r.AccountId,
                        Id: item.Contact__r.Id,
                        memId: item.Id,
                        Shirt_Size__c: item.Contact__r.Shirt_Size__c,
                        Name: item.Contact__r.Name,
                        confirmdetails: this.allowUpdates ? true : (item.Attendance__c == 'Request to Attend' || item.Attendance__c == 'Declined' ? false : true),
                        // confirmdetails : true,
                        //    confirmdetails: item.Attendance__c == 'Request to Attend' || item.Attendance__c == 'Declined' ? false : true,
                        attend: item.Attendance__c == 'Request to Attend' ? true : false
                    };
                    if (data.confirmdetails != false && this.tableAccountFieldData.behavioralExpectations == false && this.tableAccountFieldData.consent == false) {
                        this.isComplete = true;
                    }
                    console.log('data at 730 ', data.confirmdetails);
                    // Adding the formatted data to the 'conData' array
                    this.conData.push(data);
                    console.log('Line 688---' + JSON.stringify(this.conData));
                })
            })
            .catch(error => {
                console.log('Error3=>' + JSON.stringify(error));
            })
        getAccountDatatab({ recUserId: this.storeSessionUserId, campId: this.campaignId, famAttId: this.getfamAttId })
            // Calling the 'getAccountDatatab' Apex method to retrieve account field data
            .then(result => {
                // Updating the component's 'tableAccountFieldData' property with the retrieved result
                this.tableAccountFieldData = result;
                //Assigning the values to wrapper class variables with retrived result and use that variable in HTML
                this.tableAccountFieldData.emergency_Contact = result.emergency_Contact;
                if (this.tableAccountFieldData.emergency_Contact == undefined || this.tableAccountFieldData.emergency_Contact == '') {
                    this.tableAccountFieldData.emergency_Contact = '';
                }
                this.tableAccountFieldData.emergency_Contact_Phone = result.emergency_Contact_Phone;
                if (this.tableAccountFieldData.emergency_Contact_Phone == undefined || this.tableAccountFieldData.emergency_Contact_Phone == '') {
                    this.tableAccountFieldData.emergency_Contact_Phone = '';
                }
                this.tableAccountFieldData.emergency_Contact_Mobile = result.emergency_Contact_Mobile;
                if (this.tableAccountFieldData.emergency_Contact_Mobile == undefined || this.tableAccountFieldData.emergency_Contact_Mobile == '') {
                    this.tableAccountFieldData.emergency_Contact_Mobile = '';
                }
                this.tableAccountFieldData.emergency_Contact_Relationship = result.emergency_Contact_Relationship;
                if (this.tableAccountFieldData.emergency_Contact_Relationship == undefined || this.tableAccountFieldData.emergency_Contact_Relationship == '') {
                    this.tableAccountFieldData.emergency_Contact_Relationship = '';
                }
                this.selectedSessionPickList = result.regisPeriodName;
                if (result.regisPeriodName == undefined || result.regisPeriodName == '') {
                }
                this.tableAccountFieldData.family_Member_On_Treatment = result.family_Member_On_Treatment;

                this.tableAccountFieldData.mediaTakePhoto = result.mediaTakePhoto;
                this.openSharing = result.mediaTakePhoto;
                this.tableAccountFieldData.mediaparticipant = result.mediaparticipant;
                this.tableAccountFieldData.mediaSharingPhoto = result.mediaSharingPhoto;
                this.tableAccountFieldData.consent = result.consent;
                this.tableAccountFieldData.behavioralExpectations = result.behavioralExpectations;

                preferredSessionPicklist({ camId: this.campaignId })
                    .then(result => {
                        if (result != undefined && result != '') {
                            this.pickListValueSession = [{ label: 'Select an Option', value: '', selected: false }];
                            result.forEach(item => {
                                const obj = {
                                    label: item.label,
                                    value: item.value,
                                    selected: false
                                }
                                if (item.value == this.selectedSessionPickList) {
                                    obj.selected = true;
                                }
                                this.pickListValueSession.push(obj);
                                this.hideSessionDropdown = false;

                            })
                        }
                        else {
                            this.hideSessionDropdown = true;
                        }

                    })
                    .catch(error => {
                        //(error);
                        console.log(' JSON ERROR-------' + JSON.stringify(error));
                    })
            })
            .catch(error => {
                console.log('Error4=>' + JSON.stringify(error));
            })

    }
    preferresSessVali = false;
    // Function to handle completing the registration process
    completeHandle(event) {
        // Initializing a counter to track the number of confirmed details
        let count = 0;
        this.tableAccountFieldData.regisPeriodName = this.selectedSessionPickList;
        if ((this.tableAccountFieldData.regisPeriodName === undefined || this.tableAccountFieldData.regisPeriodName === '' || this.tableAccountFieldData.regisPeriodName === 'Select an Option') && this.pickListValueSession.length > 1) {
            this.preferresSessVali = true;
        }
        else if (this.selectedSessionPickList != '' || this.selectedSessionPickList != undefined) {
            this.preferresSessVali = false;
        }
        let famIds = [];
        // Looping through each item in 'conData' to count the confirmed details
        this.conData.forEach(item => {
            // if (item.confirmdetails == false) {
            //     count += 1;
            // }
            if (item.attend == true) {
                count += 1;
                famIds.push(item.memId);
            }
        })
        // Checking if at least one confirmed detail is present
        if (count == 0) {
            this.showConfirmAlert = true;
        }

        else if (this.tableAccountFieldData.consent == true && this.tableAccountFieldData.behavioralExpectations == true && this.preferresSessVali == false) {
            this.showConfirmAlert = false;
            this.waitForRes = true;
            // Calling the 'updateAccountData' Apex method to update account data
            updateAccountData({ accData: this.tableAccountFieldData, recUserId: this.storeSessionUserId, campId: this.campaignId, femAttId: this.getfamAttId, famMemList: famIds })
                .then(result => {
                    // Resetting the 'waitForRes' flag and triggering a success alert
                    this.waitForRes = false;
                    this.handleAlertSuccessClick('Registration Completed');
                    this.tableAccountFieldData.consent = false;
                    this.tableAccountFieldData.behavioralExpectations = false;
                    this.eventDetails = false;
                    this.hasEvent = true;
                    this.showUpdatePanel = false;
                    this.backBtn = false;
                })
                .catch(error => {
                    // Resetting the 'waitForRes' flag and logging any errors that occur
                    this.waitForRes = false;
                    this.tableAccountFieldData.consent = false;
                    this.tableAccountFieldData.behavioralExpectations = false;
                })

            // updateStatus({ famiAttId: this.getfamAttId, status: 'Request to Attend', cancelReason: '', cancelResasonPicklist: '' })
            //     .then(result => {
            //         this.waitForRes = false;
            //     })
            //     .catch(error => {
            //         this.waitForRes = false;
            //     })


        }
    }

    // Wire service to fetch picklist values for the 'longDescription' field for dietary requirement with the default record type Id
    @wire(getPicklistValues, {
        recordTypeId: '01228000000iUetAAE', // Default record type Id
        fieldApiName: longDescription
    })
    getPicklistValuesDiet({ error, data }) {
        if (data) {
            // Transforming the picklist values into a format suitable for the component
            let valueList = [];
            //Iterate the result of wire to make in format of label and value
            data.values.forEach(item => {
                valueList.push({ label: item.label, value: item.value });
            });
            // Updating the component's 'specNeedsPick' property with the transformed picklist values
            this.diet = valueList;
        } else if (error) {
            // Handle error
        }
    }

    // Wire service to fetch picklist values for the 'longDescription' field for special need requirements with another record type Id
    @wire(getPicklistValues, {
        recordTypeId: '01228000000iUeuAAE', // Default record type Id
        fieldApiName: longDescription
    })
    getPicklistValuesSpecialNeed({ error, data }) {
        if (data) {
            // Transforming the picklist values into a format suitable for the component
            let specialNeed = [];
            data.values.forEach(item => {
                specialNeed.push({ label: item.label, value: item.value });
            });
            // Updating the component's 'diet' property with the transformed picklist values
            this.specNeedsPick = specialNeed;
        } else if (error) {
            // Handle error
        }


    }
    @track checkAttendingBox = false;
    checkBoxValidation = false;
    dontSave = false;
    //Handle the submit button funtionality 
    submitDetails(event) {

        // Using if-else statements for validation conditions
        if (this.isAgeCamp) {


            if (this.btnConfirmdata.OTCStandard === 'Yes' || this.btnConfirmdata.OTCStandard === 'No') {
                this.OTCStandardError = false;
            } else {
                this.OTCStandardError = true;
            }

            if (this.btnConfirmdata.currentlyonTreatment === 'Yes' || this.btnConfirmdata.currentlyonTreatment === 'No') {
                this.currentlyonTreatmentError = false;
            } else if (this.btnConfirmdata.currentlyonTreatment === '' || this.btnConfirmdata.currentlyonTreatment === undefined) {
                this.currentlyonTreatmentError = true;
            }


            if (this.btnConfirmdata.currentlyonTreatment == 'Yes') {
                if (this.btnConfirmdata.hasCentralLine === 'Yes' || this.btnConfirmdata.hasCentralLine === 'No') {
                    this.hasCentralLineError = false;
                } else if (this.btnConfirmdata.hasCentralLine === '' || this.btnConfirmdata.hasCentralLine === undefined) {
                    this.hasCentralLineError = true;
                }

                if (this.btnConfirmdata.hasPortacath === 'Yes' || this.btnConfirmdata.hasPortacath === 'No') {
                    this.hasPortacathError = false;
                } else if (this.btnConfirmdata.hasPortacath === '' || this.btnConfirmdata.hasPortacath === undefined) {
                    this.hasPortacathError = true;
                }
            }


            if (this.btnConfirmdata.childImmunisationScheduleCurrent === 'Yes' || this.btnConfirmdata.childImmunisationScheduleCurrent === 'No') {
                this.childImmunisationScheduleCurrentError = false;
            } else if (this.btnConfirmdata.childImmunisationScheduleCurrent === '' || this.btnConfirmdata.childImmunisationScheduleCurrent === undefined) {
                this.childImmunisationScheduleCurrentError = true;
            }

            if (this.btnConfirmdata.requiresMedicationOrVitamins === 'Yes' || this.btnConfirmdata.requiresMedicationOrVitamins === 'No') {
                this.requiresMedicationOrVitaminsError = false;
            } else if (this.btnConfirmdata.requiresMedicationOrVitamins === '' || this.btnConfirmdata.requiresMedicationOrVitamins === undefined) {
                this.requiresMedicationOrVitaminsError = true;
            }
        }


        // Logging errors

        console.log('--this.OTCStandardError---' + this.OTCStandardError);
        console.log('--this.currentlyonTreatmentError---' + this.currentlyonTreatmentError);
        console.log('--this.hasCentralLineError---' + this.hasCentralLineError);
        console.log('--this.hasPortacathError---' + this.hasPortacathError);
        console.log('--this.requiresMedicationOrVitaminsError---' + this.requiresMedicationOrVitaminsError);
        // console.log('-- this.requiredmedicalCommentsError---' + this.requiredmedicalCommentsError);



        // Extracting the record ID from the button's dataset
        let recId = event.target.dataset.id;
        // Initializing a counter to track the number of comments that are empty
        let count = 0;
        // Checking if 'dietList' and 'speNeedList' are defined and not null
        if ((this.btnConfirmdata.dietList != undefined || this.btnConfirmdata.dietList != null) && (this.btnConfirmdata.speNeedList != undefined || this.btnConfirmdata.speNeedList != null)) {
            // Looping through 'dietList' to check for empty comments
            this.btnConfirmdata.dietList.forEach(item => {
                if (item.dietComment == '' || item.dietComment == null) {
                    count += 1;
                }
            })
            // Looping through 'speNeedList' to check for empty comments
            this.btnConfirmdata.speNeedList.forEach(item => {
                if (item.specNeedComment == '' || item.specNeedComment == null) {
                    count += 1;
                }
            })

            // Checking if there are any empty comments if they empty show error else don't show error
            if (count > 0) {
                this.commentNullError = true;
            }
            else {
                this.commentNullError = false;
            }
        }
        // Check if no checkbox is selected

        if (this.btnConfirmdata.requiresMedicationOrVitamins == 'Yes' && this.isAgeCamp == true) {

            console.log('--this.btnConfirmdata.medicationAndVitaminsOptionsvalue---line 971--' + this.btnConfirmdata.medicationAndVitaminsOptionsvalue);
            if (this.btnConfirmdata.medicationAndVitaminsOptionsvalue === undefined || this.btnConfirmdata.medicationAndVitaminsOptionsvalue == '') {
                this.checkBoxValidation = true;
                console.log('No checkbox is selected ');
                return; // Exit the function if no checkbox is selected
            }
            else {
                this.checkBoxValidation = false;
            }

            if (this.optionOneSelected == false && this.optionTwoSelected == false) {
                this.checkBoxValidation = true;
                this.dontSave = true;
                return;
            }
        }
        // checkBoxValidation
        if (!this.OTCStandardError && !this.currentlyonTreatmentError && !this.requiresMedicationOrVitaminsError && !this.hasCentralLineError && !this.hasPortacathError && !this.childImmunisationScheduleCurrentError) {
            console.log('Insiide Update Spnipper move--')

            this.waitForRes = true;
            // Calling the 'updatetableData' Apex method to update the table data
            updatetableData({ jsonData: JSON.stringify(this.btnConfirmdata), contId: recId })
                .then(result => {
                    if (this.tableAccountFieldData.behavioralExpectations == false && this.tableAccountFieldData.consent == false) {
                        this.isComplete = true;
                        console.log('--this.isComplete--' + this.isComplete);
                    }
                    // Updating the 'confirmdetails' property for the corresponding record in 'conData'
                    const foundItem = this.conData.find(item => item.memId == this.attMemId);
                    //this.getAllowUpdate();
                    if (foundItem) {
                        if (this.allowUpdates) {
                            foundItem.confirmdetails = true;
                        } else {
                            foundItem.confirmdetails = false;
                        }
                        foundItem.attend = true;
                        // this.dispatchEvent(new RefreshEvent());
                        familyEventdetails({ campId: this.campaignId, recUserId: this.storeSessionUserId })
                            .then(result => {
                                console.log('line 970--> ' + result);
                                this.eventDetail = result;
                                this.dispatchEvent(new RefreshEvent());
                            })
                            .catch(error => {
                                console.log('---FoundItemError===' + JSON.stringify(error));
                            })
                    }
                    // Resetting the 'waitForRes' flag and triggering a success alert
                    this.waitForRes = false;
                    this.isModalOpen = false;
                    this.editBtncheck = false;
                    this.keyIndex = 0;
                    this.keyIndexdiet = 0;
                    this.handleAlertConfirmClick('Your information has been updated successfully.');
                })
                .catch(error => {
                    this.waitForRes = false;
                    this.isModalOpen = false;
                    this.editBtncheck = false;
                    console.log('Error7=>' + JSON.stringify(error));
                })
        }
    }
    // Function to handle displaying a success alert
    async handleAlertSuccessClick(msg) {
        // Opening a success alert with the specified message
        await LightningAlert.open({
            message: msg,
            theme: 'success',
            variant: 'headerless', // this is the header text
        });
    }
    addButtonVisible = false;
    // Function to add a new row to the in special need requirements
    addRow() {
        this.addingRow = true;
        // Increment 'keyIndex' to generate a unique identifier for the new row
        ++this.keyIndex;
        // Create a new item with default values
        var newItem = { id: this.keyIndex, specNeedDescription: '', specNeedComment: '' };
        if (newItem) {
            this.addButtonVisible = false;
            this.hideSpecialNeedFields = false;
        }
        // Push the new item to the 'speNeedList'
        this.btnConfirmdata.speNeedList.push(newItem);
    }
    // Function to remove a row from special need requirements
    removeRow(event) {
        // Retrieve the unique identifier from the event's accessKey
        let id = event.target.accessKey;
        // Find the index of the item in 'speNeedList' with the matching id
        let itemIndex = this.btnConfirmdata.speNeedList.findIndex(item => item.id == id);
        // If the item is found in 'speNeedList', remove it
        if (itemIndex != -1) {
            this.btnConfirmdata.speNeedList.splice(itemIndex, 1);
        }
        if (itemIndex <= 0) {
            this.addButtonVisible = true;
        }
        // If the id length is greater than 10, add the id to 'speNeedDelete'
        if (id.length > 10) {
            this.btnConfirmdata.speNeedDelete.push({ id: id });
        }
    }
    addButtonVisibleSp = false;
    // Function to add a new row in dietary requirement
    addRowDiet() {
        // Increment 'keyIndex' to generate a unique identifier for the new row
        ++this.keyIndexdiet;
        // Create a new item with default values
        var newItemDiet = { id: this.keyIndexdiet, dietDescription: '', dietComment: '' };
        if (newItemDiet) {
            this.addButtonVisibleSp = false;
            this.hideDietFields = false;
        }
        // Push the new item to the 'speNeedList'
        this.btnConfirmdata.dietList.push(newItemDiet);
    }
    // Function to remove a row from the dietary requirement
    removeRowDiet(event) {
        // Retrieve the unique identifier from the event's accessKey
        let id = event.target.accessKey;
        // Find the index of the item in 'dietList' with the matching id
        let itemIndex = this.btnConfirmdata.dietList.findIndex(item => item.id == id);
        // If the item is found in 'speNeedList', remove it
        if (itemIndex != -1) {
            this.btnConfirmdata.dietList.splice(itemIndex, 1);
        }
        if (itemIndex <= 0) {
            this.addButtonVisibleSp = true;
        }
        // If the id length is greater than 10, add the id to 'speNeedDelete'
        if (id.length > 10) {
            this.btnConfirmdata.speNeedDelete.push({ id: id });
        }
    }
    // Function to display a success alert
    async handleAlertClick(msg) {
        await LightningAlert.open({
            message: 'Status updated ' + msg + ' sucessfully.',
            //message: 'Your information has been updated successfully.',
            theme: 'success', // a red theme intended for error states
            label: 'Update Status', // this is the header text
        });

    }
    // Function to display a success alert
    async handleAlertClick2() {
        await LightningAlert.open({
            message: 'Status updated to Cancelled  sucessfully.',
            // message: 'Your information has been updated successfully.',
            theme: 'success', // a red theme intended for error states
            label: 'Update Status', // this is the header text
        });
        let openEvent = this.template.querySelector('c-family-main-page');
        // Invoke the 'openEvent' method on the component to trigger a specific event
        openEvent.openEvent('event');
    }

    // Function to display a alert message on click confirm button 
    async handleAlertConfirmClick(msg) {
        await LightningAlert.open({
            // message: 'Status updated ' + msg + ' sucessfully.',
            message: msg,
            theme: 'success', // a red theme intended for error states
            label: 'Update Status', // this is the header text
        });
    }
    picktransportLocaPickUp = [];
    picktransportLocatHome = [];
    attMemId;
    // Function to handle confirming the details
    confirmHandle(event) {
        const recId = event.target.dataset.id;
        console.log('recId 1041---> ' + recId);
        const memId = event.target.dataset.memid;
        console.log('memId 1043---> ' + memId);
        this.attMemId = memId;
        getConfirmBtnData({ contId: recId, memId: memId })
            .then(result => {
                //  this.data
                console.log('Line 1048-->' + JSON.stringify(result));
                let confirmBtndata = result;
                console.log('Line 1050-->' + JSON.stringify(result));
                // Assigning retrieved data to 'btnConfirmdata' properties
                this.btnConfirmdata.shirtSize = result.shirtSize;
                this.btnConfirmdata.swimmingAbility = result.swimmingAbility;
                this.btnConfirmdata.memberId = memId;
                if (result.dietList == undefined) {
                    this.btnConfirmdata.dietList = this.dietForCon;
                    this.hideDietFields = true;
                    this.addButtonVisibleSp = true;
                }
                else {
                    this.btnConfirmdata.dietList = result.dietList;
                }
                if (result.speNeedList == undefined) {
                    this.btnConfirmdata.speNeedList = this.specialFOrCon;
                    this.hideSpecialNeedFields = true;
                    this.addButtonVisible = true;
                }
                else {
                    this.btnConfirmdata.speNeedList = result.speNeedList;
                }
                this.btnConfirmdata.transportDropOffRequired = result.transportDropOffRequired;
                this.btnConfirmdata.transportPickUpRequired = result.transportPickUpRequired;
                this.eventtransportAccOrNot = result.eventtransportAccOrNot;
                this.homeTransportAcceptOrNot = result.homeTransportAcceptOrNot;
                this.btnConfirmdata.specialCelebration = result.specialCelebration;
                this.btnConfirmdata.id = recId;
                this.btnConfirmdata.hideLocationField = result.hideLocationField;
                this.btnConfirmdata.AC_Additional_Support_Routines__c = result.AC_Additional_Support_Routines__c || '';
                this.btnConfirmdata.AC_Additional_Support_Other__c = result.AC_Additional_Support_Other__c || '';
                this.btnConfirmdata.AC_Behaviours_Requiring_Support__c = result.AC_Behaviours_Requiring_Support__c || '';
                this.btnConfirmdata.AC_Behavioural_Support_Other__c = result.AC_Behavioural_Support_Other__c || '';
                this.btnConfirmdata.medicalComments = result.medicalComments;
                this.btnConfirmdata.medicationAndVitaminsOptionsvalue = result.medicationAndVitaminsOptionsvalue;
                console.log('--this.btnConfirmdata.medicationAndVitaminsOptionsvalue line 1236--' + this.btnConfirmdata.medicationAndVitaminsOptionsvalue);
                if (this.btnConfirmdata.medicationAndVitaminsOptionsvalue == 'Webster Pack or Signed Management Plan') {
                    this.optionOneSelected = true;
                    this.optionTwoSelected = false;
                }
                else {
                    this.optionOneSelected = false;
                    this.optionTwoSelected = true;
                }

                if (this.btnConfirmdata.medicationAndVitaminsOptionsvalue == undefined || this.btnConfirmdata.medicationAndVitaminsOptionsvalue == '') {
                    this.optionOneSelected = false;
                    this.optionTwoSelected = false;
                }
                this.btnConfirmdata.id = recId;
                this.btnConfirmdata.hideLocationField = result.hideLocationField;
                // this.btnConfirmdata.lastChemoDoseDate = result.lastChemoDoseDate;
                this.btnConfirmdata.OTCStandard = result.OTCStandard;
                console.log('--this.btnConfirmdata.OTCStandard Line 1131--' + this.btnConfirmdata.OTCStandard);
                // this.btnConfirmdata.OTCComments = result.OTCComments;
                this.btnConfirmdata.childImmunisationScheduleCurrent = result.childImmunisationScheduleCurrent;
                this.btnConfirmdata.currentlyonTreatment = result.currentlyonTreatment;
                if (this.btnConfirmdata.currentlyonTreatment == 'Yes') {
                    this.isCurrentlyOnTreatmentYes == true;
                }
                this.btnConfirmdata.MedicationandVitamins = result.MedicationandVitamins;
                this.btnConfirmdata.hasCentralLine = result.hasCentralLine;
                this.btnConfirmdata.hasPortacath = result.hasPortacath;
                this.btnConfirmdata.requiresMedicationOrVitamins = result.requiresMedicationOrVitamins;
                if (this.btnConfirmdata.requiresMedicationOrVitamins == 'Yes') {
                    this.isRequiresMedicationOrVitaminsYes = true;
                }

            })
            .catch(error => {
                console.log('Error8=>' + JSON.stringify(error));
            })


        transportLocationHome({ camId: this.campaignId })
            .then(result => {
                if (result != undefined && result != '') {
                    result.forEach(item => {
                        const option = {
                            label: item,
                            value: item
                        }
                        this.picktransportLocatHome.push(option);
                    });
                }

            })
            .catch(error => {
                //(error);
            })

        transportLocationPic({ camId: this.campaignId })
            .then(result => {
                if (result != undefined && result != '') {
                    result.forEach(item => {
                        const option = {
                            label: item,
                            value: item
                        }
                        this.picktransportLocaPickUp.push(option);
                    });
                }
            })
            .catch(error => {
                //(error);
            })

        this.isModalOpen = true;

    }
    getAllowUpdate() {
        // Get the current URL
        let currentUrl = new URL(window.location.href);

        // Get the search parameters from the URL
        let searchParams = new URLSearchParams(currentUrl.search);

        // Check if 'allow_updates' is set to 'yes'
        this.allowUpdates = searchParams.get('allow_updates') === 'yes';
    }

    openchild1 = false;
    openchild2 = false;
    isOTCStandardNo = false;
    isCurrentlyOnTreatmentYes = false;
    isRequiresMedicationOrVitaminsYes = false;
    requiresMedicationOrVitaminsError = false;
    hasPortacathError = false;
    hasCentralLineError = false;
    lastChemoDoseDateError = false;
    currentlyonTreatmentError = false;
    OTCStandardError = false;
    // requiredmedicalCommentsError = false;
    childImmunisationScheduleCurrentError = false

    child1handleChange(event) {
        if (event.target.value) {
            this.openchild1 = true;
            // this.btnConfirmdata.eventtransportAccOrNot = event.target.value;
            this.btnConfirmdata.transportPickUpRequired = event.target.value;
        }
        else {
            this.openchild1 = false;
            // this.btnConfirmdata.eventtransportAccOrNot = event.target.value;
            this.btnConfirmdata.transportPickUpRequired = event.target.value;
        }
    }

    handleimmunisations(event) {
        this.btnConfirmdata.childImmunisationScheduleCurrent = event.target.value;

        if (this.isAgeCamp) {
            if (this.btnConfirmdata.childImmunisationScheduleCurrent === 'Yes' || this.btnConfirmdata.childImmunisationScheduleCurrent === 'No') {
                this.childImmunisationScheduleCurrentError = false;
            } else if (this.btnConfirmdata.currentlyonTreatment === '' || this.btnConfirmdata.currentlyonTreatment === undefined) {
                this.childImmunisationScheduleCurrentError = true;
            }
        }

    }

    handleOTCStandardChange(event) {
        this.btnConfirmdata.OTCStandard = event.target.value;
        if (this.isAgeCamp) {
            if (this.btnConfirmdata.OTCStandard === 'Yes' || this.btnConfirmdata.OTCStandard === 'No') {
                this.OTCStandardError = false;
            } else if (this.btnConfirmdata.OTCStandard === '' || this.btnConfirmdata.OTCStandard === undefined) {
                this.OTCStandardError = true;
            }
        }


    }

    handleCurrentlyOnTreatmentChange(event) {
        this.btnConfirmdata.currentlyonTreatment = event.target.value;
        console.log('1288 this.btnConfirmdata.currentlyonTreatment', this.btnConfirmdata.currentlyonTreatment);
        if (this.btnConfirmdata.currentlyonTreatment == 'Yes') {
            this.isCurrentlyOnTreatmentYes = true;

        }
        else {
            this.btnConfirmdata.hasCentralLine = '';
            this.btnConfirmdata.hasPortacath = '';
            this.isCurrentlyOnTreatmentYes = false;
            this.hasCentralLineError = false;
            console.log('-- this.hasCentralLineError lIne 1317--' + this.hasCentralLineError);
            this.hasPortacathError = false;
            console.log('-- this.hasPortacathError lIne 1317--' + this.hasPortacathError);
        }
        if (this.isAgeCamp) {
            if (this.btnConfirmdata.currentlyonTreatment === 'Yes' || this.btnConfirmdata.currentlyonTreatment === 'No') {
                this.currentlyonTreatmentError = false;
            } else if (this.btnConfirmdata.currentlyonTreatment === '' || this.btnConfirmdata.currentlyonTreatment === undefined) {
                this.currentlyonTreatmentError = true;
            }
        }
    }

    // handleLastDoseOfChemoDateChange(event) {
    //     this.btnConfirmdata.lastChemoDoseDate = event.target.value;
    //     if (this.btnConfirmdata.lastChemoDoseDate != 'Yes' || this.btnConfirmdata.lastChemoDoseDate != 'No') {
    //         this.lastChemoDoseDateError = true;
    //         console.log('Line 1261 this.lastChemoDoseDateError---' + this.lastChemoDoseDateError);
    //     }
    //     else{
    //         this.lastChemoDoseDateError = false;
    //         console.log('Line 1265 this.lastChemoDoseDateError ---' + this.lastChemoDoseDateError);
    //     }
    // }

    handleHasCentralLineChange(event) {
        this.btnConfirmdata.hasCentralLine = event.target.value;
        if (this.isAgeCamp) {
            if (this.btnConfirmdata.hasCentralLine === 'Yes' || this.btnConfirmdata.hasCentralLine === 'No') {
                this.hasCentralLineError = false;
            } else if (this.btnConfirmdata.hasCentralLine === undefined || this.btnConfirmdata.hasCentralLine === '') {
                this.hasCentralLineError = true;
            }
        }
    }

    handleHasPortacathChange(event) {
        this.btnConfirmdata.hasPortacath = event.target.value;
        if (this.isAgeCamp) {
            if (this.btnConfirmdata.hasPortacath === 'Yes' || this.btnConfirmdata.hasPortacath === 'No') {
                this.hasPortacathError = false;
            } else if (this.btnConfirmdata.hasPortacath === undefined || this.btnConfirmdata.hasPortacath === '') {
                this.hasPortacathError = true;
            }
        }

    }

    handleRequiresMedicationOrVitaminsChange(event) {
        this.btnConfirmdata.requiresMedicationOrVitamins = event.target.value;
        console.log('1338 this.btnConfirmdata.requiresMedicationOrVitamins', this.btnConfirmdata.requiresMedicationOrVitamins);

        if (this.isAgeCamp) {
            if (this.btnConfirmdata.requiresMedicationOrVitamins == 'Yes') {
                this.isRequiresMedicationOrVitaminsYes = true;
            }
            else {
                this.isRequiresMedicationOrVitaminsYes = false;
            }

            if (this.btnConfirmdata.requiresMedicationOrVitamins === 'Yes' || this.btnConfirmdata.requiresMedicationOrVitamins === 'No') {
                this.requiresMedicationOrVitaminsError = false;
            } else if (this.btnConfirmdata.requiresMedicationOrVitamins === '' || this.btnConfirmdata.requiresMedicationOrVitamins === undefined) {
                this.requiresMedicationOrVitaminsError = true;
            }
        }

    }

    @track optionOneSelected = false;
    @track optionTwoSelected = false;

    handleMedicalCheckbox(event) {
        const value = event.target.value;
        console.log('--value line 1342--' + value);
        this.btnConfirmdata.medicationAndVitaminsOptionsvalue = value;
        console.log('medicationAndVitaminsOptionsvalue line 1344-->' + this.btnConfirmdata.medicationAndVitaminsOptionsvalue);

        // Update the state based on the value
        if (value === 'Webster Pack or Signed Management Plan') {
            console.log('thisoptionOneSelected line 1432---', value);
            this.optionOneSelected = !this.optionOneSelected;
            this.optionTwoSelected = false;

        } else if (value === 'Original Packaging') {
            console.log('thisoptionOneSelected line 1437---', value);
            this.optionTwoSelected = !this.optionTwoSelected;
            this.optionOneSelected = false;
        }
        if (this.isAgeCamp) {


            if (this.btnConfirmdata.medicationAndVitaminsOptionsvalue === undefined || this.btnConfirmdata.medicationAndVitaminsOptionsvalue == '') {
                this.checkBoxValidation = true;
                console.log('No checkbox is selected');
                // return; // Exit the function if no checkbox is selected
            }
            else {
                this.checkBoxValidation = false;
            }
        }
    }


    handleMedicationAndVitaminsChange(event) {
        this.btnConfirmdata.medicationAndVitamins = event.target.value;
    }

    @wire(getPicklistValues, {
        recordTypeId: '01228000000RBx8AAG',
        fieldApiName: camp_Locations
    })
    picklistValueCampLocation({ error, data }) {
        if (data) {
            // Map the data values to an array of options
            this.campOptions = data.values.map(option => {
                return {
                    label: option.label,
                    value: option.value
                };
            });
        }

        // If there is an error
        else if (error) {
        }
    }

    @wire(getPicklistValues, {
        recordTypeId: '01228000000RBwsAAG',
        fieldApiName: home_Locations
    })
    picklistValueHomeLocation({ error, data }) {
        if (data) {
            // Map the data values to an array of options
            this.homeOptions = data.values.map(option => {
                return {
                    label: option.label,
                    value: option.value
                };
            });
        }

        // If there is an error
        else if (error) {
        }
    }


    handleChangePicked(event) {
        this.btnConfirmdata.eventtransportAccOrNot = event.target.value;
    }

    handleChangeDrop(event) {
        this.btnConfirmdata.homeTransportAcceptOrNot = event.target.value;
    }
    child2handleChange(event) {
        if (event.target.value) {
            this.openchild2 = true;
            //this.btnConfirmdata.homeTransportAcceptOrNot = event.target.value;
            this.btnConfirmdata.transportDropOffRequired = event.target.value;
        }
        else {
            this.openchild2 = false;
            //this.btnConfirmdata.homeTransportAcceptOrNot = event.target.value;
            this.btnConfirmdata.transportDropOffRequired = event.target.value;
        }
    }

    handleSpecial(event) {
        this.btnConfirmdata.specialCelebration = event.target.value;
    }

    handleComments(event) {
        this.btnConfirmdata.medicalComments = event.target.value;
        console.log('Line 1524--> ' + this.btnConfirmdata.medicalComments);
        // if (this.btnConfirmdata.medicalComments == undefined || this.btnConfirmdata.medicalComments =='') {
        //     console.log('Line 1525--> '+ this.btnConfirmdata.medicalComments);

        //      console.log('this.btnConfirmdata.medicalComments---'+this.btnConfirmdata.medicalComments);
        //     console.log('inside if==> '+ typeof this.requiredmedicalCommentsError);
        //     this.requiredmedicalCommentsError = true;
        // } else {
        //     this.requiredmedicalCommentsError = false;
        // }
    }
    openSharing = false;

    //Handle changes in input values.
    changeDeatilsHandler(event) {
        switch (event.target.name) {
            case 'mediaTakePhoto':
                // this.Family_Member_On_Treatment__c.mediaTakePhoto = event.target.checked;
                // this.openSharing = event.target.checked;
                this.tableAccountFieldData.mediaTakePhoto = event.target.checked;
                break;
            case 'mediaparticipant':
                this.tableAccountFieldData.mediaparticipant = event.target.checked;
                break;
            case 'mediaSharingPhoto':
                this.tableAccountFieldData.mediaSharingPhoto = event.target.checked;
            case 'name':
                this.tableAccountFieldData.emergency_Contact = event.target.value;
                break;
            case 'phone':
                this.tableAccountFieldData.emergency_Contact_Phone = event.target.value;
                break;
            case 'mobile':
                this.tableAccountFieldData.emergency_Contact_Mobile = event.target.value;
                break;
            case 'relationship':
                this.tableAccountFieldData.emergency_Contact_Relationship = event.target.value;
                break;
            case 'medical':
                this.tableAccountFieldData.family_Member_On_Treatment = event.target.checked;
                break;
            case 'consent':
                if (event.target.checked == true) {
                    this.tableAccountFieldData.consent = false;
                }
                this.tableAccountFieldData.consent = event.target.checked;
                this.conData.forEach(item => {
                    if (item.confirmdetails == true && this.tableAccountFieldData.consent == true && this.tableAccountFieldData.behavioralExpectations == true) {
                        this.isComplete = false;
                    }
                });
                break;
            case 'behavioralExpectations':
                if (event.target.checked == true) {
                    this.tableAccountFieldData.behavioralExpectations = false;
                }
                this.tableAccountFieldData.behavioralExpectations = event.target.checked;
                this.conData.forEach(item => {
                    if (item.confirmdetails == true && this.tableAccountFieldData.consent == true && this.tableAccountFieldData.behavioralExpectations == true) {
                        this.isComplete = false;
                    }
                });
        }
    }

    customModalOpen = false;
    customQue = false;
    showPickList = false;
    cancelHandle(event) {
        this.familyAttId = event.target.dataset.id;
        this.callHandle = 'Cancel';
        console.log('this.dataget ' + this.callHandle);
        this.title = this.callHandle + " Event Invitation";
        console.log('this.title: ' + this.title);

        this.customModalOpen = true;
        this.customQue = true;

        this.customModalValidation = false;
        this.showPickList = false;
    }

    closeModal() {
        // to close modal set isModalOpen tarck value as false
        this.isModalOpen = false;
        this.customModalOpen = false;

    }

    modalInputvalue;
    handleModalInput(event) {
        this.modalInputvalue = event.target.value;
        if (this.modalInputvalue != undefined && this.modalInputvalue != '') {
            this.customModalValidation = false;
        }
    }
    cancelReasPicValue;
    handleModalInputValue(event) {
        const selectmodalInputpisclistValue = event.target.value;
        this.cancelReasPicValue = event.target.value;
        console.log(' selectmodalInputpisclistValue-----' + selectmodalInputpisclistValue);
        console.log(' PickListValue------' + this.cancelReasPicValue);
    }

    customModalValidation = false;
    cancelTrue = true;

    handleModalOk(event) {
        // console.log("=========>1");

        const dataget = event.target.dataset.id;

        // console.log("=========>2" + dataget);
        if ((this.modalInputvalue != undefined && this.modalInputvalue != '') || this.customQue == false) {
            // console.log("=========>3 inside if");
            this.customModalOpen = false;
            this.waitForRes = true;
            // console.log('--1217 - --' + this.familyAttId);
            if (!this.customQue) {
                this.handleDeclined();
                // console.log("=========>4 inside if");
            }
            else {
                updateStatus({ famiAttId: this.familyAttId, status: 'Cancelled', cancelReason: this.modalInputvalue, cancelResasonPicklist: this.cancelReasPicValue })
                    .then(result => {
                        console.log('result---->' + JSON.stringify(result));
                        // if (dataget == 'Declined') {
                        if (dataget == 'Cancel') {
                            // console.log('check cancelled 1244====>');
                            this.waitForRes = false;
                            this.customModalOpen = false;
                            this.handleAlertClick2();
                            this.callEventWithId();



                        }
                        else {
                            // console.log('check cancelled 1254====>');
                            this.waitForRes = false;
                            this.customModalOpen = false;
                            this.handleAlertClick2();
                            this.callEventWithId();
                            this.eventDetailsHandle();
                            this.cancelTrue = false;
                        }
                    })
                    .catch(error => {
                        this.waitForRes = false;
                        this.customModalOpen = false;
                        console.log('error 1260=> ' + JSON.stringify(error));
                        console.log('error 12601=> ' + JSON.stringify(error.stack));
                        console.log('error 12602=> ' + error.message);
                    })
            }
        }
        else {
            //('Check here Ok button-')          
            this.customModalValidation = true;

        }

    }
    showChildComponent = false; // State to control visibility of the child component

    // Handler for "Request to attend this event" button click
    handleRequestClick() {
        this.showChildComponent = true; // Show the child component
        this.fetchOptionsforTiming();
        this.fetchPicklistValuesforSupport();
        this.getPicklistValuesfromFieldname('AC_Behaviours_Requiring_Support__c');
        this.getPicklistValuesfromFieldname('Transport_Pick_Up_Location__c');
        this.getPicklistValuesfromFieldname('Transport_Drop_Off_Location__c');
        this.getPicklistValuesfromFieldname('Medication_and_Vitamins__c');
        this.fetchEmergencyContact();
        this.currentStep = 0;
    }
    @track currentStep = 0;
    @track selectedFamilyMembers = [];

    get stepClass0() {
        return this.currentStep === 0 ? 'step current' :
            this.currentStep > 0 ? 'step completed' : 'step';
    }
    get stepClass1() {
        return this.currentStep === 1 ? 'step current' :
            this.currentStep > 1 ? 'step completed' : 'step';
    }
    get stepClass2() {
        return this.currentStep === 2 ? 'step current' :
            this.currentStep > 2 ? 'step completed' : 'step';
    }
    get stepClass3() {
        return this.currentStep === 3 ? 'step current' :
            this.currentStep > 3 ? 'step completed' : 'step';
    }
    get stepClass4() {
        return this.currentStep === 4 ? 'step current' :
            this.currentStep > 4 ? 'step completed' : 'step';
    }
    get stepClass5() {
        return this.currentStep === 5 ? 'step current' :
            this.currentStep > 5 ? 'step completed' : 'step';
    }
    get stepClass6() {
        return this.currentStep === 6 ? 'step current' :
            this.currentStep > 6 ? 'step completed' : 'step';
    }

    // ✅ Display logic for each step
    get showStep1() {
        return this.currentStep === 0;
    }

    get showStep2() {
        return this.currentStep === 1;
    }

    get showStep3() {
        return this.currentStep === 2;
    }
    get showStep4() {
        return this.currentStep === 3;
    }
    get showStep5() {
        return this.currentStep === 4;
    }
    get showStep6() {
        return this.currentStep === 5;
    }
    get showStep7() {
        return this.currentStep === 6;
    }
    // ✅ Navigation between steps
    goToStep1() {
        this.currentStep = 0;
    }
    goToStep2() {
        this.currentStep = 1;
    }
    goToStep3() {
        this.currentStep = 2;

    }
    goToStep4() { this.currentStep = 3; }
    goToStep5() { this.currentStep = 4; }
    goToStep6() { this.currentStep = 5; }
    goToStep7() { this.currentStep = 6; }

    selectedConLength = 0;
    @track selectedContacts = []; // store the selected contacts
    isdisabled = true;
    // Function to handle changes in the diet combo box values
    async handleCheckboxChange(event) {
        let contactId = event.target.id.trim();  // Trim any unwanted characters, especially '-24'
        const isChecked = event.target.checked;  // Whether the checkbox is checked or not
        console.log('Checkbox ' + contactId + ': ' + isChecked);
        // Ensure the contactId does not have unwanted parts like '-24'
        if (contactId.endsWith("-24")) {
            contactId = contactId.replace("-24", "");  // Trim '-24' if it's mistakenly added
        }        // Check if familyData.contactList has data
        if (!this.familyData.contactList || this.familyData.contactList.length === 0) {
            console.error('No contacts available!'); return;
        }
        console.log('0----0- > ' + JSON.stringify(this.familyData.contactList));
        // Update the selected state of the contact in the contactList
        // this.familyData.contactList.forEach( async member => {
        for (let member of this.familyData.contactList) {
            if (member.Id === contactId) {
                // const versionId =member.ContentDocumentLinks.records[0].ContentDocument.LatestPublishedVersionId;
                const versionId = member?.ContentDocumentLinks?.records?.[0]?.ContentDocument?.LatestPublishedVersionId || null;
                const url = `https://campquality--amitdev1.sandbox.file.force.com/sfc/servlet.shepherd/version/renditionDownload?rendition=THUMB720BY480&versionId=${versionId}`;
                //  const url = `https://campquality--amitdev1.sandbox.file.force.com/sfc/servlet.shepherd/version/renditionDownload?rendition=THUMB720BY480&versionId=${member.imageVersionId}`;
                member.imageUrl = url;
                member.selected = isChecked;
                member.Swimming_Ability__c = member.Swimming_Ability__c; // Update only the 'selected' state of the member based on checkbox
                member.showsupportvalues = false;
                member.videoPublicSharing = this.familyData.videoPublicSharing;
                member.videoCampSharing = this.familyData.videoCampSharing;
                if (isChecked) {
                    try {
                        console.log('inside try!');
                        member.specialneeds = await this.specialandDietneeds(contactId);
                    } catch (error) {
                        console.log('at this point it failed!', error);
                    }
                    const speList = member.specialneeds?.speNeedList || [];
                    const dietList = member.specialneeds?.dietList || [];
                    member.hasspecialneedsyes = speList.length > 0;
                    member.hasspecialneedsno = speList.length === 0;
                    member.hasdietneedsyes = dietList.length > 0;
                    member.hasdietneedsno = dietList.length === 0;
                    member.needList = speList;
                    member.dietList = dietList;
                } else {
                    console.log('-Else?');
                    member.specialneeds = undefined; // clear when unchecked
                }
                // member.specialneeds= this.specialandDietneeds(contactId);
            }
        }
        const selectedContactIds = this.familyData.contactList.filter(
            member => member.selected).map(
                member => member.Id
            );
        this.selectedConLength = selectedContactIds.length;
        console.log('kitne aye?-', JSON.stringify(selectedContactIds).length);
        //disable next button
        if (selectedContactIds.length === 0) {
            this.isdisabled = true;
        }
        else {
            this.isdisabled = false;
            console.log('huh?'); this.fetchAttendance(selectedContactIds);
        }
        console.log('Updated family data == ', JSON.stringify(this.familyData.contactList));
        // Clear the selectedContacts array before filtering
        this.selectedContacts = this.familyData.contactList.filter(member => member.selected);
        // Log the selected contacts after filtering
        console.log('Selected contacts after filtering: ', JSON.stringify(this.selectedContacts));
    }
    get shownextbtncss() {
        return this.selectedConLength > 0
            ? 'next-button enable-next-button'
            : 'next-button disable-next-button';
    }
    // ✅ Exit button resets form to step 1
    handleExit() {
        this.showChildComponent = false;
    }
    @track selectedFoodAllergy = '';

    get isYesCheckedFood() {
        return this.selectedFoodAllergy === 'yes';
    }

    get isNoCheckedFood() {
        return this.selectedFoodAllergy === 'no';
    }

    handleRadioChangeFood(event) {
        const memberId = event.currentTarget.dataset.memberId;
        const value = event.target.value;
        let check, uncheck;
        if (value === 'yes') {
            check = true; uncheck = false;
        }
        else {
            check = false; uncheck = true;
        }
        this.selectedContacts = this.selectedContacts.map(c =>
            c.Id === memberId ? { ...c, hasdietneedsyes: check, hasdietneedsno: uncheck } : c
        );
    }

    // Group 2: Non-Food Allergy
    @track selectedNonFoodAllergy = '';

    get isYesCheckedNonFood() {
        return this.selectedNonFoodAllergy === 'yes';
    }

    get isNoCheckedNonFood() {
        return this.selectedNonFoodAllergy === 'no';
    }

    handleRadioChangeNonFood(event) {
        // this.selectedNonFoodAllergy = event.target.value;
        const value = event.target.value;
        let check, notcheck;
        if (value === 'yes') {
            check = true; notcheck = false;
        } else {
            notcheck = true; check = false;
        }
        const memberId = event.target.dataset.memberId;
        console.log('--> ', memberId);
        this.selectedContacts = this.selectedContacts.map(
            c => c.Id === memberId ? { ...c, hasspecialneedsyes: check, hasspecialneedsno: notcheck } : c
        );
    }

    get additionalSupportRoutinesArr() {
        const v = this.btnConfirmdata.AC_Additional_Support_Routines__c;
        return v ? v.split(';').map(s => s.trim()).filter(Boolean) : [];
    }
    setAdditionalSupportRoutines(arr) {
        this.btnConfirmdata.AC_Additional_Support_Routines__c = (arr || []).join(';');
    }
    mealTimeChecked = false;
    bedtimeChecked = false;
    hygieneChecked = false;
    activityChecked = false;
    otherRoutineChecked = false;

    processAdditionalSupportRoutines(selectedValues) {
        // selectedValues is a string from Apex like 'mealTime;bedtime'
        const values = selectedValues ? selectedValues.split(';') : [];

        this.mealTimeChecked = values.includes('mealTime');
        this.bedtimeChecked = values.includes('bedtime');
        this.hygieneChecked = values.includes('hygiene');
        this.activityChecked = values.includes('activity');
        this.otherRoutineChecked = values.includes('other');
    }
    showBehaviourOther = false;

    processBehavioursRequiringSupport(selectedValues) {
        // selectedValues is something like 'triggers;anxiety;other'
        const arr = selectedValues ? selectedValues.split(';') : [];
        this.behavioursRequiringSupportArr = arr;
        this.showBehaviourOther = arr.includes('other');
    }

    get behavioursRequiringSupportArr() {
        const v = this.btnConfirmdata.AC_Behaviours_Requiring_Support__c;
        return v ? v.split(';').map(s => s.trim()).filter(Boolean) : [];
    }
    setBehavioursRequiringSupport(arr) {
        this.btnConfirmdata.AC_Behaviours_Requiring_Support__c = (arr || []).join(';');
    }
    // Group 3: Behaviour Support
    @track selectedBehaviorSupport = '';

    get isYesCheckedBehavior() {
        return this.selectedBehaviorSupport === 'yes';
    }
    get isNoCheckedBehavior() {
        return this.selectedBehaviorSupport === 'no';
    }
    // Handles radio button change (questions)
    handleRadioChangeBehavior(event) {
        const value = event.target.value;
        let check, notcheck;
        if (value === 'yes') {
            check = true;
            notcheck = false;
        } else {
            check = false;
            notcheck = true;
        }
        // this.selectedBehaviorSupport = event.target.value;
        const memberId = event.target.dataset.memberId;
        console.log('---> handle-radiochange ', event.target.dataset.memberId);
        this.selectedContacts = this.selectedContacts.map(c =>
            c.Id === memberId ? { ...c, isAdditionalSupportYes: check, isAdditionalSupportNo: notcheck } : c
        );
        // this.setprefilledValue(memberId);
        console.log('---> selected con values-> ' + JSON.stringify(this.selectedContacts));
    }
    setprefilledValue(memberId) {
        const additionalsupport = this.template.querySelectorAll(`input[type="checkbox"].supportvals[data-member-id="${memberId}"]`);
        if (!additionalsupport) { console.log('uh on!'); return; }
        const existingcontact = this.selectedContacts.find(c => c.Id === memberId);
        const val = existingcontact.AC_Additional_Support_Routines__c;
        console.log('-> ', val);
        for (const cb of additionalsupport) {
            cb.checked = cb.value === val;
        }
    }
    handleSupportValue(event) {
        const value = event.target.value;
        console.log('memberId:', event.currentTarget.dataset.memberId);
        const memberId = event.currentTarget.dataset.memberId;
        const checkboxes = this.template.querySelectorAll(
            `input[type="checkbox"].supportvals[data-member-id="${memberId}"]`
        );
        // checkboxes.forEach(cb => {
        //     if (cb !== event.target) {
        //         cb.checked = false;
        //     }
        // });
        this.selectedContacts = this.selectedContacts.map(c => c.Id === memberId ?
            { ...c, AC_Additional_Support_Routines__c: value } : c)
    }
    handlebehaviourvalue(event) {
        const value = event.target.value;
        console.log('memberId:', event.currentTarget.dataset.memberId);
        const memberId = event.currentTarget.dataset.memberId;
        // const checkboxes = this.template.querySelectorAll(
        //     `input[type="checkbox"].behaviourvals[data-member-id="${memberId}"]`
        // );
        // checkboxes.forEach(cb => {
        //     if (cb !== event.target) {
        //         cb.checked = false;
        //     }
        // });
        this.selectedContacts = this.selectedContacts.map(c => c.Id === memberId ?
            { ...c, AC_Behaviours_Requiring_Support__c: value } : c
        );
    }
    // Group 4: Identity (original)
    @track selectedIdentity = '';

    get isYesCheckedIdentity() {
        return this.selectedIdentity === 'yes';
    }

    get isNoCheckedIdentity() {
        return this.selectedIdentity === 'no';
    }

    handleBehaviorNeedsYesNo(event) {
        const value = event.target.value;
        let check, notcheck;
        if (value === 'yes') {
            check = true; notcheck = false;
        } else {
            notcheck = true; check = false;
        }
        const memberId = event.target.dataset.memberId;
        console.log('--> ', memberId);
        this.selectedContacts = this.selectedContacts.map(
            c => c.Id === memberId ? { ...c, isBehaviourSupportYes: check, isBehaviourSupportNo: notcheck } : c
        );
        console.log('--> again* ', JSON.stringify(this.selectedContacts));
    }
    handleRadioChangeIdentity(event) {
        this.selectedIdentity = event.target.value;
        this.isYesCheckedIdentity = (value === 'yes');
        this.isNoCheckedIdentity = (value === 'no');

        // Optional: clear all checkboxes if "No" is selected
        if (this.isNoCheckedIdentity) {
            this.clearBehaviorSupportSelections();
        }
    }
    @track selectedHealth = '';
    @track selectedMed = '';
    @track selectedTreatment = '';
    @track selectedCentral = '';
    @track selectedPort = '';
    @track medicalTreatment = '';

    get isYesMedicalTreatment() { return this.medicalTreatment === 'yes'; }
    get isNoMedicalTreatment() { return this.medicalTreatment === 'no'; }
    handleRadioMedicalTreatment(event) { this.medicalTreatment = event.target.value; }

    get isYesCheckedHealth() { return this.selectedHealth === 'yes'; }
    get isNoCheckedHealth() { return this.selectedHealth === 'no'; }
    handleRadioChangeHealth(event) { this.selectedHealth = event.target.value; }

    get isYesCheckedMed() { return this.selectedMed === 'yes'; }
    get isNoCheckedMed() { return this.selectedMed === 'no'; }
    handleRadioChangeMed(event) {
        const value = event.target.value;
        let check, notcheck;
        if (value === 'yes') {
            check = true; notcheck = false;
        } else {
            notcheck = true; check = false;
        }
        const memberId = event.target.dataset.memberId;
        console.log('--> ', memberId);
        this.selectedContacts = this.selectedContacts.map(
            c => c.Id === memberId ? { ...c, isotcStandardYes: check, isotcStandardNo: notcheck } : c
        );
    }

    get isYesCheckedTreatment() { return this.selectedTreatment === 'yes'; }
    get isNoCheckedTreatment() { return this.selectedTreatment === 'no'; }
    handleRadioChangeTreatment(event) {
        const value = event.target.value;
        let check, notcheck;
        if (value === 'yes') {
            check = true; notcheck = false;
        } else {
            notcheck = true; check = false;
        }
        const memberId = event.target.dataset.memberId;
        console.log('--> ', memberId);
        this.selectedContacts = this.selectedContacts.map(
            c => c.Id === memberId ? { ...c, isCurrentTreatmentYes: check, isCurrentTreatmentNo: notcheck } : c
        );
    }

    get isYesCheckedCentral() { return this.selectedCentral === 'yes'; }
    get isNoCheckedCentral() { return this.selectedCentral === 'no'; }
    handleRadioChangeCentral(event) {
        const value = event.target.value;
        let check, notcheck;
        if (value === 'yes') {
            check = true; notcheck = false;
        } else {
            notcheck = true; check = false;
        }
        const memberId = event.target.dataset.memberId;
        console.log('--> ', memberId);
        this.selectedContacts = this.selectedContacts.map(
            c => c.Id === memberId ? { ...c, iscentralLineYes: check, iscentralLineNo: notcheck } : c
        );
    }

    get isYesCheckedPort() { return this.selectedPort === 'yes'; }
    get isNoCheckedPort() { return this.selectedPort === 'no'; }
    handleRadioChangePort(event) {
        const value = event.target.value;
        let check, notcheck;
        if (value === 'yes') {
            check = true; notcheck = false;
        } else {
            notcheck = true; check = false;
        }
        const memberId = event.target.dataset.memberId;
        console.log('--> ', memberId);
        this.selectedContacts = this.selectedContacts.map(
            c => c.Id === memberId ? { ...c, isprotacathYes: check, isprotacathNo: notcheck } : c
        );
    }
    @track selectedMeds = '';

    get isYesCheckedMeds() {
        return this.selectedMeds === 'yes';
    }

    get isNoCheckedMeds() {
        return this.selectedMeds === 'no';
    }

    handleRadioChangeMeds(event) {
        const value = event.target.value;
        let check, notcheck;
        if (value === 'yes') {
            check = true; notcheck = false;
        } else {
            notcheck = true; check = false;
        }
        const memberId = event.target.dataset.memberId;
        console.log('--> ', memberId);
        this.selectedContacts = this.selectedContacts.map(
            c => c.Id === memberId ? { ...c, isRequiresMedsYes: check, isRequiresMedsNo: notcheck } : c
        );
    }
    // Photo Permission 1
    @track photoPermission1 = '';
    get isYesPhoto1() {
        return this.photoPermission1 === 'yes';
    }
    get isNoPhoto1() {
        return this.photoPermission1 === 'no';
    }
    handlePhotoPermission1(event) {
        this.photoPermission1 = event.target.value;
    }

    // Photo Permission 2
    @track photoPermission2 = '';
    get isYesPhoto2() {
        return this.photoPermission2 === 'yes';
    }
    get isNoPhoto2() {
        return this.photoPermission2 === 'no';
    }
    handlePhotoPermission2(event) {
        this.photoPermission2 = event.target.value;
    }

    // Agree to code of conduct checkbox
    @track isYesAgreeToTerms = false;
    handleRadioAgreeToTerms(event) {
        this.agreedToCode = event.target.checked;
    }

    // Agree to family values checkbox
    @track agreedToFamilyValues = false;
    handleFamilyValuesChange(event) {
        this.agreedToFamilyValues = event.target.checked;
    }
    returnToEvents() {
        window.open('/familyportal/?page=event', '_self');
    }
    @track sessionOptions = [
        { label: '9:00 AM', value: '09:00 AM' },
        { label: '10:30 AM', value: '10:30 AM' },
        { label: '11:30 AM', value: '11:30 AM' },
        { label: '1:00 PM', value: '01:00 PM' },
        { label: '2:00 PM', value: '02:00 PM' },
        { label: '3:15 PM', value: '03:15 PM' },
        { label: '5:45 PM', value: '05:45 PM' },
        { label: '7:00 PM', value: '07:00 PM' }
    ];
    @track selectedSession = '';

    handleSessionChange(event) {
        this.selectedSession = event.detail.value;
    }
    get confirmBtnCls() {
        this.sessionNotSelected = this.selectedSession == '';

        if (!this.sessionNotSelected) {
            return 'confirm-button enable-confirm-button';
        } else {
            return 'confirm-button disable-confirm-button';
        }
    }
    @track showPopup = false;
    @track dietDescription = '';
    @track dietComment = '';
    @track isAnaphylactic = false;
    @track dietList = [];

    keyIndexDiet = 0;

    dietOptions = [
        { label: 'Gluten-Free', value: 'Gluten-Free' },
        { label: 'Vegan', value: 'Vegan' },
        { label: 'Lactose Intolerant', value: 'Lactose Intolerant' },
        { label: 'Nut Allergy', value: 'Nut Allergy' },
        { label: 'Soy Milk', value: 'Soy Milk' },
        { label: 'Other', value: 'Other' }
    ];

    // Open/Close
    openPopup() {
        this.showPopup = true;
    }

    closePopup() {
        this.showPopup = false;
    }
    currentmemberId;
    // Field Change Handlers
    handleDietDescriptionChange(event) {
        const selectedValue = event.detail.value;
        console.log('Selected diet:', selectedValue);
        // Find the contact in your list
        const contact = this.selectedContacts.find(c => c.Id === this.currentmemberId);
        if (!contact) return;
        if (!contact.dietList) {
            contact.dietList = []; // ensure it's initialized
        }
        this.dietDescription = selectedValue;
    }

    handleDietCommentChange(event) {
        this.dietComment = event.detail.value;
    }

    handleAnaphylacticChange(event) {
        this.isAnaphylactic = event.target.checked;
    }

    // Save the entry
    handleSave() {
        if (!this.dietDescription || !this.dietComment) {
            alert('Please select a dietary requirement and enter a comment.');
            return;
        }
        console.log('am i clicked?');
        console.log('-> memberid', this.currentmemberId);
        const contact = this.selectedContacts.find(c => c.Id === this.currentmemberId);
        console.log('contact: ', contact);
        if (contact) {
            // check if diet already exists for this contact
            const exists = contact.dietList?.some(
                d => d.dietDescription === this.dietDescription
            );
            if (exists) {
                alert('This dietary requirement is already added for this contact.');
                return; // stop here, don’t add duplicate
            }
            const newDiet = {
                dietDescription: this.dietDescription,
                dietComment: this.dietComment,
                isAnaphylactic: this.isAnaphylactic,
                id: Date.now().toString() // unique id for client-side
            };
            this.selectedContacts = this.selectedContacts.map(m =>
                m.Id === this.currentmemberId
                    ? { ...m, dietList: [...m.dietList, newDiet] }
                    : m
            );
        }
        console.log('data formed from dietary req->', JSON.stringify(this.selectedContacts));
        // Reset fields
        this.dietDescription = '';
        this.dietComment = '';
        this.isAnaphylactic = false;
        this.showPopup = false;
    }

    showSpecialPopup = false;
    newSpecNeedDescription;
    openSpecialPopup(event) {
        const memberId = event.currentTarget.dataset.memberId;
        console.log(memberId);
        this.currentmemberId = memberId;
        this.showSpecialPopup = true;
    }
    handleSpecialDescChange(event) {
        const selectedValue = event.detail.value;
        console.log('Selected diet:', selectedValue);
        // Find the contact in your list
        const contact = this.selectedContacts.find(c => c.Id === this.currentmemberId);
        if (!contact) return;
        if (!contact.needList) {
            contact.needList = []; // ensure it's initialized
        }
        this.newSpecNeedDescription = selectedValue;
    }
    closeSpecialPopup() {
        this.showSpecialPopup = false;
    }
    saveSpecialNeed(event) {
        console.log('am i clicked?');
        if (!this.newSpecNeedDescription || !this.newSpecNeedComment) {
            alert('Please select a dietary requirement and enter a comment.');
            return;
        }
        console.log('-> memberid', this.currentmemberId);
        const contact = this.selectedContacts.find(c => c.Id === this.currentmemberId);
        console.log('contact: ', contact);
        if (contact) {
            const exists = contact.needList?.some(
                d => d.specNeedDescription === this.newSpecNeedDescription
            );
            console.log('---> <---', exists);
            if (exists) {
                alert('This special need requirement is already added for this contact.');
                return;
            }
            const specialneed = {
                specNeedDescription: this.newSpecNeedDescription,
                specNeedComment: this.newSpecNeedComment,
                isAnaphylactic: this.newSpecNeedAnaphylactic,
                id: Date.now().toString() // unique id for client-side
            };
            this.selectedContacts = this.selectedContacts.map(m => m.Id === this.currentmemberId ?
                { ...m, needList: [...m.needList, specialneed] } : m);
            this.newSpecNeedDescription = '';
            this.showSpecialPopup = false;
        }
        // Reset fields
        this.dietDescription = '';
        this.dietComment = '';
        this.isAnaphylactic = false;
        this.showPopup = false;
        console.log('special needs now--> <---', JSON.stringify(this.selectedContacts));
    }
    openDietarypopup(event) {
        const memberId = event.currentTarget.dataset.memberId;
        console.log(memberId);
        this.currentmemberId = memberId;
        this.showPopup = true;
    }
    // Remove pill
    removediet_specialItem(event) {
        console.log('>>>?');
        const memberId = event.currentTarget.dataset.memberId;
        const dietId = event.currentTarget.dataset.id;
        console.log('(dietId)-> ', dietId);
        console.log('-(remove) memberId-',memberId);
    const itemId = event.currentTarget.dataset.id;

    console.log('Removing item:', itemId, 'for member:', memberId);

    // find contact by memberId
    const contact = this.selectedContacts.find(c => c.Id === memberId);

    if (contact) {
        // try to remove from needList
        contact.needList = contact.needList.filter(item => item.id !== itemId);
        // also try to remove from dietList
        contact.dietList = contact.dietList.filter(item => item.id !== itemId);
    }

    //      this.selectedContacts = this.selectedContacts.map(contact => {
    //     if (contact.Id === memberId) {
    //         return {
    //             ...contact,
    //             dietList: contact.needList.filter(diet => diet.id !== dietId)
    //         };
    //     }
    //     return contact;
    // });
    }
    get hasDietItems() {
        return this.dietList && this.dietList.length > 0;
    }
    cancelationwindow = false;
    confirmcancelation(event) {
        console.log('Cancellation window opening!');
        this.cancelationwindow = true;
    }
    closerequestcancelation(event) {
        this.cancelationwindow = false;
    }

    get contactListLength() {
        if (this.familyData && this.familyData.contactList && Array.isArray(this.familyData.contactList)) {
            return this.familyData.contactList.length;
        }
        return 0;
    }

    getProfileData() {
        console.log('Fetching family profile data for user ID:', this.storeSessionUserId);
        //Call apex method to get the family prfile datab
        getFamilyProfiledata({ recUserId: this.storeSessionUserId })
            .then(result => {
                this.familyData = JSON.parse(result);
                console.log('----------------data in family event page--------------' + result);
                //Parse the data comming from apex method
                let profileData = JSON.parse(result);
                console.log('============profileData===========' + JSON.stringify(profileData));
                // Update the familyData object with the fetched profile information
                this.familyData.email = profileData.email;
                this.familyData.phone = profileData.phone;
                this.familyData.mobilePhone = profileData.mobilePhone;
                this.familyData.conId = profileData.conId;
                this.familyData.street = profileData.street;
                this.familyData.postalCode = profileData.postalCode;
                this.familyData.country = profileData.country;
                this.familyData.city = profileData.city;
                this.familyData.state = profileData.state;
                this.familyData.shirtSize = profileData.shirtSize;
                this.familyData.lastUpdatedDate = profileData.lastUpdatedDate;
                this.familyData.videoCampSharing = profileData.videoCampSharing;
                this.familyData.videoPublicSharing = profileData.videoPublicSharing;
                this.familyData.swimmingAbility = profileData.swimmingAbility;
                console.log('swimmingAbility===============:', this.familyData.swimmingAbility);

                this.familyData.birthday = profileData.birthday;
                if (profileData.preferredEventLocations != null && profileData.preferredEventLocations != '') {
                    // Check if preferredEventLocations contains multiple values separated by ';'
                    if (profileData.preferredEventLocations.includes(';')) {
                        profileData.preferredEventLocations.split(';').forEach(item => {
                            this.selectedPreferredLocations.push(item);
                        })
                    }
                    else {
                        // If there is only one value, add it to the selectedPreferredLocations array
                        this.selectedPreferredLocations.push(profileData.preferredEventLocations);
                    }
                }
                // this.familyData.preferredEventLocations = profileData.selectedPreferredLocations;

                if (profileData.familyInterest != null && profileData.familyInterest != '') {
                    // Check if familyInterest contains multiple values separated by ';'
                    if (profileData.familyInterest.includes(';')) {
                        // Split the values and add each one to the selectedFamilyInterest array
                        profileData.familyInterest.split(';').forEach(item => {
                            this.selectedFamilyInterest.push(item);
                        })
                    }
                    else {
                        // If there is only one value, add it to the selectedFamilyInterest array
                        this.selectedFamilyInterest.push(profileData.familyInterest);
                    }
                }
                // this.initializeFamilyInterestOptions();
                this.familyData.lastUpdatedDate = profileData.lastUpdatedDate;
                console.log('Last Updated Date:', this.familyData.lastUpdatedDate);

                this.familyData.phone = profileData.phone;
                this.familyData.mobilePhone = profileData.mobilePhone;
                this.familyData.preferredEventLocations = this.selectedPreferredLocations;
                this.familyData.familyInterest = this.selectedFamilyInterest;

                this.familyData.mediaOptInTakeVideoPhotos = profileData.mediaOptInTakeVideoPhotos;
                if (this.familyData.mediaOptInTakeVideoPhotos == true) {
                    this.dependentCheckBox = true;
                }
                this.familyData.mediaOptInShareParticipants = profileData.mediaOptInShareParticipants;
                this.familyData.mediaPermissionPublic2019 = profileData.mediaPermissionPublic2019;
                this.familyData.mediaOptInShareParticipantsChild = profileData.mediaOptInShareParticipantsChild;

                this.familyData.mediaPermissionPublic2019Child = profileData.mediaPermissionPublic2019Child;

                this.familyData.imageOptInPermissionCorporateChild = profileData.imageOptInPermissionCorporateChild;
                this.familyData.mediapermissioncorporate2019 = profileData.mediapermissioncorporate2019;

                // Initialize contact list with proper structure
                console.log('📊 Raw contactList from server:', profileData.contactList);
                if (profileData.contactList && profileData.contactList.length > 0) {
                    // this.familyData.contactList = this.initializeMemberData(profileData.contactList);
                    console.log('✅ Initialized contactList:', this.familyData.contactList);

                    // Load profile images for all family members
                    // this.loadProfileImagesForMembers(); // Commented out until custom objects are available
                } else {
                    console.log('⚠️ No contactList found in profileData');
                    this.familyData.contactList = null;
                }

                // Store saved data for undo
                this.savedData = {
                    email: this.familyData.email,
                    mobilePhone: this.familyData.mobilePhone,
                    phone: this.familyData.phone,
                    street: this.familyData.street,
                    city: this.familyData.city,
                    state: this.familyData.state,
                    postalCode: this.familyData.postalCode,
                    language: this.familyData.language,
                    selectedIdentity: this.selectedIdentity
                };
                console.log('💾 Initial savedData stored:', JSON.stringify(this.savedData));

                // Reset edit flags
                this.isEmailEdited = false;
                this.isMobileEdited = false;
                this.isPhoneEdited = false;
                this.isLanguageEdited = false;
                this.isIdentityEdited = false;
                this.isStreetEdited = false;
                this.isSuburbEdited = false;
                this.isStateEdited = false;
                this.isPostcodeEdited = false;


                //Make all the input field as disable 
                setTimeout(() => {
                    this.template.querySelectorAll('input[data-id=disable]').forEach(item => {
                        item.disabled = true;
                    })
                    this.template.querySelectorAll('input[data-id=disableOr]').forEach(item => {
                        item.disabled = true;
                    })
                    this.template.querySelectorAll('lightning-dual-listbox[data-id=disableDualListBoxId]').forEach(ele => {
                        ele.disabled = true;
                    })
                    this.template.querySelectorAll('lightning-combobox[data-id=disableComboId]').forEach(elem => {
                        elem.disabled = true;
                    })
                    this.template.querySelectorAll('textarea[data-id=disabletextArea]').forEach(elem => {
                        elem.disabled = true;
                    })
                    if (this.familyData.mediaOptInTakeVideoPhotos == true) {
                        this.template.querySelectorAll('input[data-id=disableOr]').forEach(elem => {
                            elem.disabled = true;

                        })
                    }
                },)
                // Initialize preferences options after all data is loaded
                // this.initializePreferredEventOptions();
            })
            .catch(error => {
                console.log('============Error=================' + JSON.stringify(error));
                console.log('============Error=================' + error);
            })
    }
    fetchOptionsforTiming() {
        preferredSessionPicklist({ camId: this.campaignId })
            .then(result => {
                console.log('----> ', result);
                if (result != undefined && result != '') {
                    this.pickListValueSession = [{ label: 'Select an Option', value: '', selected: false }];
                    result.forEach(item => {
                        const obj = {
                            label: item.label,
                            value: item.value,
                            selected: false
                        }
                        if (item.value == this.selectedSessionPickList) {
                            obj.selected = true;
                        }
                        this.pickListValueSession.push(obj);
                        this.hideSessionDropdown = false;
                    })
                    console.log('options--> ', JSON.stringify(this.pickListValueSession));
                }
                else {
                    this.hideSessionDropdown = true;
                }
            })
            .catch(error => {
                console.log(' JSON ERROR-------' + JSON.stringify(error));
            });
    }
    fetchAttendance(contactIds) {
        if (!contactIds) { return; }
        console.log('Fetching attendance for contact IDs:', contactIds);
        getfamliymemberAttendance({ conIds: contactIds, })
            .then(result => {
                if (result.length !== 0) {
                    console.log('Attendance data fetched:', result);
                    console.log(JSON.stringify(this.mergeSupportData(result)));
                }
                else {
                    console.log('No attendance data found!');
                }
            })
            .catch(error => {
                console.error('Error fetching attendance:', error);
            });
    }
    fetchPicklistValuesforSupport() {
        getAdditionalSupportValues({}).then((result) => {
            console.log('----> ', result);
            this.additionalSupport = result.map(opt => ({
                label: opt,
                value: opt
            }
            ));
        }).catch((error) => {
            console.error('Error fetching additional support values:', error);
        })
    }
    transportlocations = [];
    droplocations = [];
    medicalOptions = [];
    // generic method to get picklist values
    getPicklistValuesfromFieldname(fieldName) {
        if (fieldName === 'AC_Behaviours_Requiring_Support__c') {
            getPicklistValuesforFamilyAttendance({ fieldName: 'AC_Behaviours_Requiring_Support__c' })
                .then((result) => {
                    console.log('----> ', result);
                    this.behaviourSupport = result.map(opt => ({
                        label: opt,
                        value: opt
                    }
                    ));
                }).catch((error) => {
                    console.error('Error fetching picklist values:', error);
                })
        }
        if(fieldName ==='Medication_and_Vitamins__c')
        {
            getPicklistValuesforFamilyAttendance({fieldName:fieldName})
            .then((result)=>{
                console.log('--> ',result);
                this.medicalOptions = result.map(opt =>({
                    label:opt,
                    value:opt
                }
                ));
            }).catch((error)=>{
                console.error('Error fetching picklist values:',error);
            });
        }
        if (fieldName === 'Transport_Pick_Up_Location__c') {
            getPicklistValuesforFamilyAttendance({ fieldName: fieldName })
                .then((result) => {
                    console.log('----> ', result);
                    this.transportlocations = result.map(opt => ({
                        label: opt,
                        value: opt
                    }
                    ));
                }).catch((error) => {
                    console.error('Error fetching picklist values:', error);
                })
        }
        if (fieldName === 'Transport_Drop_Off_Location__c') {
            console.log('->? ', fieldName);
            getPicklistValuesforFamilyAttendance({ fieldName: fieldName })
                .then((result) => {
                    console.log('---->', result);
                    this.droplocations = result.map(opt => ({
                        label: opt,
                        value: opt
                    }
                    ));
                }).catch((error) => {
                    console.error('Error fetching picklist values:', error);
                })
        }
    }
    behaviourSupport = [];
    // getPicklistValuesfromFieldname() {
    //     getPicklistValuesforFamilyAttendance({ fieldName: 'AC_Behaviours_Requiring_Support__c' })
    //         .then((result) => {
    //             console.log('----> ', result);
    //             this.behaviourSupport = result.map(opt => ({
    //                 label: opt,
    //                 value: opt
    //             }
    //             ));
    //         }).catch((error) => {
    //             console.error('Error fetching picklist values:', error);
    //         })
    // }
    pickuptransportRequired;
    droptransportRequired;
    droplocationValue;
    pickuplocationValue
    mergeSupportData(extraData) {
        // Map for quick lookup
        const extraMap = new Map(extraData.map(item => [item.Contact__c, item]));
        const presenceFields = {
            AC_Additional_Support_Routines__c: 'AdditionalSupport',
            AC_Behaviours_Requiring_Support__c: 'BehaviourSupport',
            Requires_Medication_or_Vitamins__c: 'RequiresMeds',
            Currently_on_Treatment__c: 'CurrentTreatment',
            Has_Central_Line__c: 'centralLine',
            Has_Portacath__c: 'protacath',
            OTC_Standard__c: 'otcStandard',
            Transport_Pick_Up_Required__c: 'transportPickUpRequired',
            Transport_Drop_Off_Required__c: 'transportDropOffRequired',
        };
        this.selectedContacts = this.selectedContacts.map(contact => {
            const match = extraMap.get(contact.Id);
            if (!match) return contact;
            // Merge field values
            const updated = { ...contact, ...match };
            // Yes/No booleans in one go
            for (const [field, stem] of Object.entries(presenceFields)) {
                const val = match[field];
                if (val === 'Yes') {
                    updated[`is${stem}Yes`] = true;
                    updated[`is${stem}No`] = false;
                } else if (val === 'No') {
                    updated[`is${stem}Yes`] = false;
                    updated[`is${stem}No`] = true;
                } else {
                    updated[`is${stem}Yes`] = Boolean(match[field]);
                    updated[`is${stem}No`] = !Boolean(match[field]);
                }
            }
            console.log('inside merge-> ', JSON.stringify(match));
            return updated;
        });
        this.pickuptransportRequired = this.selectedContacts[0]?.Transport_Pick_Up_Required__c === 'Yes';
        this.droptransportRequired = this.selectedContacts[0]?.Transport_Drop_Off_Required__c === 'Yes';
        this.droplocationValue = this.selectedContacts[0]?.Transport_Drop_Off_Location__c;
        this.pickuplocationValue = this.selectedContacts[0]?.Transport_Pick_Up_Location__c;

        return this.selectedContacts;
    }
    // get diet and special needs:
    async specialandDietneeds(contactId) {
        if (!contactId) {
            return;
        }
        console.log('contactId: ', contactId);
        let specialneeds;
        try {
            const data = await getTableBtnData({ contId: contactId })
            console.log('----> ', data);
            return JSON.parse(data);
        } catch (error) {
            console.log('Error-----(phati gayo!', error);
            return undefined;
        }
    }
    get getName() {
        return Math.random().toString(36).substring(2, 6);
    }
    droplocation(event) {
        this.droptransportRequired = event.target.checked;
    }
    pickuplocation(event) {
        this.pickuptransportRequired = event.target.checked;
    }
    handletransport(event) {
        console.log(event.detail.value);
        this.pickuplocationValue = event.detail.value;
    }
    handledrop(event) {
        console.log(event.detail.value);
        this.droplocationValue = event.detail.value;
    }
    emergencyContact;
    fetchEmergencyContact() {
        getEmergencyContact({ recUserId: this.storeSessionUserId }).then((result) => {
            console.log('---->', result);
            this.emergencyContact = result.length ? result[0] : {};
        }).catch((error) => {
            console.log('error in fetchEmergency!', error);
        })
    }
    get isPhotoExternalYes_perm() {
        return this.emergencyContact?.Media_Opt_in_Public_Sharing__c === true;
    }

    get isPhotoExternalNo_perm() {
        return this.emergencyContact?.Media_Opt_in_Public_Sharing__c === false;
    }
    get isPhotoExternalNo_perm2() {
        return this.emergencyContact?.media_opt_in_take_video_photos__c === false;
    }
    get isPhotoExternalYes_perm2() {
        return this.emergencyContact?.media_opt_in_take_video_photos__c === true;
    }
    newSpecNeedComment;
    newSpecNeedAnaphylactic;
    handleSpecialAnaphylacticChange(event) {
        console.log('will set it later!');
        this.newSpecNeedAnaphylactic = event.target.value;
    }
    handleSpecialCommentChange(event) {
        this.newSpecNeedComment = event.target.value;
    }
    handlemedicaloptions(event){
        console.log('i called');
    }
}