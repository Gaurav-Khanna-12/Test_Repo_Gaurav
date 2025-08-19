import { LightningElement, wire, track } from 'lwc';
import logo from '@salesforce/resourceUrl/CampQuality';
import logout from '@salesforce/label/c.CQ_Logout';
import profile from '@salesforce/label/c.CQ_Profile';
import home from '@salesforce/label/c.CQ_Home';
import contact from '@salesforce/label/c.CQ_Contact_Us';
import aboutus from '@salesforce/label/c.CQ_About_Us';
import mobileHome from '@salesforce/label/c.CQ_mobile_nav_Home';
import mobileMyProfile from '@salesforce/label/c.CQ_mobile_nav_my_profile';
import mobileContactUs from '@salesforce/label/c.CQ_mobile_nav_contact_us';
import incidents from '@salesforce/label/c.CQ_nav_Incident';
import event from '@salesforce/label/c.CQ_Volunteer_Nav_Heading';
import newsUpdate from '@salesforce/label/c.CQ_News_Update';
import resource from '@salesforce/label/c.CQ_Resource_Nav_Head';
import checkIncidentAccess from '@salesforce/apex/CommunityLoginController.checkIncidentAccess';
import avtarUser from '@salesforce/apex/CommunityLoginController.avtarUser';
import partialFont from '@salesforce/resourceUrl/campQualityCss';
import { CurrentPageReference } from "lightning/navigation";
import { loadStyle } from 'lightning/platformResourceLoader';




export default class VolunteerMainPage extends LightningElement {


  // Importing the Camp Quality logo
  campQualityLogo = logo;
  // Labels used in the component
  label = {
    logout,
    profile,
    event,
    newsUpdate,
    resource,
    home,
    contact,
    mobileHome,
    mobileMyProfile,
    mobileContactUs,
    incidents,
    aboutus
  }


  showCross = false;
  showDropDown = false;
  renderHomePg = true;
  renderProfilePg = false;
  renderContactPg = false
  eventPage = false;
  newsPage = false;
  resourcesPage = false;
  @track aboutusPage = false;
  homeClass = 'slds-context-bar__item slds-is-active';
  profileClass = 'slds-context-bar__item ';
  contactUsClass = 'slds-context-bar__item ';
  currentUserName;
  currentEmail;
  incidentPage = false;
  aboutusPage = false;
  showIncident = true;
  avtar;
  @track userId;
  parameters = {};
  storeSessionUserId;
  setSesForEveDetail;
  currentTab = 'home';
  setAllFalse() {
    this.renderHomePg = false;
    this.renderProfilePg = false;
    this.renderContactPg = false;
    this.incidentPage = false;
    this.eventPage = false;
    this.resourcesPage = false;
    this.aboutusPage = false;
}






 @wire(CurrentPageReference)
  getStateParameters(currentPageReference) {
    if (currentPageReference) {
      const urlValue = currentPageReference.state.c__userId;
      if (urlValue) {
        sessionStorage.setItem('userId', urlValue);
        this.storeSessionUserId = urlValue;
        this.displayAvator();
        this.callNewsParameter();
      } else if (sessionStorage.getItem('userId') != undefined) {  
        this.storeSessionUserId = sessionStorage.getItem(('userId'))    
        this.displayAvator();
        this.callNewsParameter();
      }
      else {
        this.parameters = this.getQueryParameters();
        if (this.parameters.Id != undefined || this.parameters.Id != '') {
          this.setSesForEveDetail = sessionStorage.setItem('urlParameter', this.parameters.Id);
          this.sessionPage = sessionStorage.setItem('urlParameterPage', this.parameters.page);
        }
        window.open("/volunteer/login", '_self');
      }
    }
  }




  connectedCallback(){
    this.loadMrOrangeStyles();
    console.log('In Connected Callback the URL is ---->'+  window.location.href);
    window.addEventListener('popstate', this.handlePopState.bind(this));
    const hash = window.location.hash?.replace('#', '');
    const initialTab = hash;
    this.navigateToTab(initialTab);


  }
   renderedCallback() {
        this.updateDocumentTitle();
    }


  disconnectedCallback() {
        window.removeEventListener('popstate', this.handlePopState.bind(this));
    }


  handlePopState(event) {
        const tab = event.state?.tab || 'home';
        this.navigateToTab(tab, false); // false to avoid pushing history again
    }


     navigateToTab(tabName, pushHistory = true) {
    if (this.currentTab === tabName) {
        // Refresh current tab without touching other flags
        this.refreshTab(tabName);
        // window.location.reload();
    } else {
        // Navigate to a new tab
        this.setAllFalse();
        this.currentTab = tabName;
        switch (tabName) {
            case 'home':
                this.renderHomePg = true;
                break;
            case 'profile':
                this.renderProfilePg = true;
                break;
            case 'events':
                this.eventPage = true;
                break;
            case 'incident':
                this.incidentPage = true;
                break;
            case 'resources':
                this.resourcesPage = true;
                break;
            case 'aboutus':
                this.aboutusPage = true;
                break;
            case 'contactus':
                this.renderContactPg = true;
                break;
            default:
                this.renderHomePg = true;
        }


        if (pushHistory) {
            const baseUrl = window.location.origin + window.location.pathname;
            window.history.pushState({ tab: tabName }, '', `${baseUrl}#${tabName}`);
        }
    }
}




