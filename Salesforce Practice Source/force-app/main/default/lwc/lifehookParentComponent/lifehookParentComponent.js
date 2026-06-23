import { LightningElement } from 'lwc';

export default class LifehookParentComponent extends LightningElement {

    isvisible = true;

    constructor(){
        super();
        console.log('LifehookParentComponent: constructor called');
    }

    connectedCallback(){
        console.log('LifehookParentComponent: connectedCallback called');
    }

   renderedCallback(){
    console.log('LifehookParentComponent: renderedCallback called');

    // PARENT SHADOW DOM
    console.log('Parent shadow DOM:', this.template);

    // Parent ke andar kya-kya nodes hain
    const h1 = this.template.querySelector('h1');
    console.log('Parent h1 text:', h1?.textContent);

    const child = this.template.querySelector('c-lifehook-child-component');
    console.log('Is child present?', !!child);
}


    disconnectedCallback(){
        console.log('LifehookParentComponent: disconnectedCallback called');
    }

    errorCallback(){
        console.log('LifehookParentComponent: errorCallback called');
    }

    handleCallChild(){
      if(this.isvisible==true){
        this.isvisible = false;
      }else{
        this.isvisible = true;
    }
    }
}