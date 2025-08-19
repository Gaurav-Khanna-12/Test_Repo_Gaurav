import { LightningElement, track, api } from 'lwc';
import fetchevents from '@salesforce/apex/FamilyEventController.fetchEvents';
import familyHomeData from '@salesforce/apex/FamilyMyProfilePageController.homePageContect';
import familyEventdetails from '@salesforce/apex/FamilyEventController.familyEventdetails';
import getContentVersion from '@salesforce/apex/FamilyEventController.contentVersion';
import contentVersionforEvent from '@salesforce/apex/FamilyEventController.contentVersionforEvent';
import pinkheaderImg from '@salesforce/resourceUrl/CQ_pinkHeaderTop';
import funDaysImg from '@salesforce/resourceUrl/funDaysIcon';
import talkingCancerImg from '@salesforce/resourceUrl/talkingAboutCancerIcon';
import familyGetawayImg from '@salesforce/resourceUrl/familyGetawayIcon';
import partialFont from '@salesforce/resourceUrl/campQualityCss';
import noEvent from '@salesforce/resourceUrl/CampQuality_Empty_Event';
import noReqEvent from '@salesforce/resourceUrl/CampQuality_Empty_RequestAttend_Event';
import home from '@salesforce/label/c.CQ_Home';
import { loadStyle } from 'lightning/platformResourceLoader';
import updateStatus from '@salesforce/apex/FamilyEventController.updateEventDetails';

export default class FamilyHomePage extends LightningElement {
  label = { home };
  headerPinkImg = pinkheaderImg;
  funDaysImg = funDaysImg;
  talkingCancerImg = talkingCancerImg;
  familyGetawayImg = familyGetawayImg;
  NoReqEveent = noReqEvent;
  NoEventImg = noEvent;
  hasEvent = false;
  waitForRes = false;
  isLoading = true;


  @track homeContent = [];
  @track requestEvents = [];
  @track requestToAttendEvents = [];
  @track hasRequestEvents = false;
  @track error;



  handleImageLoad(event) {
    const blob = event.target.dataset.src;
    if (blob) {
      this.imageLoadingMap = {
        ...this.imageLoadingMap,
        [blob]: false
      };
    }
  }


  storeSessionUserId;

  campaignId;
  campIdUrl;

  @api userName;

  connectedCallback() {
    this.isLoading = true;

    this.waitForRes = true;  // Start spinner
    console.log('[connectedCallback] Start');
    this.loadMrOrangeStyles();

    const sessionOtp = sessionStorage.getItem('OTP');
    if (sessionOtp) {
      this.storeSessionUserId = sessionOtp;
      console.log('[connectedCallback] storeSessionUserId:', this.storeSessionUserId);

      this.parameters = this.getQueryParameters();
      console.log('[connectedCallback] URL parameters:', this.parameters);

      if (this.parameters.Id) {
        this.campaignId = this.parameters.Id;
        sessionStorage.setItem('campaignId', this.campaignId);
        console.log('[connectedCallback] campaignId set from URL:', this.campaignId);
      } else if (sessionStorage.getItem('campaignId')) {
        this.campaignId = sessionStorage.getItem('campaignId');
        console.log('[connectedCallback] campaignId from sessionStorage:', this.campaignId);
      } else {
        // Hardcoded fallback for testing
        this.campaignId = '701Bm00000ZrdopIAB';
        console.warn('[connectedCallback] Using fallback campaignId:', this.campaignId);
      }
      this.testImageLoad(); // TEMPORARY — add this line to test image load
      // Now call data methods
      this.getFamilyEventsData();
      this.callEventWithId();


    } else {
      console.warn('[connectedCallback] OTP missing');
      this.waitForRes = false;
    }



    this.loadHomeData();

    this.initImageLoaders();

  }

  loadMrOrangeStyles() {
    console.log('[loadMrOrangeStyles] Loading font stylesheet...');
    const fontPath = location.origin.includes('partial')
      ? '/campqualityCss/partialFont.css'
      : '/campqualityCss/productionFont.css';
    loadStyle(this, partialFont + fontPath)
      .then(() => console.log('[loadMrOrangeStyles] Font loaded successfully'))
      .catch(err => console.error('[loadMrOrangeStyles] Error loading font stylesheet:', err));
  }

