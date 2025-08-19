import { LightningElement, track, wire, api } from 'lwc';
//Import the apex method
import refreshIcon from '@salesforce/resourceUrl/refreshIcon';
import getFamilyProfiledata from '@salesforce/apex/FamilyMyProfilePageController.getFamilyProfiledata';
import getConDatafortable from '@salesforce/apex/FamilyMyProfilePageController.getConDatafortable';
import getTableBtnData from '@salesforce/apex/FamilyMyProfilePageController.getTableBtnData';
import savefamilyData from '@salesforce/apex/FamilyMyProfilePageController.savefamilyData';
import updatetableData from '@salesforce/apex/FamilyMyProfilePageController.updatetableData';
import updateFamilyMemberData from '@salesforce/apex/FamilyMyProfilePageController.updateFamilyMemberData';
// import getProfileImage from '@salesforce/apex/FamilyMyProfilePageController.getProfileImage';
import saveProfileImage from '@salesforce/apex/FamilyMyProfilePageController.saveProfileImage';
import saveFamilyPreferences from '@salesforce/apex/FamilyMyProfilePageController.saveFamilyPreferences';
// Import the getPicklistValues function from the lightning/uiObjectInfoApi module
import { getPicklistValues } from "lightning/uiObjectInfoApi";
// Import the schema for the Contact object's Shirt_Size__c field
import shirtSize from '@salesforce/schema/Contact.Shirt_Size__c';
// Import the schema for the Contact object's Swimming_Ability__c field
import swimAbility from '@salesforce/schema/Contact.Swimming_Ability__c';

//Import the apex method
import createCase from '@salesforce/apex/CommunityLoginController.contactUs';
import locationInProfile from '@salesforce/apex/FamilyMyProfilePageController.locationInProfile';
import familyInterestData from '@salesforce/apex/FamilyMyProfilePageController.familyInterestData';
import getPicklistValuesforFamilyAttendance from '@salesforce/apex/FamilyMyProfilePageController.getPicklistValuesforAccount'
//Importing lightning alert
import LightningAlert from 'lightning/alert';
// Import the schema for the special need object's for long description  field
import longDescription from '@salesforce/schema/Special_Needs__c.Long_Description__c';
//Importing static resources and custom labels
import headerTopImg from '@salesforce/resourceUrl/CQ_headerYellowTop';
import sizeGuideImage from '@salesforce/resourceUrl/CQ_Event_Icon_Shirt_Size';
import myfamilyprofile from '@salesforce/label/c.CQ_Profile';
import UploadIcon from '@salesforce/resourceUrl/CQ_Family_Profile_Upload_Icon';
import myfamilyproHeading from '@salesforce/label/c.CQ_Family_Profile_Heading';
import emailAdd from '@salesforce/label/c.CQ_Email_Address';
import homePh from '@salesforce/label/c.CQ_Home_Phone';
import address from '@salesforce/label/c.CQ_Address';
import mobilePh from '@salesforce/label/c.CQ_Mobile_Phone';
import suburb from '@salesforce/label/c.CQ_Suburb';
import state from '@salesforce/label/c.CQ_State';
import postCode from '@salesforce/label/c.CQ_Postcode';
import editBtn from '@salesforce/label/c.CQ_Edit';
import imgPermission from '@salesforce/label/c.CQ_Image_Permissions';
import dietaryReq from '@salesforce/label/c.CQ_Dietary_Requirements';
import specNeeds from '@salesforce/label/c.CQ_Special_Needs';
import swimmingAbi from '@salesforce/label/c.CQ_Swimming_Ability';
import reason from '@salesforce/label/c.CQ_Reason';
import none from '@salesforce/label/c.CQ_None';
import requestCall from '@salesforce/label/c.CQ_Request_a_call';
import requesthelp from '@salesforce/label/c.CQ_Request_help_using_My_Camp_Quality';
import event from '@salesforce/label/c.CQ_Question_about_upcoming_event_experience';
import news from '@salesforce/label/c.CQ_Share_some_news_with_us';
import subject from '@salesforce/label/c.CQ_Subject';
import details from '@salesforce/label/c.CQ_Details';
import submit from '@salesforce/label/c.CQ_Submit_Enquiry';
import reasonError from '@salesforce/label/c.CQ_Reason_error';
import subError from '@salesforce/label/c.CQ_Subject_error';
import detailsError from '@salesforce/label/c.CQ_Details_error';
import partialFont from '@salesforce/resourceUrl/campQualityCss';
import { loadStyle } from 'lightning/platformResourceLoader';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import saveAttachment from '@salesforce/apex/ProfilePictureController.saveAttachment';

export default class FamilyMyProfilePage extends LightningElement {
    refreshIconUrl = refreshIcon;
    showModal2 = false; // for second modal
    sizeGuideImage = sizeGuideImage; // image URL for second modal

    openModal2() {
        this.showModal2 = true;
    }

    closeModal2() {
        this.showModal2 = false;
    }
    //Declare varaible, arrays, custom labels and objects
    imgTopyellow = headerTopImg;
    label = {
        myfamilyprofile,
        myfamilyproHeading,
        emailAdd,
        homePh,
        address,
        mobilePh,
        suburb,
        state,
        postCode,
        imgPermission,
        editBtn,
        dietaryReq,
        specNeeds,
        reason,
        none,
        requestCall,
        requesthelp,
        event,
        news,
        subject,
        details,
        reasonError,
        subError,
        detailsError,
        submit,
        swimmingAbi
    };
    disableSavebtn = false;
    reason = '--None--';
    subject = '';
    details = '';
    waitForRes = false;
    dependentCheckBox = false;
    uploadimg = UploadIcon;
    originalFamData = {};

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
    val = '';
    get options() {
        return [
            {
                label: 'Yes', value: "Yes"
            },
            {
                label: 'No', value: "No"
            }
        ];
    }
    @track familyMembers = [];
    @api allergies = [];
    @api members = [];
    @track tableWrap = {
        shirtSize: '',
        swimmingAbility: '',
        dietList: [],
        speNeedList: [],
        speNeedDelete: []
    }
    swimOptions = [];
    swimAbility = '';
    shirtOptions = [];
    shirtSize = '';
    @track selectedPreferredLocations = [];
    @track selectedFamilyInterest = [];
    @track preferredLocation = [];
    @track familyInterest = [];
    editBtncheck = false;
    error;
    editBtnforSave = true;
    conData;
    getConIdFortable;
    commentNullError = false;
    keyIndexdiet = 0;
    @track dietForCon = [
        // {
        //     id: 0,
        //     dietDescription: '',
        //     dietComment: ''
        // }
    ]
    keyIndex = 0;
    @track specialFOrCon = [
        // {
        //     id: 0,
        //     specNeedDescription: '',
        //     specNeedComment: ''
        // }
    ]

    // Track which fields have been edited
    // Simple undo tracking
    @track isEmailEdited = false;
    @track isMobileEdited = false;
    @track isPhoneEdited = false;
    @track isLanguageEdited = false;
    @track isIdentityEdited = false;
    @track isStreetEdited = false;
    @track isSuburbEdited = false;
    @track isStateEdited = false;
    @track isPostcodeEdited = false;
    @track savedData = {};

    // Preferences tab specific properties
    @track preferredEventOptions = [];
    @track familyInterestOptions = [];

    // Modal properties
    @track showModal = false;
    @track modalTitle = '';
    @track modalFieldLabel = '';
    @track modalPlaceholder = '';
    @track modalType = '';
    @track newAllergyName = '';
    @track newAllergyComments = '';
    @track currentMemberId = '';
    @track currentAllergyType = '';

    OpenHome() {
        window.open('/familyportal?page=home', '_self');
    }
    OpenGateway() {
        window.open('/familyportal?page=profile', '_self');
    }

