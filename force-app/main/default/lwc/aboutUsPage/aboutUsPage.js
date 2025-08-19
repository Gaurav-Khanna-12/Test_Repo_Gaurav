import { LightningElement } from 'lwc';
import headerTopImg from '@salesforce/resourceUrl/CQ_headerYellowTop';
import aboutus from '@salesforce/label/c.CQ_About_Us_Tab';

export default class AboutUsPage extends LightningElement {
        imgTopyellow = headerTopImg;
        label = {aboutus};
}