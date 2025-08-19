import { LightningElement,track,api } from 'lwc';

export default class TestUpload extends LightningElement {
        @track formData = {
        name: '',
        email: '',
        language: '',
        message: ''
    };
    options = [
        { label: 'Option 1', value: 'option-1' },
        { label: 'Option 2', value: 'option-2' },
        { label: 'Option 3', value: 'option-3' }
    ];
    file;
    fileName;
    previewUrl;
    fileSelected = false;
    handleChange(event) {
        this.formData[event.target.name] = event.target.value;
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
        if (file && file.type.startsWith('image/')) {
            this.readFile(file);
        }
        event.currentTarget.classList.remove('active');
    }
    handleFileChange(event) {
        const file = event.target.files[0];
        if (file) {
            this.readFile(file);
        }
    }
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
    removeFile() {
        this.file = null;
        this.fileName = null;
        this.previewUrl = null;
        this.fileSelected = false;
    }
    get previewStyle() {
        return `background-image:url(${this.previewUrl});`;
    }
    handleSubmit() {
        if (!this.formData.name || !this.formData.email) {
            alert('Please fill in all required fields.');
            return;
        }
        // Here you can send formData and file to Apex/Getform endpoint
        console.log('Form Submitted:', JSON.stringify(this.formData));
        console.log('File:', this.file);
        alert('Form submitted successfully!');
        this.resetForm();
    }
    resetForm() {
        this.formData = { name: '', email: '', language: '', message: '' };
        this.removeFile();
    }
}