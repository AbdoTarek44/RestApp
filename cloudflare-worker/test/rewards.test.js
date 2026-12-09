import {test} from 'node:test';
import assert from 'node:assert/strict';
import {MemoryStore} from './helpers/memory-store.js';
import {RewardService,validateRules} from '../src/rewards.js';
const day=Date.parse('2026-12-08T12:00Z');
function setup(){const store=new MemoryStore();let time=day;const source={ownerId:'one',closed:true,userCount:2,assistantCount:2,version:null};
 const service=new RewardService(store,{now:()=>time,source:async()=>({...source})});return {store,service,source,tick:()=>time+=86400000};}
test('12 starters are open, 12 rewards locked and selection cannot bypass ownership',async()=>{
 const {service}=setup(),s=await service.snapshot('one');assert.equal(s.catalog.filter(c=>c.tier==='starter').length,12);assert.equal(s.catalog.filter(c=>c.tier==='reward').length,12);
 await assert.rejects(service.select('one','chief'),e=>e.code==='avatar_locked');await service.select('one','fizzo');assert.equal((await service.snapshot('one')).avatarId,'fizzo');
});
test('completion is deduplicated, caps at two per UTC date and requires two exchanges',async()=>{
 const {service,source,tick}=setup();
 const results=await Promise.all([service.event('one','chat1','finish'),service.event('one','chat1','finish')]);
 assert.equal((await service.snapshot('one')).progress.completed,1);assert.ok(results.some(r=>r.newlyUnlocked.includes('wedan')));
 await service.event('one','chat2','finish');await service.event('one','chat3','finish');assert.equal((await service.snapshot('one')).progress.completed,2);
 tick();source.assistantCount=1;await service.event('one','chat4','finish');assert.equal((await service.snapshot('one')).progress.completed,2);
 source.assistantCount=2;await service.event('one','chat5','finish');assert.equal((await service.snapshot('one')).progress.completed,3);
});
test('resuming requires an open baseline plus a later user and assistant turn; days are unique not streaks',async()=>{
 const {service,source,tick}=setup();await service.event('one','chat1','open');await service.event('one','chat1','activity');assert.equal((await service.snapshot('one')).progress.resumedDays,0);
 source.userCount++;source.assistantCount++;await service.event('one','chat1','activity');assert.equal((await service.snapshot('one')).progress.resumedDays,1);
 await service.event('one','chat1','activity');assert.equal((await service.snapshot('one')).progress.resumedDays,1);
 tick();tick();await service.event('one','chat1','activity');assert.equal((await service.snapshot('one')).progress.activeDays,2);assert.equal((await service.snapshot('one')).progress.resumedDays,1);
});
test('ownership/account fences reject events and grants after disable or deletion',async()=>{
 const {store,service,source}=setup();source.ownerId='someone-else';await assert.rejects(service.event('one','chat1','finish'),e=>e.code==='conversation_unavailable');
 store.seed('operationsUsers/one',{deleting:true});await assert.rejects(service.grant('one','chief'),e=>e.code==='account_disabled');
});
test('earned ownership survives raising thresholds and disabling; admin grants are idempotent',async()=>{
 const {service}=setup();await service.event('one','chat1','finish');let s=await service.snapshot('one');
 await service.updateRules(s.revision,s.rules.map(r=>r.id==='wedan'?{...r,enabled:false,threshold:100}:r));
 await service.select('one','wedan');await service.grant('one','chief');await service.grant('one','chief');s=await service.snapshot('one');assert.ok(s.earned.includes('chief'));assert.ok(s.earned.includes('wedan'));assert.equal(s.avatarId,'wedan');
 await assert.rejects(service.updateRules(null,s.rules),e=>e.code==='configuration_changed');
 assert.throws(()=>validateRules([{id:'unknown',metric:'completed',threshold:1,enabled:true}]));
});

test('completion needs explicit close and source roles, not merely activity or opening',async()=>{
 const {service,source}=setup();source.closed=false;await service.event('one','chat1','finish');assert.equal((await service.snapshot('one')).progress.completed,0);
 source.closed=true;source.userCount=0;source.assistantCount=8;await service.event('one','chat2','finish');assert.equal((await service.snapshot('one')).progress.completed,0);
 await assert.rejects(service.event('one','../another','finish'),e=>e.code==='invalid_event');
});

test('account deletion race cannot recreate progress after the fence changes',async()=>{
 const {store,service}=setup(),commit=store.commit.bind(store);let injected=false;
 store.commit=async writes=>{if(!injected&&writes.some(w=>w.path==='rewardMembers/one')){injected=true;store.seed('operationsUsers/one',{deleting:true});}return commit(writes);};
 await assert.rejects(service.event('one','chat1','finish'),e=>e.code==='account_disabled');assert.equal((await store.get('rewardMembers/one')).data,null);
});
