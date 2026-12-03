import {AccessError} from './access-service.js';
const encoder=new TextEncoder(),b64=bytes=>btoa(String.fromCharCode(...bytes)),bytes=value=>Uint8Array.from(atob(value),char=>char.charCodeAt(0));
export function validateProvider(value){
  if(!value||Object.keys(value).some(key=>!['purpose','provider','model','key'].includes(key))||
    !['reply','transcription'].includes(value.purpose)||!['openai','gemini'].includes(value.provider)||
    value.purpose==='transcription'&&value.provider!=='openai'||typeof value.model!=='string'||
    !/^[A-Za-z0-9][A-Za-z0-9.:-]{0,99}$/.test(value.model)||typeof value.key!=='string'||
    value.key!==''&&!/^[\x21-\x7e]{20,512}$/.test(value.key))throw new AccessError('invalid_provider',400);
  return {...value};
}
async function wrappingKey(env){
  const data=bytes(env.MAALISH_CONFIG_KEK||'');if(data.length!==32)throw new AccessError('encryption_unavailable',503);
  return crypto.subtle.importKey('raw',data,'AES-GCM',false,['encrypt','decrypt']);
}
export async function sealCredential(env,value){
  const iv=crypto.getRandomValues(new Uint8Array(12)),context=encoder.encode('maalish-v14|'+value.purpose+'|'+value.provider);
  const cipher=await crypto.subtle.encrypt({name:'AES-GCM',iv,additionalData:context},await wrappingKey(env),encoder.encode(JSON.stringify(value)));
  return {v:1,iv:b64(iv),cipher:b64(new Uint8Array(cipher))};
}
export async function openCredential(env,envelope,purpose,provider){
  if(envelope?.v!==1)throw new AccessError('invalid_envelope',503);
  const plain=await crypto.subtle.decrypt({name:'AES-GCM',iv:bytes(envelope.iv),additionalData:encoder.encode('maalish-v14|'+purpose+'|'+provider)},await wrappingKey(env),bytes(envelope.cipher));
  const value=validateProvider(JSON.parse(new TextDecoder().decode(plain)));
  if(value.purpose!==purpose||value.provider!==provider)throw new AccessError('invalid_envelope',503);return value;
}
const change=(path,doc,data)=>({path,version:doc.version,data});
export class ProviderConfig{
  constructor(store,env,{now=Date.now,test=async()=>{throw new AccessError('test_unavailable',503);}}={}){this.store=store;this.env=env;this.now=now;this.test=test;}
  bootstrap(purpose){return {purpose,provider:'openai',model:purpose==='reply'?(this.env.MAALISH_MODEL||'gpt-6.1-terra'):'gpt-transcribe',key:this.env.OPENAI_API_KEY||''};}
  async resolve(purpose){
    const doc=await this.store.get('aiProviders/'+purpose);
    if(doc.data)return openCredential(this.env,doc.data.sealed,purpose,doc.data.provider);
    if(purpose==='transcription'){
      const reply=await this.resolve('reply');if(reply.provider==='openai')return {...reply,purpose,model:'gpt-transcribe'};
    }
    return this.bootstrap(purpose);
  }
  async status(purpose){
    if(!['reply','transcription'].includes(purpose))throw new AccessError('invalid_provider',400);
    const [current,previous]=await Promise.all([this.store.get('aiProviders/'+purpose),this.store.get('aiProviders/'+purpose+'Previous')]);
    const value=await this.resolve(purpose);return {purpose,provider:value.provider,model:value.model,keyConfigured:!!value.key,revision:current.version,canRollback:!!previous.data,updatedAt:current.data?.updatedAt||null};
  }
  async testCandidate(uid,draft){
    let value=validateProvider(draft);const path='aiProviders/'+value.purpose,current=await this.store.get(path);
    if(!value.key){const active=await this.resolve(value.purpose);if(active.provider!==value.provider)throw new AccessError('key_required',400);value={...value,key:active.key};}
    if(!value.key)throw new AccessError('key_required',400);
    // Verify encryption availability before a billable provider test.
    const sealed=await sealCredential(this.env,value),started=this.now();
    try{await this.test(value);}catch{throw new AccessError('provider_test_failed',400);}
    const id=crypto.randomUUID(),candidatePath='aiProviderCandidates/'+id,doc=await this.store.get(candidatePath),expiresAt=this.now()+15*60000;
    await this.store.commit([change(candidatePath,doc,{purpose:value.purpose,provider:value.provider,model:value.model,sealed,ownerId:uid,baseVersion:current.version,expiresAt,status:'tested',createdAt:this.now()})]);
    return {id,purpose:value.purpose,provider:value.provider,model:value.model,expiresAt,testMs:this.now()-started};
  }
  async activate(uid,id){
    if(!/^[a-f0-9-]{36}$/.test(id||''))throw new AccessError('invalid_candidate',400);
    const candidatePath='aiProviderCandidates/'+id,candidate=await this.store.get(candidatePath),value=candidate.data;
    if(!value||value.ownerId!==uid||value.expiresAt<this.now())throw new AccessError('invalid_candidate',409);
    const path='aiProviders/'+value.purpose,current=await this.store.get(path);
    if(current.data?.activationCandidate===id)return this.status(value.purpose);
    if(value.status!=='tested'||value.baseVersion!==current.version)throw new AccessError('configuration_changed',409);
    const previousPath=path+'Previous',previous=await this.store.get(previousPath);
    const effective=current.data?null:await this.resolve(value.purpose);
    const baseline=current.data||{provider:effective.provider,model:effective.model,sealed:await sealCredential(this.env,effective),updatedAt:this.now()};
    await this.store.commit([change(path,current,{provider:value.provider,model:value.model,sealed:value.sealed,activationCandidate:id,updatedAt:this.now()}),
      change(previousPath,previous,baseline),change(candidatePath,candidate,{...value,status:'activated'})]);
    return this.status(value.purpose);
  }
  async rollback(uid,purpose,revision){
    if(!['reply','transcription'].includes(purpose))throw new AccessError('invalid_provider',400);
    const path='aiProviders/'+purpose,previousPath=path+'Previous';
    const [current,previous]=await Promise.all([this.store.get(path),this.store.get(previousPath)]);
    if(current.version!==revision||!current.data||!previous.data)throw new AccessError('configuration_changed',409);
    const value=await openCredential(this.env,previous.data.sealed,purpose,previous.data.provider);
    try{await this.test(value);}catch{throw new AccessError('provider_test_failed',400);}
    await this.store.commit([change(path,current,{...previous.data,updatedAt:this.now(),rolledBackBy:uid}),change(previousPath,previous,current.data)]);
    return this.status(purpose);
  }
}
