import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createOpportunityAndSync from '@salesforce/apex/OpportunityWizardController.createOpportunityAndSync';
import getActiveProducts from '@salesforce/apex/OpportunityWizardController.getActiveProducts';

export default class OpportunityWizard extends LightningElement {

    @track stage1 = true;
    @track stage2 = false;
    @track stageSuccess = false;
    @track currentStep = 'stage1';

    // Opportunity fields
    @track oppName = '';
    @track oppAmount = 0;
    @track closeDate = '';
    @track stageName = 'Prospecting';

    stageOptions = [
        { label: 'Prospecting', value: 'Prospecting' },
        { label: 'Qualification', value: 'Qualification' },
        { label: 'Needs Analysis', value: 'Needs Analysis' },
        { label: 'Value Proposition', value: 'Value Proposition' },
        { label: 'Closed Won', value: 'Closed Won' },
        { label: 'Closed Lost', value: 'Closed Lost' }
    ];

    // Product fields
    @track productOptions = [];
    @track selectedProductId = '';
    @track unitPrice = 0;
    @track quantity = 1;
    @track totalPrice = 0;

    connectedCallback() {
        this.loadProducts();
    }

    loadProducts() {
        getActiveProducts()
            .then(data => {
                this.productOptions = data.map(p => {
                    let price = 0;
                    if (p.PricebookEntries && p.PricebookEntries.length > 0) {
                        price = p.PricebookEntries[0].UnitPrice;
                    }
                    return {
                        label: `${p.Name} ($${price})`,
                        value: p.Id,
                        price: price
                    };
                });
            })
            .catch(error => {
                this.showToast('Error', 'Failed to load products', 'error');
                console.error(error);
            });
    }

    // =======================
    // Stage 1 Handlers
    // =======================

    handleOppNameChange(event) {
        this.oppName = event.target.value;
    }

    handleOppAmountChange(event) {
        const amount = Number(event.target.value);

        if (amount < 0) {
            this.showToast('Invalid Amount', 'Amount cannot be negative', 'error');
            this.oppAmount = 0;
            event.target.value = 0;
            return;
        }

        this.oppAmount = amount;
    }

    handleCloseDateChange(event) {
        const selectedDate = new Date(event.target.value);
        const today = new Date();

        today.setHours(0, 0, 0, 0);
        selectedDate.setHours(0, 0, 0, 0);

        if (selectedDate < today) {
            this.showToast('Invalid Date', 'Close Date must be today or a future date', 'error');
            this.closeDate = '';
            event.target.value = null;
            return;
        }

        this.closeDate = event.target.value;
    }

    handleStageChange(event) {
        this.stageName = event.detail.value;
    }

    goToStage2() {
        // Validation before moving to Stage 2
        if (!this.oppName || !this.oppAmount || !this.closeDate) {
            this.showToast('Validation Error', 'Please fill all Opportunity fields', 'error');
            return;
        }

        if (this.oppAmount < 0) {
            this.showToast('Validation Error', 'Amount cannot be negative', 'error');
            return;
        }

        const today = new Date();
        const close = new Date(this.closeDate);
        today.setHours(0, 0, 0, 0);
        close.setHours(0, 0, 0, 0);

        if (close < today) {
            this.showToast('Validation Error', 'Close Date must be today or future', 'error');
            return;
        }

        // Go to Stage 2
        this.stage1 = false;
        this.stage2 = true;
        this.stageSuccess = false;
        this.currentStep = 'stage2';
    }

    goToStage1() {
        this.stage1 = true;
        this.stage2 = false;
        this.stageSuccess = false;
        this.currentStep = 'stage1';
    }

    // =======================
    // Stage 2 Handlers
    // =======================

    handleProductChange(event) {
        this.selectedProductId = event.detail.value;
        const selected = this.productOptions.find(p => p.value === this.selectedProductId);
        this.unitPrice = selected ? selected.price : 0;
        this.calculateTotal();
    }

    handleQuantityChange(event) {
        this.quantity = Number(event.target.value);
        this.calculateTotal();
    }

    calculateTotal() {
        this.totalPrice = this.quantity * this.unitPrice;
    }

    createLineItem() {
        if (!this.selectedProductId) {
            this.showToast('Validation Error', 'Please select a product', 'error');
            return;
        }

        if (this.quantity <= 0) {
            this.showToast('Validation Error', 'Quantity must be greater than 0', 'error');
            return;
        }

        if (this.totalPrice !== this.oppAmount) {
            this.showToast('Validation Error', 'Total price must match Opportunity Amount', 'error');
            return;
        }

        const opp = {
            Name: this.oppName,
            Amount: this.oppAmount,
            CloseDate: this.closeDate,
            StageName: this.stageName
        };

        createOpportunityAndSync({
            opp: opp,
            productId: this.selectedProductId,
            quantity: this.quantity
        })
            .then(() => {
                this.stage2 = false;
                this.stageSuccess = true;
                this.currentStep = 'stageSuccess';
                this.showToast('Success', 'Records created and synced successfully!', 'success');
            })
            .catch(error => {
                this.showToast('Error', error.body ? error.body.message : error.message, 'error');
            });
    }

    // =======================
    // Toast Notification
    // =======================
    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title,
            message,
            variant
        }));
    }
}