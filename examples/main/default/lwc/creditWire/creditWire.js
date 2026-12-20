import { LightningElement, api, wire } from 'lwc';
import calculate from '@salesforce/apex/RelayController.calculate';
import { getRecord } from 'lightning/uiRecordApi';

export default class CreditWire extends LightningElement {
    @api recordId;
    @api minutes = 60;
    @wire(getRecord, { recordId: '$recordId', fields: ['Account.Name'] })
    account;
    @wire(calculate, { feeCents: 5000, minutes: '$minutes', planned: false })
    credit;
    get name() {
        return this.account.data?.fields.Name.value || 'Guest';
    }
    get message() {
        if (this.credit.error) return 'Unavailable';
        return this.credit.data ? this.credit.data.creditCents + ' cents' : 'Waiting';
    }
}