  loadHomeData() {
    console.log('[loadHomeData] Fetching home content data...');
    familyHomeData()
      .then(data => {
        console.log('[loadHomeData] Data loaded:', data);
        this.homeContent = data;
      })
      .catch(err => {
        this.error = err;
        console.error('[loadHomeData] Error loading home content:', err);
      });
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
  // utitity method to parse date:
  formatDate = (value) => {
    const date = new Date(value);
    const options = { month: 'long', day: 'numeric', weekday: 'long' };
    const formattedDate = date.toLocaleDateString('en-US', options);
    // Rearrange to "Month Day, Weekday"
    return formattedDate;
  }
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

      console.log('Calling Apex: fetchevents');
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
          // EndDate: this.formatDateString(cleanEle.camp?.EndDate, false),
          EndDate: this.formatDate(cleanEle.camp?.EndDate,null),
          Event_time__c: cleanEle.camp?.Event_time__c || '',
          RVSP__c: cleanEle.camp?.RVSP__c || '',
          Portal_Title__c: cleanEle.camp?.Portal_Title__c || '',
          Id: cleanEle.camp?.Id || '',
          bolbData: Array.isArray(cleanEle.bolbData) ? cleanEle.bolbData : [],
          isblobData: cleanEle.bolbData?.length > 0,
          attendanceValues: Array.isArray(cleanEle.attendanceValues)
            ? JSON.parse(JSON.stringify(cleanEle.attendanceValues))
            : [],

        };

        //console.log('[getFamilyEventsData] Event object initialized:', objData);

        objData.hasRequestToAttend = objData.attendanceValues.includes('Invited');
        console.log('[Debug] attendanceValues:', objData.attendanceValues);
        //console.log('[getFamilyEventsData] hasRequestToAttend:', objData.hasRequestToAttend);

        if (Array.isArray(objData.attendanceValues) && objData.attendanceValues.length > 0) {
          objData.statusInfo = objData.attendanceValues.map(status => this.getStatusInfo(status));
          objData.eventClasses = this.getEventClasses(objData);
        } else {
          objData.statusInfo = [];
        }

        // Load image blobs if needed
        if (objData.isblobData) {
          console.log('[getFamilyEventsData] Loading image blobs for:', objData.bolbData);
          const blobPromises = objData.bolbData.map(item => this.loadContentVersion(item));
          const resolvedBlobs = (await Promise.all(blobPromises)).filter(Boolean);
          objData.bolbData = resolvedBlobs;
          objData.isblobData = resolvedBlobs.length > 0;
          //console.log('[getFamilyEventsData] Resolved base64 blobs:', resolvedBlobs);
        }


