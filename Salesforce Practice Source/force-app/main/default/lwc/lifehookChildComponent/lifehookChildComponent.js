import { LightningElement } from 'lwc';

export default class LifehookChildComponent extends LightningElement {
constructor(){
    super();
    console.log('LifehookChildComponent: constructor called');
}

connectedCallback(){
    console.log('LifehookChildComponent: connectedCallback called');
}

renderedCallback(){
console.log('LifehookChildComponent: renderedCallback called');

// CHILD SHADOW DOM
console.log('Child shadow DOM:', this.template);

const h1 = this.template.querySelector('h1');
console.log('Child h1 text:', h1?.textContent);
}

disconnectedCallback(){
    console.log('LifehookChildComponent: disconnectedCallback called');
}
}