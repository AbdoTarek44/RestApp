import {test} from 'node:test';
import assert from 'node:assert/strict';
import {MemoryStore} from './helpers/memory-store.js';
import {ContentReports} from '../src/content-reports.js';
import {handleContentReports} from '../src/content-report-api.js';
const now=Date.parse('2026-12-09T12:00Z');
function fixture(){const store=new MemoryStore();store.seed('users/one/conversations/chat',{ownerId:'one',deleted:false});for(let i=0;i<7;i++)store.seed('users/one/conversations/chat/messages/m'+i,{ownerId:'one',fromUser:false,text:'Reported reply '+i});return {store,service:new ContentReports(store,{now:()=>now})};}
const body=(i=0)=>({conversationId:'chat',messageId:'m'+i,reason:'unsafe',note:'Please review',consent:true});
test('reports copy only an owned assistant response; duplicate retries create one ticket',async()=>{
 const {store,service}=fixture();const [a,b]=await Promise.all([service.submit('one',body()),service.submit('one',body())]);assert.equal(a.id,b.id);
 const detail=await service.detail(a.id);assert.equal(detail.reply,'Reported reply 0');assert.equal(detail.note,'Please review');assert.equal(detail.status,'open');
 assert.equal((await store.list('contentReportQueue')).length,1);assert.equal((await store.get('contentReportQuota/one')).data.count,1);
 assert.equal('reply' in (await store.get('contentReportQueue/'+a.id)).data,false);
});
test('report validation rejects forged content, traversal, absent consent and user messages',async()=>{
 const {store,service}=fixture();
 for(const bad of [{...body(),reply:'forged'},{...body(),conversationId:'../../two'},{...body(),consent:false},{...body(),reason:'bad'},{...body(),note:'x'.repeat(501)}])await assert.rejects(service.submit('one',bad),e=>e.code==='invalid_report');
 await assert.rejects(service.submit('two',body()),e=>e.code==='reply_unavailable');
 store.seed('users/one/conversations/chat/messages/m0',{ownerId:'one',fromUser:true,text:'private user text'});
 await assert.rejects(service.submit('one',body()),e=>e.code==='reply_unavailable');assert.equal((await store.list('contentReportQueue')).length,0);
});
test('daily quota and disabled/deleting account fences cannot be bypassed',async()=>{
 const {store,service}=fixture();for(let i=0;i<5;i++)await service.submit('one',body(i));
 await assert.rejects(service.submit('one',body(5)),e=>e.code==='report_limit');
 store.seed('operationsUsers/one',{deleting:true});await assert.rejects(service.submit('one',body()),e=>e.code==='account_disabled');
});
test('closing a report removes its text and note; account cleanup removes queue and quota',async()=>{
 const {store,service}=fixture();const {id}=await service.submit('one',body());await service.close(id,'reviewed','admin@example.test');
 assert.equal((await service.detail(id)).reply,'');assert.equal((await service.detail(id)).note,'');assert.equal((await service.detail(id)).status,'reviewed');
 assert.equal((await store.get('users/one/contentReports/'+id)).data,null);assert.equal((await store.list('operationsAudit')).length,1);
 await service.deleteUser('one');assert.equal((await store.list('contentReportQueue')).length,0);assert.equal((await store.get('contentReportQuota/one')).data,null);
});
test('deleted conversations cannot be reported, and account deletion races cannot recreate data',async()=>{
 const {store,service}=fixture();store.seed('users/one/conversations/chat',{ownerId:'one',deleted:true});await assert.rejects(service.submit('one',body()),e=>e.code==='reply_unavailable');
 store.seed('users/one/conversations/chat',{ownerId:'one',deleted:false});const commit=store.commit.bind(store);let first=true;store.commit=async writes=>{if(first){first=false;store.seed('operationsUsers/one',{deleting:true});}return commit(writes);};
 await assert.rejects(service.submit('one',body()),e=>e.code==='account_disabled');assert.equal((await store.list('contentReportQueue')).length,0);
});
test('report API denies unauthenticated users and admins before storage access',async()=>{
 for(const path of ['/content-reports','/api/admin/content-reports']){const r=await handleContentReports(new Request('https://example.test'+path,{method:'POST',body:'{}'}),{});assert.ok([401,403].includes(r.status));}
});