        if (objData.hasRequestToAttend) {
          requestToAttendEvents.push(objData);
          console.log('[getFamilyEventsData] Added to requestToAttendEvents:', objData);
        } else {
          newEvents.push(objData);
          console.log('[getFamilyEventsData] Added to newEvents:', objData);
        }

      }
      this.events = newEvents;
      this.requestEvents = requestToAttendEvents;
      this.hasEvent = newEvents.length > 0;
      this.hasRequestEvents = requestToAttendEvents.length > 0;
      this.isLoading = false;

    } catch (error) {
      console.error('[getFamilyEventsData] Error object (raw):', error);
    }
    finally {
      //throw error;
      this.waitForRes = false;
      this.isLoading = false;
      //console.log('[getFamilyEventsData] Finished fetching events. waitForRes = false');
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
      return `${dayOfWeek} ${day}${dayOrdinal} ${monthNames[month - 1]} ${year}`;
    } else {
      return `${dayOfWeek} ${day}${dayOrdinal} ${monthNames[month - 1]}`;
    }
  }

  getQueryParameters() {
    console.log('[getQueryParameters] Parsing URL parameters');
    const params = {};
    window.location.search.substring(1).split('&').forEach(pair => {
      const [key, val] = pair.split('=');
      if (key) {
        params[key] = decodeURIComponent(val);
      }
    });
    console.log('[getQueryParameters] Parsed parameters:', params);
    return params;
  }

  @track bolbData = [];
  async callEventWithId() {
    try {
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
      console.log('MAP Issues-->' + JSON.stringify(this.addressMarkers));
      if (result.recordTypeName == 'Age_Camp') {
        this.isAgeCamp = true;
        console.log('result line 504----' + result);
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

      this.eventDetails = true;
      this.hasEvent = true;
      this.backBtn = true;
    } catch (error) {
      // Handle errors here
      console.error('Error message:', error.message);
      console.error('Stack trace:', error.stack);
      //throw error;
      this.waitForRes = false;

    }
  }
  groupEventOptions(eventOptions) {
    this.whatToBringOptions = eventOptions.filter(option => option.Option_Type__c == 'What to bring');
    this.includedOptions = eventOptions.filter(option => option.Option_Type__c == 'Included');
  }

  get attendance() {
    return (this.eventDetail.familyattendance && this.eventDetail.familyattendance.length)
      ? this.eventDetail.familyattendance[0]
      : null;
  }

  get isInvited() {
    return this.attendance?.FA_00000__c === 'Invited';
  }


  eventDetailsHandleDirect(event) {
    const eventId = event.currentTarget.dataset.id;
    this.campaignId = eventId;
    this.campIdUrl = '/familyportal/?page=event&Id=' + this.campaignId;
    window.open(this.campIdUrl, '_self');
  }

  stopPropagation(evt) {
    console.log('[stopPropagation] Event propagation stopped.');
    evt.stopPropagation();
  }
  OpenHome() {
    window.open('/familyportal/?page=home', '_self');
  }

  OpenEvent() {
    window.open('/familyportal/?page=event', '_self');
  }
  OpenGetaway() {
    console.log('[openGateway] Opening getaway page');
    window.open('/familyportal/?page=retreat', '_self');
  }
  showUnavailableAlert() {
    alert("This page is not available right now. Please check back later.");
  }

  get firstName() {
    const name = this.userName ? this.userName.split(' ')[0].toUpperCase() : '';
    console.log('[firstName] Computed firstName:', name);
    return name;
  }
  async testImageLoad() {
    const testId = '068Bm00000GOCtFIAX'; // 👈 use one of your ContentVersion Ids
    try {
      const result = await getContentVersion({ contentVersionId: testId });
      console.log('[testImageLoad] Base64 result:', result);

      if (!result) {
        console.error('[testImageLoad] No image data returned — check Apex or permissions');
      } else {
        // Optional: append image directly to DOM to see if it's valid
        const img = new Image();
        img.src = 'data:image/png;base64,' + result;
        img.alt = 'Test image';
        img.style.width = '200px';
        img.style.height = 'auto';
        document.body.appendChild(img);
      }
    } catch (error) {
      console.error('[testImageLoad] Error loading image:', error);
    }
  }
  async testImageLoad() {
    const testId = '068Bm00000GOCtFIAX'; // use one of your ContentVersion Ids
    try {
      const result = await getContentVersion({ contentVersionId: testId });
      console.log('[testImageLoad] Base64 result:', result);

      if (!result) {
        console.error('[testImageLoad] No image data returned — check Apex or permissions');
      } else {
        // Optional: append image directly to DOM to see if it's valid
        const img = new Image();
        img.src = 'data:image/png;base64,' + result;
        img.alt = 'Test image';
        img.style.width = '200px';
        img.style.height = 'auto';
        document.body.appendChild(img);
      }
    } catch (error) {
      console.error('[testImageLoad] Error loading image:', error);
    }
  }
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
    return statusInfo.map(status => `status-badge ${status.backgroundColor}`).join(' ');
  }

  statusBadgeClass(status) {
    const statusInfo = this.getStatusInfo(status);
    return `status-badge ${statusInfo.backgroundColor}`;
  };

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

    return `${dayOfWeek} ${day}${dayOrdinal} ${month} ${year}`;
  }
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

}