import {test} from 'node:test';
import assert from 'node:assert/strict';
import {AccessService,AccessError,validateAccessConfig} from '../src/access-service.js';
class Store {
  docs=new Map();sequence=0;
  async get(path){const doc=this.docs.get(path);return doc?structuredClone(doc):{data:null,version:null};}
  async commit(writes){
    for(const write of writes)if((this.docs.get(write.path)?.version??null)!==write.version)throw Object.assign(Error('conflict'),{conflict:true});
    for(const write of writes)if(write.data!==undefined)this.docs.set(write.path,{data:structuredClone(write.data),version:String(++this.sequence)});
  }
  async list(collection,filters=[]){return [...this.docs].filter(([path,doc])=>path.startsWith(collection+'/')&&path.split('/').length===2&&filters.every(([key,value])=>doc.data[key]===value)).map(([path,doc])=>({id:path.split('/')[1],...structuredClone(doc.data)}));}
  seed(path,data){this.docs.set(path,{data,version:String(++this.sequence)});}
}
const user=uid=>({uid,email:uid+'@example.com',createdAt:1000,admin:false});
const settings={mode:'open',maxMembers:0,openUntil:0,defaultAllowance:3,existingBefore:0,enforce:true};
function setup(config={}){const store=new Store();store.seed('admissionConfig/current',{...settings,...config});return {store,service:new AccessService(store,{now:()=>100000})};}
test('open admission is idempotent; closing signup keeps current members',async()=>{
  const {store,service}=setup();await service.admit(user('one'));await service.admit(user('one'));
  assert.equal((await store.get('admissionStats/current')).data.members,1);
  store.seed('admissionConfig/current',{...settings,mode:'closed'});
  assert.equal((await service.admit(user('one'))).allowed,true);
  await assert.rejects(service.admit(user('two')),error=>error instanceof AccessError&&error.code==='closed');
});
test('last open slot is atomic; cap changes mode to invitations',async()=>{
  const {store,service}=setup({maxMembers:1});
  const results=await Promise.allSettled([service.admit(user('one')),service.admit(user('two'))]);
  assert.equal(results.filter(value=>value.status==='fulfilled').length,1);
  assert.equal((await store.get('admissionStats/current')).data.members,1);
  assert.equal((await service.publicConfig()).mode,'invite');
});
test('expired open period requires invitation; existing Google migration and admin remain allowed',async()=>{
  const {service}=setup({openUntil:99999,existingBefore:500});
  await assert.rejects(service.admit(user('new')),error=>error.code==='invitation_required');
  assert.equal((await service.admit({...user('legacy'),createdAt:100})).allowed,true);
  assert.equal((await service.admit({...user('admin'),admin:true})).allowed,true);
});
test('issuing consumes allowance once; redeem is bound, atomic and idempotent',async()=>{
  const {store,service}=setup();await service.admit(user('owner'));
  const first=await service.issue('owner',{requestId:'request-first-00001'});
  const same=await service.issue('owner',{requestId:'request-first-00001'});
  assert.equal(first.code,same.code);assert.equal((await store.get('memberships/owner')).data.remaining,2);
  store.seed('admissionConfig/current',{...settings,mode:'invite'});
  const results=await Promise.allSettled([service.admit(user('one'),first.code),service.admit(user('two'),first.code)]);
  assert.equal(results.filter(value=>value.status==='fulfilled').length,1);
  const admitted=results[0].status==='fulfilled'?'one':'two';assert.equal((await service.admit(user(admitted),first.code)).allowed,true);
  assert.equal((await store.get('invitations/'+first.id)).data.used,1);
});
test('quota removal and revoked, expired or targeted codes cannot be bypassed',async()=>{
  const {store,service}=setup();await service.admit(user('owner'));
  const invite=await service.issue('owner',{requestId:'request-allowed-001'});
  await service.setAllowance('owner',0,true);await assert.rejects(service.issue('owner',{requestId:'request-forbidden-1'}),error=>error.code==='no_allowance');
  store.seed('admissionConfig/current',{...settings,mode:'invite'});
  await assert.rejects(service.admit(user('one'),invite.code),error=>error.code==='invalid_invitation');
  const targeted=await service.issue('admin',{requestId:'request-targeted-01',targetUid:'one',maxUses:1,expiresAt:110000},true);
  await assert.rejects(service.admit(user('two'),targeted.code),error=>error.code==='invalid_invitation');
  assert.equal((await service.admit(user('one'),targeted.code)).allowed,true);
});
test('disabled and deleting accounts cannot admit or issue invitations',async()=>{
  const {store,service}=setup();store.seed('operationsUsers/one',{disabled:true});
  await assert.rejects(service.admit(user('one')),error=>error.code==='account_disabled');
  await service.admit(user('owner'));store.seed('operationsUsers/owner',{deleting:true});
  await assert.rejects(service.issue('owner',{requestId:'request-disabled-1'}),error=>error.code==='account_disabled');
});
test('requests are owner scoped, bounded, and approval is explicit',async()=>{
  const {service}=setup({mode:'invite'});
  await service.request(user('one'),'محتاج أجرب');
  const requested=await service.status('one');assert.equal(requested.request.status,'pending');assert.equal(requested.allowed,false);
  assert.equal((await service.status('two')).request,null);
  await service.decideRequest('one','approve','admin');
  assert.equal((await service.status('one')).request.status,'approved');
  assert.equal((await service.admit(user('one'))).allowed,true);
});
test('configuration rejects unsafe or ambiguous limits',()=>{
  assert.throws(()=>validateAccessConfig({...settings,mode:'anything'}));
  assert.throws(()=>validateAccessConfig({...settings,defaultAllowance:-1}));
  assert.throws(()=>validateAccessConfig({...settings,maxMembers:1.5}));
  assert.throws(()=>validateAccessConfig({...settings,privileged:true}));
});

test('explicit approval admits from a closed waitlist; re-approval replaces a revoked code',async()=>{
  const {service}=setup({mode:'closed'});
  await service.request(user('one'),'synthetic');
  const first=await service.decideRequest('one','approve','admin');
  await service.decideRequest('one','decline','admin');
  const second=await service.decideRequest('one','approve','admin');
  assert.notEqual(second.code,first.code);
  assert.equal((await service.admit(user('one'))).allowed,true);
});