    //Get the picklist value of the shirt size of particular record type Id
    @wire(getPicklistValues, {
        recordTypeId: "012280000007dCj",
        fieldApiName: shirtSize
    })
    //propertyOrFunction;
    wiredTypePicklistValuesShirt({ error, data }) {
        // If data is returned from the wire function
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
            console.error(error);
        }
    }

    //This function Handle the change in values of shirt size and assign in wrapper class variable 
    handleShirtSizeChange(event) {
        //this.shirtSize = event.target.value;
        this.tableWrap.shirtSize = event.target.value;
    }

    //Get the picklist value of the swiming ability of particular record type Id
    @wire(getPicklistValues, {
        recordTypeId: "012280000007dCj",
        fieldApiName: swimAbility
    })
    wiredTypePicklistValuesSwim({ error, data }) {
        // If data is returned from the wire function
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
            this.waitForRes = false;
            // Log the error to the console
            console.error(error);
        }
    }

    //This function Handle the change in values of swiming ability input and assign in wrapper class variable 
    handleSwimAbilityChange(event) {
        this.tableWrap.swimmingAbility = event.target.value;
    }
    @track picklistOptions = [];
    @track selectedValue;

    storeSessionUserId;
    //Call the multiple methods when component inserted in the DOM
    connectedCallback() {
        console.log('🚀 FamilyMyProfilePage connected');
        this.loadMrOrangeStyles();
        this.fetchingLocation();
        this.fetchingFamilyInterest();
        this.loadPicklistValues();
        if (sessionStorage.getItem('OTP') != undefined) {
            this.storeSessionUserId = sessionStorage.getItem('OTP');
            console.log('🔑 Found session user ID, loading profile data...');
            this.getProfileData();
            this.fetchTableData();
        } else {
            console.log('⚠️ No session user ID found - using sample data');
        }
    }

    loadPicklistValues() {
        getPicklistValuesforFamilyAttendance({ fieldName: 'Languages_at_Home__c' })
            .then(result => {
                this.picklistOptions = result.map(value => {
                    return { label: value, value: value };
                });
            })
            .catch(error => {
                console.error('Error fetching picklist values', error);
            });
    }


    loadMrOrangeStyles() {
        if (location.origin.includes('partial')) {
            loadStyle(this, partialFont + '/campqualityCss/partialFont.css')
                .then(() => {
                    // Stylesheet loaded successfully
                    console.log('font lodded');
                })
                .catch(error => {
                    // Handle error if stylesheet fails to load
                    console.error('Error loading MrOrange stylesheet: ', error);
                });
        }
        else {
            loadStyle(this, partialFont + '/campqualityCss/productionFont.css')
                .then(() => {
                    // Stylesheet loaded successfully
                    console.log('font lodded');
                })
                .catch(error => {
                    // Handle error if stylesheet fails to load
                    console.error('Error loading MrOrange stylesheet: ', error);
                });
        }
    }


    getProfileData() {
        //Call apex method to get the family prfile datab
        getFamilyProfiledata({ recUserId: this.storeSessionUserId })
            .then(result => {
                this.familyData = JSON.parse(result);
                console.log('----------------data--------------' + result);
                //Parse the data comming from apex method
                let profileData = JSON.parse(result);
                `  console.log('============profileData===========' + JSON.stringify(profileData));`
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
                this.familyData.videoCampSharing = profileData.videoCampSharing === 'Yes';
                this.familyData.videoPublicSharing = profileData.videoPublicSharing === 'Yes';
                this.familyData.mediaOptInTakeVideoPhotos = profileData.videoCampSharing === 'Yes' || profileData.videoCampSharing === true;
                this.familyData.mediaOptInShareParticipants = profileData.videoPublicSharing === 'Yes' || profileData.videoPublicSharing === true;
                this.familyData.languageAtHome = profileData.languageAtHome;
                this.selectedLanguages = profileData.languageAtHome ? profileData.languageAtHome.split(';') : [];
                this.familyData.language = (profileData.languageAtHome && profileData.languageAtHome.trim() !== '')
                    ? 'yes'
                    : 'no';
                this.showLanguageDualListbox = (this.familyData.language === 'yes');
                this.familyData.isLander = profileData.isLander === true || profileData.isLander === 'true';
                this.isYesChecked = this.familyData.isLander;
                this.isNoChecked = !this.familyData.isLander;



                console.log('Last Updated Date:', this.familyData.lastUpdatedDate);

                this.familyData.swimmingAbility = profileData.swimmingAbility;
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
                this.initializeFamilyInterestOptions();
                this.familyData.lastUpdatedDate = profileData.lastUpdatedDate;
                console.log('Last Updated Date:', this.familyData.lastUpdatedDate);

                this.familyData.phone = profileData.phone;
                this.familyData.mobilePhone = profileData.mobilePhone;
                this.familyData.preferredEventLocations = this.selectedPreferredLocations;
                this.familyData.familyInterest = this.selectedFamilyInterest;
                // this.familyData.mediaOptInShareParticipants = profileData.mediaOptInShareParticipants;
                this.familyData.mediaPermissionPublic2019 = profileData.mediaPermissionPublic2019;
                // this.familyData.mediaOptInShareParticipantsChild = profileData.mediaOptInShareParticipantsChild;

                this.familyData.mediaPermissionPublic2019Child = profileData.mediaPermissionPublic2019Child;

                this.familyData.imageOptInPermissionCorporateChild = profileData.imageOptInPermissionCorporateChild;
                this.familyData.mediapermissioncorporate2019 = profileData.mediapermissioncorporate2019;

                // Initialize contact list with proper structure
                console.log('📊 Raw contactList from server:', profileData.contactList);
                if (profileData.contactList && profileData.contactList.length > 0) {
                    this.familyData.contactList = this.initializeMemberData(profileData.contactList);
                    console.log('✅ Initialized contactList:', JSON.stringify(this.familyData.contactList));
                    const contactIds = (this.familyData.contactList || []).map(c => c.Id);
                    console.log('Contact Ids only:', JSON.stringify(contactIds));


                    // Load profile images for all family members
                    // this.loadProfileImagesForMembers(); // Commented out until custom objects are available
                } else {
                    console.log('⚠️ No contactList found in profileData');
                    this.familyData.contactList = null;
                }
                // Yeh array bana dega sirf Contact Ids ka

                this.originalFamData = JSON.parse(JSON.stringify(this.familyData)); // Store original data for comparison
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
                this.initializePreferredEventOptions();
            })
            .catch(error => {
                console.log('============Error=================' + JSON.stringify(error));
                console.log('============Error=================' + error);
            })
    }
    get publicSharingYes() {
        return this.familyData?.videoCampSharing === true;
    }

    get publicSharingNo() {
        return this.familyData?.videoCampSharing === false;
    }

    get videoPublicSharingYes() {
        return this.familyData?.videoPublicSharing === true;
    }

    get videoPublicSharingNo() {
        return this.familyData?.videoPublicSharing === false;
    }
    //This method retrive contact data from apex method 
    fetchTableData() {
        getConDatafortable({ recUserId: this.storeSessionUserId })
            .then(result => {
                result.forEach(ele => {

                    if (ele.Birthdate != undefined) {
                        let dataFormat = ele.Birthdate.split('-');
                        let day = dataFormat[2];
                        let month = dataFormat[1];
                        let year = dataFormat[0];

                        ele.Birthdate = `${day}-${month}-${year}`;
                    }
                });
                this.conData = result;
            })
            .catch(error => {
                this.error = error;
            })
    }


    //This method retrives the location from the apex method 
    fetchingLocation() {
        locationInProfile()
            .then(data => {
                // Iterate over each item in the 'data' array
                data.forEach(item => {
                    // Create an object with 'label' and 'value' properties using the current item, then push it to the 'preferredLocation' array
                    this.preferredLocation.push({ label: item, value: item });
                });
                // Initialize the preferences options after data is loaded
                this.initializePreferredEventOptions();
            })
            .catch(error => {
                console.error('Error fetching location data: ', error);
            })
    }

    //This method retrives family interest data from apex method 
    fetchingFamilyInterest() {
        familyInterestData()
            .then(data => {
                // Iterate over each item in the 'data' array
                data.forEach(item => {
                    // Create an object with 'label' and 'value' properties using the current item, then push it to the 'familyInterest' array
                    this.familyInterest.push({ label: item, value: item });
                });
                // Initialize the family interest options after data is loaded
                this.initializeFamilyInterestOptions();
            })
            .catch(error => {
                console.error('Error fetching family interest data: ', error);
            })
    }

    // Initialize preferred event options for preferences tab
    initializePreferredEventOptions() {
        this.preferredEventOptions = this.preferredLocation.map(location => ({
            label: location.label,
            value: location.value,
            elementId: `location_${location.value.replace(/\s+/g, '_').toLowerCase()}`,
            selected: this.selectedPreferredLocations.includes(location.value)
        }));
    }

    // Initialize family interest options for preferences tab
    initializeFamilyInterestOptions() {
        // Loop through familyInterestOptions and check if the value is in selectedFamilyInterest
        this.familyInterestOptions = this.familyInterest.map(interest => ({
            label: interest.label,
            value: interest.value,
            elementId: `interest_${interest.value.replace(/\s+/g, '_').toLowerCase()}`,
            // Add a selected property to each interest object based on selectedFamilyInterest
            selected: this.selectedFamilyInterest.includes(interest.value)
        }));
    }
    //Get the picklist value of long description from record type for the dietary requirement
    @wire(getPicklistValues, {
        recordTypeId: '01228000000iUeuAAE', // Default record type Id
        fieldApiName: longDescription
    })
    getPicklistValuesDiet({ error, data }) {
        if (data) {
            //Create an empty and push label and value in the array.
            let valueList = [];
            data.values.forEach(item => {
                valueList.push({ label: item.label, value: item.value });
            });
            this.specNeedsPick = valueList;
        } else if (error) {
            // Handle error
        }
    }

    //Get the picklist value of long description from record type for for the special need requirement
    @wire(getPicklistValues, {
        recordTypeId: '01228000000iUetAAE', // Default record type Id
        fieldApiName: longDescription
    })
    getPicklistValuesSpecialNeed({ error, data }) {
        if (data) {
            let specialNeed = [];
            data.values.forEach(item => {
                specialNeed.push({ label: item.label, value: item.value });
            });
            this.diet = specialNeed;
        } else if (error) {
            // Handle error
        }
    }

    //Handle the input values from the location picklist and assign the value to the variable and display in the HTML
    handleMultiSelectLocation(event) {
        this.selectedPreferredLocations = event.detail.value;
    }

    //Handle the values from the familly interest picklist and assign the value to the variable and display in the HTML
    handleMultiSelectFamily(event) {
        this.selectedFamilyInterest = event.detail.value;
    }

    //Handle the checkbox values and store it in variable 
    permissionChangeHandle(event) {
        this.familyData.mediaOptInTakeVideoPhotos = event.target.checked;
        if (event.target.checked === true) {
            this.dependentCheckBox = true;
        }
        else {
            this.dependentCheckBox = false;
        }
    }
    permissionChangeforAdultForParticipant(event) {
        this.familyData.mediaOptInShareParticipants = event.target.checked;
    }
    permissionChangeforAdultPublic(event) {
        this.familyData.mediaPermissionPublic2019 = event.target.checked;
    }
    permissionChangeforAdultCorporate(event) {
        this.familyData.mediapermissioncorporate2019 = event.target.checked;
    }
    permissionChangeForChildParticipant(event) {
        this.familyData.mediaOptInShareParticipantsChild = event.target.checked;
    }
    permissionChangeForChildPublic(event) {
        this.familyData.mediaPermissionPublic2019Child = event.target.checked;
    }
    permissionChangeForChildCorporate(event) {
        this.familyData.imageOptInPermissionCorporateChild = event.target.checked;
    }

    handleEdit() {
        // Set the flag to indicate that the component is in editing mode
        this.editBtnforSave = false;
        //Make all the field as editable on click of edit button 
        this.template.querySelectorAll('input[data-id=disable]').forEach(item => {
            item.disabled = false;
        })
        this.template.querySelectorAll('input[data-id=disableOr]').forEach(item => {
            item.disabled = false;
        })
        this.template.querySelectorAll('lightning-dual-listbox[data-id=disableDualListBoxId]').forEach(ele => {
            ele.disabled = false;
        })
        this.template.querySelectorAll('lightning-combobox[data-id=disableComboId]').forEach(elem => {
            elem.disabled = false;
        })
        this.template.querySelectorAll('textarea[data-id=disabletextArea]').forEach(elem => {
            elem.disabled = false;
        })
        this.template.querySelectorAll('input[data-id=imageData]').forEach(elem => {
            elem.disabled = false;
        })
    }

    handleCancel() {
        //Make all the field disable on click of cancel button 
        this.editBtnforSave = true;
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
        this.template.querySelectorAll('input[data-id=imageData]').forEach(elem => {
            elem.disabled = true;
        })
    }

    handleSave() {
        //Make all the field as disble on click of save button 
        this.editBtnforSave = true;
        this.waitForRes = true;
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
        this.template.querySelectorAll('input[data-id=imageData]').forEach(elem => {
            elem.disabled = true;
        })
        let location = '';
        if (this.familyData.IsLander !== undefined) {
            this.familyData.isLander = this.familyData.IsLander;
            delete this.familyData.IsLander;
        }

        if (this.selectedPreferredLocations != undefined && this.selectedPreferredLocations != null) {
            this.selectedPreferredLocations.forEach(item => {
                location = location + ';' + item;
            })
            location = location.substring(1);
        }
        this.familyData.preferredEventLocations = location;
        let famInterest = '';
        if (this.selectedFamilyInterest != undefined && this.selectedFamilyInterest != null) {
            this.selectedFamilyInterest.forEach(item => {
                famInterest = famInterest + ';' + item;
            })
            famInterest = famInterest.substring(1);
        }
        this.familyData.familyInterest = famInterest;

        this.waitForRes = true;
        this.detailFlag = true;

        savefamilyData({ jsonData: JSON.stringify(this.familyData), recUserId: this.storeSessionUserId })
            .then(result => {
                console.log('Contact Id:', this.familyData.conId);
                this.waitForRes = false;
                this.isAlertVisible = true;
                this.alertMessage = 'Contact Update Succesfully';
                this.handleAlertClick('Details have been updated', 'success');

                // Update saved data after successful save
                this.savedData = {
                    email: this.familyData.email,
                    mobilePhone: this.familyData.mobilePhone,
                    phone: this.familyData.phone,
                    street: this.familyData.street,
                    city: this.familyData.city,
                    state: this.familyData.state,
                    postalCode: this.familyData.postalCode,
                    language: this.familyData.language,
                    languageAtHome: this.familyData.languageAtHome,
                    isLander: this.familyData.isLander
                };
                this.isEmailEdited = false;
                this.isMobileEdited = false;
                this.isPhoneEdited = false;
                this.isLanguageEdited = false;
                this.isIdentityEdited = false;
                this.isStreetEdited = false;
                this.isSuburbEdited = false;
                this.isStateEdited = false;
                this.isPostcodeEdited = false;
            })
            .catch(error => {
                console.log('Contact Id:', this.storeSessionUserId);
                this.waitForRes = false;
                console.error('Error:', error);
                this.handleAlertClick('Error updating details', 'error');
            });

    }
    get alertClass() {
        return `alert ${this.alertType}`;
    }

    get alertIconName() {
        if (this.alertType === 'success') {
            return 'utility:success';
        } else if (this.alertType === 'warning') {
            return 'utility:warning';
        } else {
            return 'utility:error';
        }
    }
    clearEmail(event) {
        if (event) event.preventDefault();
        console.log('🔄 UNDO EMAIL: Restoring saved value');

        // Restore saved value instead of clearing
        if (this.savedData && this.savedData.email !== undefined) {
            this.familyData.email = this.savedData.email;
            console.log('✅ Email restored to:', this.savedData.email);
        }

        // Reset edit flag and clear errors
        this.isEmailEdited = false;
        this.showEmailError = false;
        this.emailInputClass = '';
    }

    clearMobile(event) {
        if (event) event.preventDefault();
        console.log('🔄 UNDO MOBILE: Restoring saved value');

        // Restore saved value instead of clearing
        if (this.savedData && this.savedData.mobilePhone !== undefined) {
            this.familyData.mobilePhone = this.savedData.mobilePhone;
            console.log('✅ Mobile restored to:', this.savedData.mobilePhone);
        }

        // Reset edit flag and clear errors
        this.isMobileEdited = false;
        this.showMobileError = false;
        this.mobileInputClass = '';
    }

    clearPhone(event) {
        if (event) event.preventDefault();
        console.log('🔄 UNDO PHONE: Restoring saved value');

        // Restore saved value instead of clearing
        if (this.savedData && this.savedData.phone !== undefined) {
            this.familyData.phone = this.savedData.phone;
            console.log('✅ Phone restored to:', this.savedData.phone);
        }

        // Reset edit flag and clear errors
        this.isPhoneEdited = false;
        this.showPhoneError = false;
        this.phoneInputClass = '';
    }

    clearLanguage(event) {
        if (event) event.preventDefault();
        console.log('🔄 UNDO LANGUAGE: Restoring saved value');

        // Restore saved value instead of clearing
        if (this.savedData && this.savedData.language !== undefined) {
            this.familyData.language = this.savedData.language;
            console.log('✅ Language restored to:', this.savedData.language);
        }

        // Reset edit flag
        this.isLanguageEdited = false;
    }

    clearIdentity(event) {
        if (event) event.preventDefault();
        console.log('🔄 UNDO IDENTITY: Restoring saved value');

        // Restore saved value instead of clearing
        if (this.savedData && this.savedData.selectedIdentity !== undefined) {
            this.selectedIdentity = this.savedData.selectedIdentity;
            console.log('✅ Identity restored to:', this.savedData.selectedIdentity);
        }

        // Reset edit flag
        this.isIdentityEdited = false;
    }

    clearStreet(event) {
        if (event) event.preventDefault();
        console.log('🔄 UNDO STREET: Restoring saved value');

        // Restore saved value instead of clearing
        if (this.savedData && this.savedData.street !== undefined) {
            this.familyData.street = this.savedData.street;
            console.log('✅ Street restored to:', this.savedData.street);
        }

        // Reset edit flag
        this.isStreetEdited = false;
    }

    clearSuburb(event) {
        if (event) event.preventDefault();
        console.log('🔄 UNDO SUBURB: Restoring saved value');

        // Restore saved value instead of clearing
        if (this.savedData && this.savedData.city !== undefined) {
            this.familyData.city = this.savedData.city;
            console.log('✅ Suburb restored to:', this.savedData.city);
        }

        // Reset edit flag
        this.isSuburbEdited = false;
    }

    clearState(event) {
        if (event) event.preventDefault();
        console.log('🔄 UNDO STATE: Restoring saved value');

        // Restore saved value instead of clearing
        if (this.savedData && this.savedData.state !== undefined) {
            this.familyData.state = this.savedData.state;
            console.log('✅ State restored to:', this.savedData.state);
        }

        // Reset edit flag
        this.isStateEdited = false;
    }

    clearPostcode(event) {
        if (event) event.preventDefault();
        console.log('🔄 UNDO POSTCODE: Restoring saved value');

        // Restore saved value instead of clearing
        if (this.savedData && this.savedData.postalCode !== undefined) {
            this.familyData.postalCode = this.savedData.postalCode;
            console.log('✅ Postcode restored to:', this.savedData.postalCode);
        }

        // Reset edit flag
        this.isPostcodeEdited = false;
    }

    @track showEmailError = false;
    @track emailInputClass = '';

    @track showMobileError = false;
    @track mobileInputClass = '';

    @track showPhoneError = false;
    @track phoneInputClass = '';

    handleLanguageAtHomeChange(event) {
        this.selectedLanguages = event.detail.value; // array of selected values
        this.familyData.languageAtHome = this.selectedLanguages.join(';');
        this.isLanguageEdited = true;
        this.detailFlag = false;
    }

    showLanguageDualListbox = false;
    selectedLanguages = [];
    @track detailFlag = true;

    //This function store the values in wrapper class variable 
    changeDeatilsHandler(event) {
        const fieldName = event.target.name;
        const value = event.target.value.trim();

        switch (fieldName) {
            case 'email':
                this.familyData.email = value;
                this.isEmailEdited = true;
                this.detailFlag = false;
                console.log('Email edited - flag set to true');
                const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
                const isValidEmail = emailRegex.test(value);
                this.showEmailError = !isValidEmail;
                this.emailInputClass = isValidEmail ? '' : 'invalid-input';
                break;

            case 'mobile':
                this.familyData.mobilePhone = value.replace(/\s+/g, '');
                this.isMobileEdited = true;
                this.detailFlag = false;
                const mobileRegex = /^[+]?[-\d\s]{8,20}$/;
                const isValidMobile = mobileRegex.test(this.familyData.mobilePhone);
                this.showMobileError = !isValidMobile;
                this.mobileInputClass = isValidMobile ? '' : 'invalid-input';
                break;

            case 'phone':
                this.familyData.phone = value.replace(/\s+/g, '');
                this.isPhoneEdited = true;
                this.detailFlag = false;
                const phoneRegex = /^[0-9]{6,15}$/;
                const isValidPhone = phoneRegex.test(this.familyData.phone);
                this.showPhoneError = !isValidPhone;
                this.phoneInputClass = isValidPhone ? '' : 'invalid-input';
                break;

            case 'suburb':
                this.familyData.city = value;
                this.isSuburbEdited = true;
                this.detailFlag = false;
                break;

            case 'state':
                this.familyData.state = value;
                this.isStateEdited = true;
                this.detailFlag = false;
                break;

            case 'postCode':
                this.familyData.postalCode = value;
                this.isPostcodeEdited = true;
                this.detailFlag = false;
                break;

            case 'address':
                this.familyData.street = value;
                this.isStreetEdited = true;
                this.detailFlag = false;
                break;

            case 'language':
                this.familyData.language = value;
                this.isLanguageEdited = true;
                this.detailFlag = false;
                this.showLanguageDualListbox = (value === 'yes');
                break;
        }
    }

    //This function handle the input values of the swiming ability and shirt size of the table data 
    changeDeatilsFortable(event) {
        switch (event.target.name) {
            case 'swim':
                this.tableWrap.swimmingAbility = event.target.value;
                break;

            case 'shirt':
                this.tableWrap.shirtSize = event.target.value;
                break;
        }
    }

    //This function handles the diet requirement values 
    handleChangediet(event) {
        const recordId = event.target.dataset.recordid;
        const selectedValue = event.target.value;
        if (event.target.name === 'dietName') {
            // Find the item in dietForCon with the matching recordId
            let itemToUpdate = this.dietForCon.find(item => item.id == recordId);

            if (itemToUpdate) {
                // Update the dietDescription property of the item
                itemToUpdate.dietDescription = selectedValue;

                // You may want to update dietForCon to trigger reactivity in the template
                this.dietForCon = [...this.dietForCon];
            }
        }
        if (event.target.name === 'dietComment') {
            // Find the item in dietForCon with the matching recordId
            let itemToUpdate = this.dietForCon.find(item => item.id == recordId);

            if (itemToUpdate) {
                // Update the dietComment property of the item
                itemToUpdate.dietComment = selectedValue;
                // You may want to update dietForCon to trigger reactivity in the template
                this.dietForCon = [...this.dietForCon];
            }
        }
    }

    //This function handles the special needs requirements values.
    handleChange(event) {
        // Retrieve the record ID from the dataset of the target element in the event
        let recordId = event.target.dataset.recordid;
        // Retrieve the selected value from the target element in the event
        let selectedValue = event.target.value;
        if (event.target.name === 'speNeedDes') {
            // Find the item in dietForCon with the matching recordId
            let itemToUpdate = this.specialFOrCon.find(item => item.id == recordId);

            if (itemToUpdate) {
                // Update the dietDescription property of the item
                itemToUpdate.specNeedDescription = selectedValue;
                // You may want to update dietForCon to trigger reactivity in the template
                this.specialFOrCon = [...this.specialFOrCon];
            }
        }
        if (event.target.name === 'speNeedCom') {
            // Find the item in dietForCon with the matching recordId
            let itemToUpdate = this.specialFOrCon.find(item => item.id == recordId);

            if (itemToUpdate) {
                // Update the dietComment property of the item
                itemToUpdate.specNeedComment = selectedValue;
                // You may want to update dietForCon to trigger reactivity in the template
                this.specialFOrCon = [...this.specialFOrCon];
            }
        }
    }

    hideSpecialNeedFields = false;
    hideDietFields = false;
    @track isModalOpen = false;
    //This is finction is used to open modal and retrive the data from apex method 
    openModal(event) {
        //Get the the record Id from the dataset of the target element in the event
        this.getConIdFortable = event.target.dataset.id;
        getTableBtnData({ contId: event.target.dataset.id })
            .then(result => {
                //Parse the data comming from the method
                let tableData = JSON.parse(result);
                //Retrive the data from the apex method and assign it to varible
                this.tableWrap.swimmingAbility = tableData.swimmingAbility;
                this.tableWrap.shirtSize = tableData.shirtSize;
                this.tableWrap.dietList = tableData.dietList;
                if (this.tableWrap.dietList != null) {
                    this.dietForCon = this.tableWrap.dietList;
                }
                else {
                    this.hideDietFields = true;
                    this.addButtonVisibleSp = true;
                }
                this.tableWrap.speNeedList = tableData.speNeedList
                if (this.tableWrap.speNeedList != null) {
                    this.specialFOrCon = this.tableWrap.speNeedList
                }
                else {
                    this.hideSpecialNeedFields = true;
                    this.addButtonVisible = true;
                }
            })
            .catch(error => {
            })
        this.isModalOpen = true;
        this.editBtncheck = true;
    }

    closeModal() {
        // to close modal set isModalOpen tarck value as false
        this.isModalOpen = false;
        this.editBtncheck = false;
    }

    //This funtion invoke when click on submit button 
    submitDetails() {
        // to close modal set isModalOpen tarck value as false
        this.waitForRes = true;
        this.tableWrap.dietList = this.dietForCon;
        this.tableWrap.speNeedList = this.specialFOrCon;

        let count = 0;
        if ((this.tableWrap.dietList != undefined || this.tableWrap.dietList != null) && (this.tableWrap.speNeedList != undefined || this.tableWrap.speNeedList != null)) {
            this.tableWrap.dietList.forEach(item => {
                if (item.dietComment == '' || item.dietComment == null) {
                    count += 1;
                }
            })

            this.tableWrap.speNeedList.forEach(item => {
                if (item.specNeedComment == '' || item.specNeedComment == null) {
                    count += 1;
                }
            })
            if (count > 0) {
                this.commentNullError = true;
            }
            else {
                this.commentNullError = false;
            }
        }


        this.waitForRes = true;
        // if(this.commentNullError == false){
        //This method update the data in database 
        updatetableData({ tableJsonData: JSON.stringify(this.tableWrap), contId: this.getConIdFortable })
            .then(result => {
                this.waitForRes = false;
                this.isModalOpen = false;
                this.editBtncheck = false;
                //This function is called to display alert message on save method 
                this.handleAlertClick('Profile Updated Succesfully');
            })
            .catch(error => {
                this.waitForRes = false;
                this.isModalOpen = false;
                this.editBtncheck = false;
            })
        // }
        // else {
        //     this.waitForRes = false; 
        //     this.isModalOpen = true; 
        //     this.editBtncheck = true;   
        // }   
    }
    @track isAlertVisible = false;
    //This function open the alert to show message 
    handleAlertClick(message, type = 'success') {
        this.alertMessage = message;
        this.alertType = type; // 'success' or 'error'
        this.isAlertVisible = true;

        // Optional: Auto-hide after 5 seconds
        setTimeout(() => {
            this.alertMessage = '';
            this.isAlertVisible = false;
        }, 5000);
    }


    addButtonVisible = false;
    //Update the special needs and diet and can add and remove it. 
    addRow() {
        this.addingRow = true;
        ++this.keyIndex;
        var newItem = { id: this.keyIndex, specNeedDescription: '', specNeedComment: '' };
        this.specialFOrCon.push(newItem);
        if (newItem) {
            this.addButtonVisible = false;
            this.hideSpecialNeedFields = false;
        }
    }

    removeRow(event) {
        let id = event.target.accessKey;
        let itemIndex = this.specialFOrCon.findIndex(item => item.id == id);
        if (itemIndex != -1) {
            this.specialFOrCon.splice(itemIndex, 1);
            console.log('---itemIndex ---' + itemIndex);
        }
        if (itemIndex <= 0) {
            this.addButtonVisible = true;
        }
        if (id.length > 10) {
            this.tableWrap.speNeedDelete.push({ id: id });
        }
    }


    addButtonVisibleSp = false;
    addRowDiet() {
        ++this.keyIndexdiet;
        var newItemDiet = { id: this.keyIndexdiet, dietDescription: '', dietComment: '' };
        this.dietForCon.push(newItemDiet);
        if (newItemDiet) {
            this.addButtonVisibleSp = false;
            this.hideDietFields = false;
        }
    }

    removeRowDiet(event) {
        let id = event.target.accessKey;
        let itemIndex = this.dietForCon.findIndex(item => item.id == id);
        if (itemIndex != -1) {
            this.dietForCon.splice(itemIndex, 1);
        }
        if (itemIndex <= 0) {
            this.addButtonVisibleSp = true;
        }
        if (id.length > 10) {
            this.tableWrap.speNeedDelete.push({ id: id });
        }
    }

    //Handle the input value of the reason and apply validation if the reason is empty
    reasonHandler(event) {
        this.reason = event.target.value;
        if (this.reason !== '--None--') {
            this.checkReqReason = false;
        }
    }

    //Handle input value of the subject and apply validation if the reason is empty
    subjectHandler(event) {
        this.subject = event.target.value;
        if (this.subject != undefined && this.subject != '') {
            this.checkReqSub = false;
        }
    }

    //Handle the input value of details and apply validation if the detail is empty
    detailsHandler(event) {
        this.details = event.target.value;
        if (this.details != undefined && this.details != '') {
            this.checkReqdetail = false;
        }
    }

    checkReqReason = false;
    checkReqSub = false;
    checkReqdetail = false;

    submitHandler() {
        if (this.reason == undefined || this.reason == '--None--' || this.subject.trim() == undefined || this.subject == '' || this.details == undefined || this.details.trim() == '') {
            if (this.reason == undefined || this.reason == '--None--') {
                this.checkReqReason = true;
            }
            if (this.subject.trim() == undefined || this.subject.trim() == '') {
                this.checkReqSub = true;
            }
            if (this.details.trim() == undefined || this.details.trim() == '') {
                this.checkReqdetail = true;
            }
        }
        else {
            this.waitForRes = true;
            //This method create case and update fields in database 
            createCase({ subject: this.subject, details: this.details, reason: this.reason, userId: this.storeSessionUserId })
                .then(result => {
                    if (result != '' || result != undefined) {

                        if (result.includes('Your message has')) {
                            //This funtion call the finction and display alert message.
                            this.handleAlertClick('Your message has been received. Someone will contact you shortly.');
                            //Make the input field as empty
                            this.details = '';
                            this.subject = '';
                            this.reason = '--None--';
                            this.template.querySelector('[name ="reason"]').selectedIndex = 0;
                            //This will make the detials field as empty
                            this.template.querySelector('[name ="details"]').value = '';
                        }
                    }
                    this.waitForRes = false;
                })
                .catch(error => {
                    //Here we handle the details, reason, subject
                    this.details = '';
                    this.subject = '';
                    this.reason = '--None--';
                    this.template.querySelector('[name ="reason"]').selectedIndex = 0;
                    this.template.querySelector('[name ="details"]').value = '';
                    this.waitForRes = false;
                })
        }
    }

    // Getters for conditional rendering
    get isDetailsTab() {
        return this.activeTab === 'details';
    }

    get isFamilyTab() {
        return this.activeTab === 'family';
    }

    get isPreferencesTab() {
        return this.activeTab === 'preferences';
    }

    // Options for dropdowns and radio groups
    get languageOptions() {
        return [
            { label: 'Yes', value: 'yes' },
            { label: 'No', value: 'no' }
        ];
    }

    get identityOptions() {
        return [
            { label: 'Yes', value: 'yes' },
            { label: 'No', value: 'no' }
        ];
    }

    get stateOptions() {
        return [
            { label: 'ACT', value: 'ACT' },
            { label: 'NSW', value: 'NSW' },
            { label: 'NT', value: 'NT' },
            { label: 'QLD', value: 'QLD' },
            { label: 'SA', value: 'SA' },
            { label: 'TAS', value: 'TAS' },
            { label: 'VIC', value: 'VIC' },
            { label: 'WA', value: 'WA' },
        ];
    }


    @track activeTab = 'details';

    // Computed properties for preferences tab radio buttons
    get photoVideo1No() {
        return !this.familyData.mediaOptInTakeVideoPhotos;
    }

    get photoVideo2No() {
        return !this.familyData.mediaOptInShareParticipants;
    }

    @track permissionflag = true;
    // Event handlers for preferences tab
    handlePhotoVideoPermission1(event) {
        this.familyData.mediaOptInTakeVideoPhotos = event.target.value === 'true';
        console.log('Photo/Video Permission 1 changed:', this.familyData.mediaOptInTakeVideoPhotos);
        this.permissionflag = false;
    }

    handlePhotoVideoPermission2(event) {
        this.familyData.mediaOptInShareParticipants = event.target.value === 'true';
        console.log('Photo/Video Permission 2 changed:', this.familyData.mediaOptInShareParticipants);
        this.permissionflag = false;
    }

    handlePreferredLocationChange(event) {
        const locationValue = event.target.value;
        const isChecked = event.target.checked;
        this.permissionflag = false;

        // Update selected state in preferredEventOptions
        this.preferredEventOptions = this.preferredEventOptions.map(location => {
            if (location.value === locationValue) {
                return { ...location, selected: isChecked };
            }
            return location;
        });

        // Rebuild selectedPreferredLocations fresh
        this.selectedPreferredLocations = this.preferredEventOptions
            .filter(location => location.selected)
            .map(location => location.value);

        console.log('Updated preferred locations:', this.selectedPreferredLocations);
    }


    handleFamilyInterestChange(event) {
        const interestValue = event.target.value;
        const isChecked = event.target.checked;
        this.permissionflag = false;

        // Update familyInterestOptions immutably
        this.familyInterestOptions = this.familyInterestOptions.map(interest => {
            if (interest.value === interestValue) {
                return { ...interest, selected: isChecked };
            }
            return interest;
        });

        // Sync selectedFamilyInterest with checked values only
        this.selectedFamilyInterest = this.familyInterestOptions
            .filter(interest => interest.selected)
            .map(interest => interest.value);

        console.log('Updated family interests:', JSON.stringify(this.selectedFamilyInterest));
    }

    saveFamilyPreferences() {
        console.log('Saving preferences data...');
        this.waitForRes = true;

        // Update familyData object with current selections
        this.familyData.preferredEventLocations = this.selectedPreferredLocations.join(';');
        this.familyData.familyInterest = this.selectedFamilyInterest.join(';');
        this.familyData.videoCampSharing = this.selectedTakePhotos;
        this.familyData.videoPublicSharing = this.selectedSharePublic;

        console.log(this.familyData.mediaOptInTakeVideoPhotos);
        console.log(this.familyData.mediaOptInShareParticipants);
        console.log(this.familyData.preferredEventLocations);
        console.log(this.familyData.familyInterest);

        console.log('Preferences data to save:', {
            mediaOptInTakeVideoPhotos: this.familyData.videoCampSharing,
            mediaOptInShareParticipants: this.familyData.videoPublicSharing,
            preferredEventLocations: this.familyData.preferredEventLocations,
            familyInterest: this.familyData.familyInterest
        });
        const payload = {
            ...this.familyData,
            videoCampSharing: this.selectedTakePhotos ? 'Yes' : 'No',
            videoPublicSharing: this.selectedSharePublic ? 'Yes' : 'No'
        };

        console.table('data for apex-> ', JSON.stringify(this.familyData));
        this.permissionflag = true;
        // Use the existing savefamilyData method which will be updated to handle preferences
        saveFamilyPreferences({
            jsonData: JSON.stringify(payload),
            recUserId: this.storeSessionUserId
        })
            .then(result => {
                console.log('Preferences saved successfully:', JSON.stringify(result));
                this.waitForRes = false;
                this.getProfileData();
                this.showAlert('Success', 'Your preferences have been saved successfully!', 'utility:success');
                this.handleAlertClick('Your preferences have been saved successfully!', 'success');
            })
            .catch(error => {
                console.error('Error saving preferences:', error);
                this.waitForRes = false;
                this.showAlert('error', 'There was an error saving your preferences. Please try again.', 'utility:error');
            });
    }

    renderedCallback() {
        // Apply border to the active tab on initial render
        const tabs = this.template.querySelectorAll('.slds_customAnchor span');
        tabs.forEach(tab => {
            const tabName = tab.parentElement.dataset.tab;
            tab.style.borderBottom = (tabName === this.activeTab) ? '3px solid #001F34' : 'none';
        });
    }

    handleTabClick(event) {
        const selectedTab = event.currentTarget.dataset.tab;
        this.activeTab = selectedTab;

        const tabs = this.template.querySelectorAll('.slds_customAnchor span');
        tabs.forEach(tab => {
            tab.style.borderBottom = 'none';
        });

        const activeSpan = event.currentTarget.querySelector('span');
        if (activeSpan) {
            activeSpan.style.borderBottom = '3px solid #001F34';
        }
    }
    @track selectedIdentity = 'no'; // default

    handleRadioChange(event) {
        this.selectedIdentity = event.target.value;
        this.isIdentityEdited = true;
        this.detailFlag = false;


        if (this.selectedIdentity === 'yes') {
            this.isYesChecked = true;
            this.isNoChecked = false;
            this.familyData.isLander = true;
        } else {
            this.isYesChecked = false;
            this.isNoChecked = true;
            this.familyData.isLander = false;
        }
    }

    // New method to handle family member toggle from the contact list
