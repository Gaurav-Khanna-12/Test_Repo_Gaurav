import { LightningElement , wire,track} from 'lwc';
import headerImg from '@salesforce/resourceUrl/CQ_lightOrangeHeader';
import resources from '@salesforce/label/c.CQ_Resources_Heading';
//import getResources from '@salesforce/apex/VolunteerResourcesController.getResources';
import getAllResourceSectionsWithNested from '@salesforce/apex/VolunteerResourcesController.getAllResourceSectionsWithNested'
import partialFont from '@salesforce/resourceUrl/campQualityCss';
import { loadStyle } from 'lightning/platformResourceLoader';
export default class CommunityResourcesPage extends LightningElement {

headerLightOrangeImg = headerImg;
_hasRendered = false;
label = {
    resources
    }
    content;
    
      @track resourceSections = [];
      @track nestedParentLabel = '';
      @track nestedChildren = [];
      @track nestedParentLabelWWCC = '';
      @track nestedChildrenWWCC = [];

 connectedCallback() {
    this.loadMrOrangeStyles();

    getAllResourceSectionsWithNested()
        .then(result => {
            this.resourceSections = result.normalPages.map(item => ({
                label: item.Title__c,
                body: item.Content__c
            }));

            this.nestedParentLabel = result.nestedParentLabel;
            this.nestedChildren = result.nestedChildren.map(
                item => ({
                label: item.Title__c,
                body: item.Content__c
            })
            );

           // console.log('Get Children'+JSON.stringify(result.nestedChildren) );

            this.nestedParentLabelWWCC = result.nestedParentLabel_WWCC;
            this.nestedChildrenWWCC = result.nestedChildren_WWCC.map(item => ({
                label: item.Title__c,
                body: item.Content__c
            }));

        })
        .catch(error => {
           // console.error('Error fetching resources:', error);
        });
}

//CORRECTT ONEEEE
    //   connectedCallback() {
    //     this.loadMrOrangeStyles();

    //     getAllResourceSectionsWithNested()
    //         .then(result => {
    //             this.resourceSections = result.normalPages.map(item => ({
    //                 label: item.Title__c,
    //                 body: item.Content__c
    //             }));

    //             this.nestedParentLabel = result.nestedParentLabel;
    //             this.nestedChildren = result.nestedChildren.map(item => ({
    //                 label: item.Title__c,
    //                 body: item.Content__c
    //             }));
    //         })
    //         .catch(error => {
    //             console.error('Error fetching resources:', error);
    //         });
    // }

   //CORRECT ONEE

    // loadMrOrangeStyles() {
    //     if (location.origin.includes('partial')) {
    //         loadStyle(this, partialFont + '/campqualityCss/partialFont.css')
    //             .then(() => {
    //                 // Stylesheet loaded successfully
    //                 console.log('font lodded');
    //             })
    //             .catch(error => {
    //                 // Handle error if stylesheet fails to load
    //                 console.error('Error loading MrOrange stylesheet: ', error);
    //             });
    //     }
    //     else {
    //         loadStyle(this, partialFont + '/campqualityCss/productionFont.css')
    //             .then(() => {
    //                 // Stylesheet loaded successfully
    //                 console.log('font lodded');
    //             })
    //             .catch(error => {
    //                 // Handle error if stylesheet fails to load
    //                 console.error('Error loading MrOrange stylesheet: ', error);
    //             });
    //     }
    // }

    loadMrOrangeStyles() {
        const path = location.origin.includes('partial')
            ? partialFont + '/campqualityCss/partialFont.css'
            : partialFont + '/campqualityCss/productionFont.css';

       loadStyle(this, path).catch(() => {});

    }
    
}