    updateDocumentTitle() {
        if (this.renderHomePg) {
            document.title = 'Home';
        } else if (this.aboutusPage) {
            document.title = 'About Us';
        } else if (this.renderProfilePg) {
            document.title = 'My Profile';
        } else if (this.renderContactPg) {
            document.title = 'Contact Us';
        } else if (this.incidentPage) {
            document.title = 'Incidents';
        } else if (this.eventPage) {
            document.title = 'My Events';
        } else if (this.resourcesPage) {
            document.title = 'Resources';
        } else {
            document.title = 'Home';
        }
    }


    refreshTab(tabName) {
    switch(tabName) {
        case 'home':
            this.renderHomePg = false;
            setTimeout(() => this.renderHomePg = true, 1);
            break;
        case 'profile':
            this.renderProfilePg = false;
            setTimeout(() => this.renderProfilePg = true, 1);
            break;
        case 'events':
            this.eventPage = false;
            setTimeout(() => this.eventPage = true, 1);
            break;
        case 'incident':
            this.incidentPage = false;
            setTimeout(() => this.incidentPage = true, 1);
            break;
        case 'resources':
            this.resourcesPage = false;
            setTimeout(() => this.resourcesPage = true, 1);
            break;
        case 'aboutus':
            this.aboutusPage = false;
            setTimeout(() => this.aboutusPage = true, 1);
            break;
        case 'contactus':
            this.renderContactPg = false;
            setTimeout(() => this.renderContactPg = true, 1);
            break;
    }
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


 
  displayAvator() {
    avtarUser({ reocrdId: this.storeSessionUserId })
      .then(data => {
        this.currentUserName = data.Contact.Name;
        this.currentEmail = data.Email;
        this.avtar = data.Contact.FirstName.substring(0, 1) + data.Contact.LastName.substring(0, 1);;
      })
      .catch(error => {
        console.log('SEE here in console --->' + JSON.stringify(error));
      })
  }


  logoutLink() {
    sessionStorage.clear();
    window.open("/volunteer/login", '_self');
  }


  // Method to handle the dropdown menu visibility
  handleDropDown() {
    this.showDropDown = !this.showDropDown;
    this.showCross = !this.showCross;
  }


  // Method to handle focus out of the dropdown
  handleDropdownFocusout() {
    console.log('focusOut')
  }


  clickLogo() {
    window.open('/volunteer?page=home', '_self');
  }




  // Method to navigate to the home page
 homerender() {
    // const clickedTab = 'home';
    // if (this.currentTab === clickedTab) {
    //     this.refreshTab(clickedTab);
    //     return;
    // }
    // this.currentTab = clickedTab;


    // this.setAllFalse();
    // this.renderHomePg = true;


    // this.homeClass = 'slds-context-bar__item slds-is-active';
    // this.profileClass = 'slds-context-bar__item';
    // this.eventsClass = 'slds-context-bar__item';
    // this.incidentClass = 'slds-context-bar__item';
    // this.resourceClass = 'slds-context-bar__item';
    // this.aboutClass = 'slds-context-bar__item';
    // this.contactUsClass = 'slds-context-bar__item';


    // window.history.pushState({}, '', '/campquality/?page=home');
    // this.updateDocumentTitle();
      this.navigateToTab('home');
      this.showDropDown = false;
      this.showCross = false;
}




  //Render/Redirect to profile page
  profilerender() {
     this.navigateToTab('profile');
     this.showDropDown = false;
     this.showCross = false;
}




    aboutusRender(){
  //  this.setPage('aboutus');
    //  this.aboutusPage = true;
    //  this.profileClass = 'slds-context-bar__item slds-is-active';
    // this.contactUsClass = 'slds-context-bar__item';
    // this.homeClass = 'slds-context-bar__item';
    // this.renderProfilePg = false;
    // this.renderHomePg = false;
    // this.renderContactPg = false;
    // this.incidentPage = false;
    // this.eventPage = false;
    // this.newsPage = false;
    // this.resourcesPage = false;
    // window.open('/campquality/?page=aboutus', '_self');
    this.navigateToTab('aboutus');
    this.showDropDown = false;
    this.showCross = false;

  }


  // //Render/Redirect to incident page
  incidentrender() {
    this.navigateToTab('incident');
    this.showDropDown = false;
    this.showCross = false;

  }


  //Render/Redirect to event page
 eventrender() {
    this.navigateToTab('events');
    this.showDropDown = false;
    this.showCross = false;
}




  // //Render/Redirect to news and update page
  newsrender() {
    // this.renderProfilePg = false;
    // this.renderHomePg = false;
    // this.renderContactPg = false;
    // this.incidentPage = false;
    // this.eventPage = false;
    // this.newsPage = true;
    // this.resourcesPage = false;
    // window.open('/campquality/?page=news', '_self');
    // this.aboutusPage = false;
    this.setPage('news');
    this.showDropDown = false;
    this.showCross = false;
  }


  // //Render/Redirect to resource page
  resourcesrender() {
    // this.renderProfilePg = false;
    // this.renderHomePg = false;
    // this.renderContactPg = false;
    // this.incidentPage = false;
    // this.eventPage = false;
    // this.newsPage = false;
    // this.resourcesPage = true;
    // window.open('/campquality/?page=resource', '_self');
    // this.aboutusPage = false;
    this.navigateToTab('resources');
    this.showDropDown = false;
    this.showCross = false;

    // this.setPage('resource');
  }


  // //Render/Redirect to contact page
  contactRender() {
    // this.renderContactPg = true;
    // this.renderHomePg = false;
    // this.renderProfilePg = false;
    // this.incidentPage = false;
    // this.eventPage = false;
    // this.newsPage = false;
    // this.resourcesPage = false;
    // window.open('/campquality/?page=contactus', '_self');
    // this.aboutusPage = false;
    this.navigateToTab('contactus');
    this.showDropDown = false;
    this.showCross = false;


    //  this.setPage('contactus');
  }
  // // Method to toggle the user dropdown
  dropdownUserClass = 'dropdown-content_User'; // Initial state is hidden
  toggleDropdownuser() {
    this.dropdownUserClass = this.dropdownUserClass === 'dropdown-content_User' ? 'dropdown-content_User show ' : 'dropdown-content_User';
  }


  // Wired method to check incident access
  @wire(checkIncidentAccess)
  incidentAccess({ error, data }) {
    if (data == 'No access') {
      // this.callNewsParameter();
      this.showIncident = false;
    }
    else if (error) {
      // this.callNewsParameter();
      this.error = error;
    }
  }




  callNewsParameter() {
    this.parameters = this.getQueryParameters();
    if (this.parameters.p != undefined && this.parameters.s != undefined) {
      this.newsrender();
      setTimeout(() => {
        let news = this.template.querySelector('c-community-news-page');
        news.openPage(this.parameters.s, this.parameters.p);
      }, 100);
    }
    else if (this.parameters.page != undefined && this.parameters.page == 'profile') {
      // this.profilerender();
      document.title = 'My Profile';
      this.renderProfilePg = true;
      this.renderHomePg = false;
      this.renderContactPg = false;
      this.incidentPage = false;
      this.eventPage = false;
      this.newsPage = false;
      this.resourcesPage = false;
      this.aboutusPage = false;
    }
    else if (this.parameters.page != undefined && this.parameters.page == 'contactus') {
      // this.contactRender();
      this.renderContactPg = true;
      this.renderHomePg = false;
      this.renderProfilePg = false;
      this.incidentPage = false;
      this.eventPage = false;
      this.newsPage = false;
      this.resourcesPage = false;
      this.aboutusPage = false;
    }
    else if (this.parameters.page != undefined && this.parameters.page == 'incident') {
      // this.incidentrender();
      this.renderProfilePg = false;
      this.renderHomePg = false;
      this.renderContactPg = false;
      this.incidentPage = true;
      this.eventPage = false;
      this.newsPage = false;
      this.resourcesPage = false;
      this.aboutusPage = false;
      // window.open('/volunteer/volunteerhomepage?page=incident' , '_self');
    }
    else if (this.parameters.page != undefined && this.parameters.page == 'resource' && this.parameters.p == undefined) {
      this.renderProfilePg = false;
      this.renderHomePg = false;
      this.renderContactPg = false;
      this.incidentPage = false;
      this.eventPage = false;
      this.newsPage = false;
      this.resourcesPage = true;
      this.aboutusPage = false;
      // window.open('/volunteer/volunteerhomepage?page=resource' , '_self');
    }
    else if (this.parameters.page != undefined && this.parameters.page == 'news') {
      this.renderProfilePg = false;
      this.renderHomePg = false;
      this.renderContactPg = false;
      this.incidentPage = false;
      this.eventPage = false;
      this.newsPage = true;
      this.resourcesPage = false;
      this.aboutusPage = false;
      // window.open('/volunteer/volunteerhomepage?page=news' , '_self');
    }
    else if (this.parameters.page != undefined && this.parameters.page == 'event') {
      this.renderProfilePg = false;
      this.renderHomePg = false;
      this.renderContactPg = false;
      this.incidentPage = false;
      this.eventPage = true;
      this.newsPage = false;
      this.resourcesPage = false;
      this.aboutusPage = false;
      // window.open('/volunteer/volunteerhomepage?page=event' , '_self');


    }
    else if (this.parameters.page != undefined && this.parameters.page == 'aboutus') {
      this.renderProfilePg = false;
      this.renderHomePg = false;
      this.renderContactPg = false;
      this.incidentPage = false;
      this.eventPage = false;
      this.newsPage = false;
      this.resourcesPage = false;
      this.aboutusPage = true;
    }
      // window.open('/volunteer/volunteerhomepage?page=event' , '_self');
      else if (this.parameters.page != undefined && this.parameters.page == 'home') {




      // setTimeout(() => {
      // this.template.querySelector('c-community-home-page').homePageHandle();
      // }, 200);
    }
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
}