async toggleMemberFromList(event) {
    console.log('🔄 Toggling member from contact list');
    const memberId = event.currentTarget.dataset.id;
    console.log('Member ID:', memberId);

    // Find the card element
    const cardElement = event.currentTarget.closest('.family-member-card');

    if (this.familyData.contactList && this.familyData.contactList.length > 0) {
        for (let member of this.familyData.contactList) {
            if (member.Id === memberId) {
                console.log('**', JSON.stringify(member));
                member.isExpanded = !member.isExpanded;
                try {
                    member.specialneeds = await this.specialandDietneeds(member.Id);
                } catch (error) {
                    console.error('❌ Failed fetching needs:', error);
                }
                const speList = member.specialneeds?.speNeedList || [];
                const dietList = member.specialneeds?.dietList || [];
                const adList = member.specialneeds?.adList || [];
                member.needList = speList;
                member.dietList = dietList;
                member.adList = adList;

                console.log(`✅ Member ${member.Name} expanded:`, member.isExpanded);

                if (cardElement) {
                    if (member.isExpanded) {
                        cardElement.classList.add('expanded');
                        console.log('✅ Added expanded class');
                        setTimeout(() => {
                            this.initializeMemberForm(memberId);
                            this.validateMemberForm(memberId);
                        }, 100);
                    } else {
                        cardElement.classList.remove('expanded');
                        console.log('✅ Removed expanded class');
                    }
                }
                break; // stop looping once the member is found
            }
        }
    }
}


    // Toggle individual family member expansion (sample data)
    toggleMember(event) {
        console.log('🔄 Toggling sample member');
        const memberId = event.currentTarget.dataset.id;

        // Find the card element
        const cardElement = event.currentTarget.closest('.family-member-card');

        this.familyMembers = this.familyMembers.map(member => {
            if (member.id === memberId) {
                member.isOpen = !member.isOpen;
                console.log(`✅ Sample member ${member.name} expanded:`, member.isOpen);

                // Apply expanded class immediately - this is critical for styling
                if (cardElement) {
                    if (member.isOpen) {
                        cardElement.classList.add('expanded');
                        console.log('✅ Added expanded class to sample member');
                    } else {
                        cardElement.classList.remove('expanded');
                        console.log('✅ Removed expanded class from sample member');
                    }
                }
            }
            return member;
        });
    }

    // Handle member form field changes
    handleMemberFieldChange = (event) => {
        let memberId, fieldName, value;

        // Handle both regular input and lightning-input components
        if (event.target.dataset && event.target.dataset.memberId) {
            // Regular input/select elements
            memberId = event.target.dataset.memberId;
            fieldName = event.target.dataset.field;
            value = event.target.value;
        } else if (event.detail && event.detail.value !== undefined) {
            // Lightning input components
            memberId = event.currentTarget.dataset.memberId;
            fieldName = event.currentTarget.dataset.field;
            value = event.detail.value;
        } else {
            console.warn('Unable to determine field change details');
            return;
        }

        console.log('Member field change:', { memberId, fieldName, value });

        if (this.familyData.contactList && this.familyData.contactList.length > 0) {
            this.familyData.contactList = this.familyData.contactList.map(member => {
                if (member.Id === memberId) {
                    member.disable = false;
                    switch (fieldName) {
                        case 'preferredName':
                            member.Preferred_First_Name__c = value;
                            break;
                        case 'birthdate':
                            member.Birthdate = value;
                            break;
                        case 'shirtSize':
                            member.Shirt_Size__c = value;
                            break;
                    }

                    // Validate form after field change
                    setTimeout(() => {
                        this.validateMemberForm(memberId);
                    }, 100);
                }
                return member;
            });
        }
    }

    // Validate required fields for a specific member
    validateMemberForm(memberId) {
        const birthdateInput = this.template.querySelector(`lightning-input[data-member-id="${memberId}"][data-field="birthdate"]`);
        const shirtSizeSelect = this.template.querySelector(`select[data-member-id="${memberId}"][data-field="shirtSize"]`);
        const saveButton = this.template.querySelector(`button[data-member-id="${memberId}"]`);

        // Check dietary requirements using data attributes instead of name
        const foodAllergiesRadio = this.template.querySelector(`input[data-member-id="${memberId}"][data-field="foodAllergies"]:checked`);
        const nonFoodAllergiesRadio = this.template.querySelector(`input[data-member-id="${memberId}"][data-field="nonFoodAllergies"]:checked`);
        const healthCareRadio = this.template.querySelector(`input[data-member-id="${memberId}"][data-field="healthCare"]:checked`);

        // Get the member to check existing values
        const member = this.familyData.contactList?.find(m => m.Id === memberId);
        const birthdateValue = birthdateInput?.value || member?.Birthdate;

        const isValid = birthdateValue && foodAllergiesRadio && nonFoodAllergiesRadio && healthCareRadio;

        // Update button disabled state
        if (saveButton) {
            saveButton.disabled = !isValid;
        }

        // Find the member and update the validation state
        if (this.familyData.contactList && this.familyData.contactList.length > 0) {
            this.familyData.contactList = this.familyData.contactList.map(memberObj => {
                if (memberObj.Id === memberId) {
                    memberObj.isFormValid = isValid;
                }
                return memberObj;
            });
        }

        return isValid;
    }
    removeAdditionalRequirement(event) {
        const memberId = event.target.dataset.memberId;
        const reqId = event.target.dataset.reqId;

        let memberIndex = this.members.findIndex(m => m.Id === memberId);
        if (memberIndex !== -1) {
            this.members[memberIndex].hasAdditionalRequirements =
                this.members[memberIndex].hasAdditionalRequirements.filter(req => req.id !== reqId);
        }
    }


    // Check if save button should be enabled for a specific member
    isSaveEnabledForMember(memberId) {
        const member = this.familyData.contactList?.find(m => m.Id === memberId);
        return member?.isFormValid || false;
    }

    // Get CSS class for save button based on validation state
    getSaveButtonClass(member) {
        const baseClass = 'save-changes-btn';
        const disabledClass = member?.isFormValid ? '' : ' save-changes-btn-disabled';
        return baseClass + disabledClass;
    }

    // Check if save button should be disabled
    isSaveDisabledForMember(member) {
        return !member?.isFormValid;
    }

    // Handle care requirements radio button changes
    handleCareRadioChange = (event) => {
        const memberId = event.target.dataset.memberId;
        const fieldName = event.target.dataset.field;
        const value = event.target.value;

        console.log('Care radio change:', { memberId, fieldName, value });

        if (this.familyData.contactList && this.familyData.contactList.length > 0) {
            this.familyData.contactList = this.familyData.contactList.map(member => {
                if (member.Id === memberId) {
                    member.disable = false;
                    switch (fieldName) {
                        case 'foodAllergies':
                            member.hasFoodAllergies = (value === 'yes');
                            if (!member.foodAllergies) {
                                member.foodAllergies = [];
                            }
                            break;
                        case 'nonFoodAllergies':
                            member.hasNonFoodAllergies = (value === 'yes');
                            if (!member.nonFoodAllergies) {
                                member.nonFoodAllergies = [];
                            }
                            break;
                        case 'healthCare':
                            member.hasHealthCare = (value === 'yes');
                            break;
                    }
                }
                //new code....
                return member;
            });

            // Validate form after radio change
            setTimeout(() => {
                this.validateMemberForm(memberId);
            }, 100);
        }
    }

    // Add food allergy
    addFoodAllergy = (event) => {
        const memberId = event.target.dataset.memberId;

        // Simple prompt for demo - in real implementation you'd use a modal
        const allergyName = prompt('Enter food allergy:');
        if (allergyName && allergyName.trim()) {
            if (this.familyData.contactList && this.familyData.contactList.length > 0) {
                this.familyData.contactList = this.familyData.contactList.map(member => {
                    if (member.Id === memberId) {
                        if (!member.foodAllergies) {
                            member.foodAllergies = [];
                        }
                        const newAllergy = {
                            id: Date.now() + Math.random(), // Simple ID generation
                            name: allergyName.trim()
                        };
                        member.foodAllergies.push(newAllergy);
                        member.hasFoodAllergies = true;
                    }
                    return member;
                });
            }
        }
    }

    // Remove food allergy
    removeFoodAllergy = (event) => {
        const memberId = event.target.dataset.memberId;
        const allergyId = event.target.dataset.allergyId;

        if (this.familyData.contactList && this.familyData.contactList.length > 0) {
            this.familyData.contactList = this.familyData.contactList.map(member => {
                if (member.Id === memberId && member.foodAllergies) {
                    member.foodAllergies = member.foodAllergies.filter(allergy => allergy.id != allergyId);
                    // Don't set hasFoodAllergies to false - it represents the radio button selection, not the presence of allergies
                }
                return member;
            });
        }
    }

    // Add non-food allergy
    addNonFoodAllergy = (event) => {
        const memberId = event.target.dataset.memberId;

        const allergyName = prompt('Enter non-food allergy:');
        if (allergyName && allergyName.trim()) {
            if (this.familyData.contactList && this.familyData.contactList.length > 0) {
                this.familyData.contactList = this.familyData.contactList.map(member => {
                    if (member.Id === memberId) {
                        if (!member.nonFoodAllergies) {
                            member.nonFoodAllergies = [];
                        }
                        const newAllergy = {
                            id: Date.now() + Math.random(),
                            name: allergyName.trim()
                        };
                        member.nonFoodAllergies.push(newAllergy);
                        member.hasNonFoodAllergies = true;
                    }
                    return member;
                });
            }
        }
    }

    // Remove non-food allergy
    removeNonFoodAllergy = (event) => {
        const memberId = event.target.dataset.memberId;
        const allergyId = event.target.dataset.allergyId;

        if (this.familyData.contactList && this.familyData.contactList.length > 0) {
            this.familyData.contactList = this.familyData.contactList.map(member => {
                if (member.Id === memberId && member.nonFoodAllergies) {
                    member.nonFoodAllergies = member.nonFoodAllergies.filter(allergy => allergy.id != allergyId);
                    // Don't set hasNonFoodAllergies to false - it represents the radio button selection, not the presence of allergies
                }
                return member;
            });
        }
    }

    // Modal Methods
    openAllergyModal = (event) => {
        const memberId = event.target.dataset.memberId;
        const allergyType = event.target.dataset.allergyType;

        this.currentMemberId = memberId;
        this.currentAllergyType = allergyType;

        // Set modal content based on type
        if (allergyType === 'food') {
            this.modalTitle = 'Add Food Allergy or Dietary Requirement';
            this.modalFieldLabel = 'Food Allergy/Dietary Requirement';
            this.modalPlaceholder = 'e.g., Peanuts, Gluten-free, Dairy-free...';
            this.modalType = 'Food Allergy';
        } else if (allergyType === 'nonfood') {
            this.modalTitle = 'Add Non-Food Related Allergy';
            this.modalFieldLabel = 'Non-Food Allergy';
            this.modalPlaceholder = 'e.g., Latex, Pollen, Pet dander...';
            this.modalType = 'Non-Food Allergy';
        } else if (allergyType === 'requirements') {
            this.modalTitle = 'Add Additional Care Requirement';
            this.modalFieldLabel = 'Requirement';
            this.modalPlaceholder = 'e.g., Wheelchair access, Assistance with medication...';
            this.modalType = 'Additional Requirement';
        }

        // Reset form fields
        this.newAllergyName = '';
        this.newAllergyComments = '';

        // Show modal
        this.showModal = true;
    }


    closeModal = () => {
        this.showModal = false;
        this.newAllergyName = '';
        this.newAllergyComments = '';
        this.currentMemberId = '';
        this.currentAllergyType = '';
    }

    handleAllergyNameChange = (event) => {
        this.newAllergyName = event.target.value;
        this.disale = false;
    }

    handleAllergyCommentsChange = (event) => {
        this.newAllergyComments = event.target.value;
    }

    // Add new allergy from modal
    addNewAllergy = () => {
        if (!this.newAllergyName || !this.newAllergyName.trim()) {
            return;
        }

        if (this.familyData.contactList && this.familyData.contactList.length > 0) {
            this.familyData.contactList = this.familyData.contactList.map(member => {
                if (member.Id === this.currentMemberId) {
                    const newAllergy = {
                        id: Date.now() + Math.random(),
                        name: this.newAllergyName.trim(),
                        comments: this.newAllergyComments.trim()
                    };

                    if (this.currentAllergyType === 'food') {
                        if (!member.foodAllergies) {
                            member.foodAllergies = [];
                        }
                        member.foodAllergies.push(newAllergy);
                        member.hasFoodAllergies = true;

                    } else if (this.currentAllergyType === 'nonfood') {
                        if (!member.nonFoodAllergies) {
                            member.nonFoodAllergies = [];
                        }
                        member.nonFoodAllergies.push(newAllergy);
                        member.hasNonFoodAllergies = true;

                    } else if (this.currentAllergyType === 'requirements') {
                        if (!member.healthCare) {
                            member.healthCare = [];
                        }
                        member.healthCare.push(newAllergy);
                        member.hasHealthCare = true;
                    }
                }
                return member;
            });
        }

        // Close modal after adding
        this.closeModal();
    }

    // Prevent modal from closing when clicking inside
    stopPropagation = (event) => {
        event.stopPropagation();
    }
    @track disale = true;
    // Computed property for add button state   
    get isAddButtonDisabled() {
        return !this.newAllergyName;
    }

    // Initialize member data with default values
    initializeMemberData(members) {
        return members.map(member => {
            // const url =`https://campquality--amitdev1.sandbox.file.force.com/sfc/servlet.shepherd/version/renditionDownload?rendition=THUMB720BY480&${}`;
            return {
                ...member,
                dietList: this.getMemberDietList(member.Id),
                isExpanded: false,
                hasFoodAllergies: false,
                hasNonFoodAllergies: false,
                hasHealthCare: false,
                foodAllergies: [],
                nonFoodAllergies: [],
                // Add computed properties for radio button group names
                foodAllergiesGroupName: `foodAllergies_${member.Id}`,
                nonFoodAllergiesGroupName: `nonFoodAllergies_${member.Id}`,
                healthCareGroupName: `healthCare_${member.Id}`,
                // Profile image properties
                // profileImageUrl: null,
                fileInputId: `fileInput_${member.Id}`,
                saveBtn: true,//new field  
            };
        });
    }
    handleDragOver(event) {
        event.preventDefault();
        event.currentTarget.classList.add('active');
    }

    handleDragLeave(event) {
        event.currentTarget.classList.remove('active');
    }

    handleDrop(event) {
        event.preventDefault();
        const file = event.dataTransfer.files[0];
        const memberId = event.currentTarget.dataset.memberId;

        if (file && memberId) {
            console.log('File dropped:', file.name, 'for member:', memberId);

            // Reuse same validation logic as file input
            if (!file.type.startsWith('image/')) {
                this.showAlert('error', 'Please drop a valid image file.', 'utility:error');
                return;
            }

            const maxSize = 5 * 1024 * 1024; // 5MB
            if (file.size > maxSize) {
                this.showAlert('error', 'File size must be less than 5MB.', 'utility:error');
                return;
            }

            this.uploadProfileImage(file, memberId);
        }

        event.currentTarget.classList.remove('active');
    }


    // Handle image upload button click
    handleImageUpload(event) {
        // 1. Use event.currentTarget to reliably get the button element
        const memberId = event.currentTarget.dataset.memberId;
        console.log('Handle image upload for member:', memberId);

        // 2. Select the input using its data attribute, which is more reliable than an ID.
        // This looks for an input element that has a data-member-id matching the one from the clicked button.
        const fileInput = this.template.querySelector(`input[data-member-id="${memberId}"]`);

        console.log('File input element:', fileInput);
        if (fileInput) {
            fileInput.click(); // This will now correctly trigger the hidden file input
        } else {
            console.error('Could not find a matching file input for member ID:', memberId);
        }
    }

    // Handle file selection from file input
    handleFileSelected = (event) => {
        const file = event.target.files[0];
        const memberId = event.target.dataset.memberId;

        if (file && memberId) {
            console.log('File selected:', file.name, 'for member:', memberId);

            // Validate file type
            if (!file.type.startsWith('image/')) {
                this.showAlert('error', 'Please select a valid image file.', 'utility:error');
                return;
            }

            // Validate file size (limit to 5MB)
            const maxSize = 5 * 1024 * 1024; // 5MB
            if (file.size > maxSize) {
                this.showAlert('error', 'File size must be less than 5MB.', 'utility:error');
                return;
            }

            this.uploadProfileImage(file, memberId);
        }
    }
    showAlert(title, message, variant) {
        const toastEvent = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(toastEvent);
    }

    // Upload profile image to Salesforce (Placeholder until custom objects are available)
    uploadProfileImage(file, memberId) {
        console.log('Profile image upload selected:', file.name, 'for member:', memberId);

        // Temporary placeholder - show a message that the feature is coming soon
        this.showAlert('info', 'Profile image upload feature is coming soon! Please contact your administrator to set up the required custom objects.', 'utility:info');

        // For demo purposes, we can show a placeholder image
        // In the future, this will upload to Salesforce
    }

    // Update member's profile image URL in the data
    updateMemberImageUrl(memberId, imageUrl) {
        if (this.familyData.contactList && this.familyData.contactList.length > 0) {
            this.familyData.contactList = this.familyData.contactList.map(member => {
                if (member.Id === memberId) {
                    return {
                        ...member,
                        profileImageUrl: imageUrl
                    };
                }
                return member;
            });
        }
    }

    // Load profile images for all family members (Commented out until custom objects are available)
    loadProfileImagesForMembers() {
        if (!this.familyData.contactList || this.familyData.contactList.length === 0) {
            return;
        }

        console.log('Profile image loading will be available once custom objects are set up');
        // Future implementation will load images from Salesforce
    }

    // Load profile image for a specific family member (Placeholder)
    loadMemberProfileImage(memberId) {
        console.log('Profile image loading for member', memberId, 'will be available once custom objects are set up');
        // Future implementation will call getProfileImage Apex method
    }

    // Prevent dropdown from closing when clicking inside expanded section
    preventBubbling = (event) => {
        event.stopPropagation();
    }

    // CLEAN METHOD: Save changes for a specific family member (separated from Details tab)
    saveMemberChanges = (event) => {
        // Prevent dropdown from closing
        event.preventDefault();
        event.stopPropagation();
        const memberId = event.target.dataset.memberId;
        console.log('=== SAVING FAMILY MEMBER DATA ===');
        console.log('Family Member ID:', memberId);

        // Find the member data
        const member = this.familyData.contactList.find(m => m.Id === memberId);
        if (!member) {
            this.handleAlertClick('Family member not found', 'error');
            return;
        }
        // Get form values
        const birthdateInput = this.template.querySelector(`lightning-input[data-member-id="${memberId}"][data-field="birthdate"]`);
        const shirtSizeSelect = this.template.querySelector(`select[data-member-id="${memberId}"][data-field="shirtSize"]`);
        const preferredNameInput = this.template.querySelector(`input[data-member-id="${memberId}"][data-field="preferredName"]`);
        // Validate dietary requirements (keeping these for UI validation only)
        const foodAllergiesRadio = this.template.querySelector(`input[data-member-id="${memberId}"][data-field="foodAllergies"]:checked`);
        const nonFoodAllergiesRadio = this.template.querySelector(`input[data-member-id="${memberId}"][data-field="nonFoodAllergies"]:checked`);
        const healthCareRadio = this.template.querySelector(`input[data-member-id="${memberId}"][data-field="healthCare"]:checked`);
        // Get the values
        const birthdateValue = birthdateInput?.value;
        const shirtSizeValue = shirtSizeSelect?.value || '';
        const preferredNameValue = preferredNameInput?.value || '';
        const valid = this.validateMemberForm(memberId);
        const imageData = '';
        if (!valid) {
            member.isValid = true;
            this.disableSavebtn = true;
            return;
        }
        // Validate required fields
        if (!birthdateValue || !foodAllergiesRadio || !nonFoodAllergiesRadio || !healthCareRadio) {
            this.handleAlertClick('Please fill in all required fields', 'error');
            return;
        }
        // Validate Contact ID
        if (!memberId || memberId.length !== 18) {
            this.handleAlertClick('Invalid family member ID. Please refresh and try again.', 'error');
            return;
        }
        this.waitForRes = true;

        // Build clean family member data object
        const familyMemberData = {
            preferredFirstName: preferredNameValue,
            shirtSize: shirtSizeValue,
            birthdate: birthdateValue,
            foodAllergies: foodAllergiesRadio.value,
            nonFoodAllergies: nonFoodAllergiesRadio.value,
            healthCare: healthCareRadio.value,
            imageData: member.imageData,
            filename: member.fileName
        };
        console.log('Family Member Data to save:', JSON.stringify(familyMemberData, null, 2));
        // Call the NEW dedicated family member update method
        updateFamilyMemberData({
            familyMemberJsonData: JSON.stringify(familyMemberData),
            familyMemberContactId: memberId
        })
            .then(() => {
                return saveProfileImage({
                    conId: memberId,
                    imageBlob: familyMemberData.imageData,
                    filename: familyMemberData.filename
                });
            })
            .then((result) => {
                console.log('✅ File URL:', result);
                // this.familyData.contactList = this.familyData.contactList.map(m =>
                //     m.Id === memberId ? { ...m, previewUrl: result } : m
                // );
                this.handleAlertClick('Family member details updated successfully', 'success');
            })
            .catch(error => {
                console.error('Error:', error);
                this.handleAlertClick('Error saving family member.', 'error');
            }).finally(() => {
                this.waitForRes = false;
            });

    }

    // Helper method to get diet list for a specific member
    getMemberDietList(memberId) {
        // Check for dietary requirements from the form
        const dietList = [];
        // Get diet-related form elements for this member
        const dietRadios = this.template.querySelectorAll(`input[name="foodAllergies_${memberId}"]:checked`);
        const additionalDietInfo = this.template.querySelector(`input[data-member-id="${memberId}"][data-field="additionalDietInfo"]`);
        if (dietRadios.length > 0) {
            dietRadios.forEach(radio => {
                if (radio.value === 'yes' && additionalDietInfo?.value) {
                    dietList.push({
                        dietDescription: additionalDietInfo.value,
                        dietComment: '',
                        id: '',
                        recordId: ''
                    });
                }
            });
        }
        return dietList;
    }

    // Helper method to get special needs list for a specific member
    getMemberSpecialNeedsList(memberId) {
        // Check for special needs from the form
        const speNeedList = [];

        // Get special needs related form elements for this member
        const specialNeedsRadios = this.template.querySelectorAll(`input[name="specialNeeds_${memberId}"]:checked`);
        const additionalSpecialInfo = this.template.querySelector(`input[data-member-id="${memberId}"][data-field="additionalSpecialInfo"]`);

        if (specialNeedsRadios.length > 0) {
            specialNeedsRadios.forEach(radio => {
                if (radio.value === 'yes' && additionalSpecialInfo?.value) {
                    speNeedList.push({
                        specNeedDescription: additionalSpecialInfo.value,
                        specNeedComment: '',
                        id: '',
                        recordId: ''
                    });
                }
            });
        }

        return speNeedList;
    }

    // Helper method to refresh family data after save
    refreshFamilyData() {
        console.log('Refreshing family data from server to verify save...');

        // Store current data for comparison
        const currentContactList = this.familyData.contactList ? [...this.familyData.contactList] : [];

        // Call the original data fetch method to refresh the data
        this.getProfileData()
            .then(() => {
                console.log('Family data refreshed from server');
                console.log('Updated contact list:', this.familyData.contactList);

                // Compare old vs new data to verify the save
                if (currentContactList.length > 0 && this.familyData.contactList) {
                    currentContactList.forEach(oldMember => {
                        const newMember = this.familyData.contactList.find(m => m.Id === oldMember.Id);
                        if (newMember) {
                            console.log(`Data comparison for ${newMember.Name}:`, {
                                old: {
                                    Birthdate: oldMember.Birthdate,
                                    Shirt_Size__c: oldMember.Shirt_Size__c,
                                    Preferred_First_Name__c: oldMember.Preferred_First_Name__c
                                },
                                new: {
                                    Birthdate: newMember.Birthdate,
                                    Shirt_Size__c: newMember.Shirt_Size__c,
                                    Preferred_First_Name__c: newMember.Preferred_First_Name__c
                                }
                            });
                        }
                    });
                }
            })
            .catch(error => {
                console.error('Error refreshing family data:', error);
            });

        // Also refresh the table data
        this.fetchTableData();
    }

    // Initialize member form with existing data
    initializeMemberForm(memberId) {
        const member = this.familyData.contactList?.find(m => m.Id === memberId);
        if (!member) {
            console.warn('Member not found for ID:', memberId);
            return;
        }
        console.log('Member ->', JSON.stringify(member));
        member.disable = true;
        const url = `https://campquality--amitdev1.sandbox.file.force.com/sfc/servlet.shepherd/version/renditionDownload?rendition=THUMB720BY480&versionId=${member.ContentDocumentLinks.records[0].ContentDocument.LatestPublishedVersionId}`;
        console.log('Profile image URL:', url);
        member.previewUrl = url; // S
        member.profileImageUrl = url;
        console.log('Initializing form for member:', {
            memberId: memberId,
            member: { ...member, saveBtn: true },
            preferredName: member.Preferred_First_Name__c,
            birthdate: member.Birthdate,
            shirtSize: member.Shirt_Size__c,
            // saveBtn:true

        });

        // Set birthdate field
        const birthdateInput = this.template.querySelector(`lightning-input[data-member-id="${memberId}"][data-field="birthdate"]`);
        if (birthdateInput && member.Birthdate) {
            // Convert date format for HTML input type="date" (expects YYYY-MM-DD)
            let dateValue = member.Birthdate;

            if (dateValue.includes('-')) {
                const parts = dateValue.split('-');
                if (parts[0].length === 4) {
                    // Already in YYYY-MM-DD format
                    dateValue = member.Birthdate;
                } else {
                    // DD-MM-YYYY format
                    dateValue = `${parts[2]}-${parts[1].padStart(2, '0')}-${parts[0].padStart(2, '0')}`;
                }
            } else if (dateValue.includes('/')) {
                // Handle MM/DD/YYYY or DD/MM/YYYY format
                const parts = dateValue.split('/');
                if (parts.length === 3) {
                    // Assume DD/MM/YYYY format
                    dateValue = `${parts[2]}-${parts[1].padStart(2, '0')}-${parts[0].padStart(2, '0')}`;
                }
            }

            birthdateInput.value = dateValue;
        }

        // Set shirt size field
        const shirtSizeSelect = this.template.querySelector(`select[data-member-id="${memberId}"][data-field="shirtSize"]`);
        if (shirtSizeSelect && member.Shirt_Size__c) {
            shirtSizeSelect.value = member.Shirt_Size__c;
        }

        // Set preferred name field
        const preferredNameInput = this.template.querySelector(`input[data-member-id="${memberId}"][data-field="preferredName"]`);
        if (preferredNameInput) {
            preferredNameInput.value = member.Preferred_First_Name__c || member.Name || '';
        }

        // Initialize radio buttons to default "No" if not set
        const foodAllergiesNo = this.template.querySelector(`input[name="foodAllergies_${memberId}"][value="no"]`);
        const nonFoodAllergiesNo = this.template.querySelector(`input[name="nonFoodAllergies_${memberId}"][value="no"]`);
        const healthCareNo = this.template.querySelector(`input[name="healthCare_${memberId}"][value="no"]`);
        const btn = this.template.querySelector(`.save-changes-btn[data-member-id="${memberId}"]`);
        console.log('-->', btn);
        btn.setAttribute('disabled', true);
        console.log('===> ', btn);
        if (foodAllergiesNo) foodAllergiesNo.checked = true;
        if (nonFoodAllergiesNo) nonFoodAllergiesNo.checked = true;
        if (healthCareNo) healthCareNo.checked = true;
    }

    // Validate all visible member forms
    validateAllMemberForms() {
        if (this.familyData.contactList) {
            this.familyData.contactList.forEach(member => {
                if (member.isExpanded) {
                    setTimeout(() => {
                        this.initializeMemberForm(member.Id);
                        this.validateMemberForm(member.Id);
                    }, 100);
                }
            });
        }
    }

    // Get shirt size options for the dropdown with proper selection
    get shirtSizeOptions() {
        const options = this.shirtOptions;
        return options.map(option => ({
            ...option,
            selected: false
        }));
    }

    // Debug getters for template
    get familyDataExists() {
        return !!this.familyData;
    }

    get contactListExists() {
        return !!(this.familyData && this.familyData.contactList);
    }

    get contactListLength() {
        if (this.familyData && this.familyData.contactList && Array.isArray(this.familyData.contactList)) {
            return this.familyData.contactList.length;
        }
        return 0;
    }

    get sampleMembersLength() {
        return this.familyMembers ? this.familyMembers.length : 0;
    }

    // ===== Undo helpers (dirty getters) =====
    get isEmailDirty() {
        console.log('isEmailDirty called:', this.isEmailEdited);
        return this.isEmailEdited;
    }

    get isMobileDirty() {
        console.log('isMobileDirty called:', this.isMobileEdited);
        return this.isMobileEdited;
    }

    get isPhoneDirty() {
        return this.isPhoneEdited;
    }

    get hasAnyChanges() {
        if (!this.savedData) return false;
        return this.isEmailDirty ||
            this.isMobileDirty ||
            this.isPhoneDirty ||
            this.isLanguageEdited ||
            this.isEmailEdited ||
            this.isPhoneEdited ||
            this.isSuburbEdited ||
            this.isStateEdited ||
            this.isPostcodeEdited ||
            this.isStreetEdited ||
            this.isLanguageEdited ||
            this.isIdentityEdited ||
            (this.familyData.street !== this.savedData.street) ||
            (this.familyData.city !== this.savedData.city) ||
            (this.familyData.state !== this.savedData.state) ||
            (this.familyData.postalCode !== this.savedData.postalCode);
    }

    get canSaveChanges() {
        // Check if all required fields are filled and valid
        const hasEmail = this.familyData.email && this.familyData.email.trim() !== '' && !this.showEmailError;
        const hasMobile = this.familyData.mobilePhone && this.familyData.mobilePhone.trim() !== '' && !this.showMobileError;
        const hasPhone = this.familyData.phone && this.familyData.phone.trim() !== '' && !this.showPhoneError;
        const hasStreet = this.familyData.street && this.familyData.street.trim() !== '';
        const hasCity = this.familyData.city && this.familyData.city.trim() !== '';
        const hasState = this.familyData.state && this.familyData.state.trim() !== '';
        const hasPostalCode = this.familyData.postalCode && this.familyData.postalCode.trim() !== '';

        return hasEmail && hasMobile && hasPhone && hasStreet && hasCity && hasState && hasPostalCode;
    }

    get saveButtonClass() {
        return 'custom-save-btn'; // Always use blue color
    }

    get isSaveDisabled() {
        return !this.canSaveChanges;
    }
    get previewStyle() {
        return `background-image:url(${this.previewUrl});`;
    }
    /*Upload functionality members*/
    // fileSelected = false;
    // file;
    // fileName;
    // previewUrl;
    handleFileChange = (event) => {
        console.log('getting the div....');
        const div = this.template.querySelector(".upload-profile-image");
        const memberId = event.target.dataset.memberId;
        console.log('File change event for member:', memberId);
        const el = this.template.querySelector(`.upload-profile-image[data-member-id="${memberId}"]`);
        console.log('Element found:', el);
        const file = event.target.files[0];
        console.log('file data-> ', file);
        if (file) {
            const reader = new FileReader();
            reader.onload = () => {
                this.familyData = {
                    ...this.familyData, contactList: this.familyData.contactList.map(member => {
                        if (member.Id === memberId) {
                            console.log('Found!');
                            return {
                                ...member,
                                fileSelected: true,
                                fileName: file.name,
                                previewUrl: reader.result,
                                disable: false,
                                imageData: reader.result.split(',')[1]
                            };
                        }
                        console.log(JSON.stringify(member));
                        return member;
                    })
                };
            };
            reader.readAsDataURL(file);
            el.style.setProperty('padding', '0px', 'important')
            el.style.setProperty('align-items', 'baseline', 'important');
        }
    }
    // handleFileChange(event) {
    //     const file = event.target.files[0];
    //     if (file) {
    //         this.readFile(file);
    //     }
    // }
    readFile(file) {
        this.file = file;
        this.fileName = file.name;
        this.fileSelected = true;
        const reader = new FileReader();
        reader.onload = () => {
            this.previewUrl = reader.result;
        };
        reader.readAsDataURL(file);
    }
    get buttonDisable() {
        return this.disableSavebtn;
    }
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
}