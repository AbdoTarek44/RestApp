import {test} from 'node:test';
import assert from 'node:assert/strict';
import {ProviderConfig,sealCredential,openCredential,validateProvider} from '../src/provider-config.js';
import {MemoryStore} from './helpers/memory-store.js';
const env={MAALISH_CONFIG_KEK:Buffer.alloc(32,7).toString('base64'),OPENAI_API_KEY:'fake-existing-key-1234567890',MAALISH_MODEL:'gpt-6.1-terra'};
const draft={purpose:'reply',provider:'openai',model:'gpt-6.1-terra',key:'fake-new-private-key-123456789'};
test('credentials are authenticated encrypted with purpose/provider binding',async()=>{
 const secret=await sealCredential(env,draft);
 assert.equal(JSON.stringify(secret).includes(draft.key),false);
 assert.equal((await openCredential(env,secret,'reply','openai')).key,draft.key);
 await assert.rejects(openCredential(env,secret,'reply','gemini'));
 await assert.rejects(openCredential({...env,MAALISH_CONFIG_KEK:Buffer.alloc(32,8).toString('base64')},secret,'reply','openai'));
});
test('configuration is tested before activation and reads never expose credentials',async()=>{
 const store=new MemoryStore();let calls=0;
 const service=new ProviderConfig(store,env,{test:async config=>{calls++;assert.equal(config.key,draft.key);}});
 const tested=await service.testCandidate('admin',draft);
 assert.equal((await service.status('reply')).model,'gpt-6.1-terra');
 assert.equal(JSON.stringify([...store.docs]).includes(draft.key),false);
 await service.activate('admin',tested.id);
 assert.equal((await service.resolve('reply')).key,draft.key);assert.equal(calls,1);
 const status=await service.status('reply');assert.equal(status.keyConfigured,true);assert.equal(Object.hasOwn(status,'key'),false);
});
test('failed tests do not replace working config; activation is owner/revision/expiry fenced',async()=>{
 const store=new MemoryStore();let now=100000,fail=false;
 const service=new ProviderConfig(store,env,{now:()=>now,test:async()=>{if(fail)throw Error('private provider body');}});
 const first=await service.testCandidate('admin',draft),stale=await service.testCandidate('admin',{...draft,model:'gpt-6.2'});
 await assert.rejects(service.activate('other',first.id));
 await service.activate('admin',first.id);await assert.rejects(service.activate('admin',stale.id));
 fail=true;await assert.rejects(service.testCandidate('admin',draft));
 assert.equal((await service.resolve('reply')).key,draft.key);
 fail=false;const expires=await service.testCandidate('admin',draft);now+=16*60000;await assert.rejects(service.activate('admin',expires.id));
});
test('explicit rollback restores previous provider without returning its key',async()=>{
 const store=new MemoryStore(),service=new ProviderConfig(store,env,{test:async()=>{}});
 const candidate=await service.testCandidate('admin',draft);await service.activate('admin',candidate.id);
 const before=await service.status('reply');await service.rollback('admin','reply',before.revision);
 assert.equal((await service.resolve('reply')).key,env.OPENAI_API_KEY);
});
test('untrusted endpoints, keys and models cannot enter configuration',()=>{
 assert.throws(()=>validateProvider({...draft,url:'https://attacker.invalid'}));
 assert.throws(()=>validateProvider({...draft,provider:'custom'}));
 assert.throws(()=>validateProvider({...draft,key:'key\r\nAuthorization: injected'}));
 assert.throws(()=>validateProvider({...draft,model:'../../private?key=secret'}));
});
