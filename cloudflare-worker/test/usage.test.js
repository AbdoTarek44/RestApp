import {test} from 'node:test';
import assert from 'node:assert/strict';
import {UsageService} from '../src/usage.js';
import {MemoryStore} from './helpers/memory-store.js';
const id='I'.repeat(24),session='S'.repeat(24),start={installId:id,sessionId:session,seq:0,seconds:0,version:'0.14.0+15'};
test('reported first launch and foreground session are idempotent',async()=>{
 const store=new MemoryStore(),service=new UsageService(store,{now:()=>100000});
 await service.record('one',start);await service.record('one',start);
 assert.equal((await store.get('operationsMetrics/current')).data.firstLaunches,1);
 assert.equal((await store.get('operationsUsageDaily/1970-01-01')).data.sessions,1);
});
test('time is bounded by elapsed server time and duplicate heartbeats never inflate it',async()=>{
 let now=100000;const store=new MemoryStore(),service=new UsageService(store,{now:()=>now});
 await service.record('one',start);now+=30000;
 await service.record('one',{...start,seq:1,seconds:30});await service.record('one',{...start,seq:1,seconds:30});
 assert.equal((await store.get('operationsMetrics/current')).data.seconds,30);
 now+=1000;await service.record('one',{...start,seq:2,seconds:30});
 assert.ok((await store.get('operationsMetrics/current')).data.seconds<=33);
 await assert.rejects(service.record('one',{...start,seq:3,seconds:3600}));
});
test('sessions cannot skip sequence or change installation; users stay isolated',async()=>{
 const store=new MemoryStore(),service=new UsageService(store,{now:()=>100000});
 await service.record('one',start);
 await assert.rejects(service.record('one',{...start,seq:2,seconds:30}));
 await assert.rejects(service.record('one',{...start,installId:'J'.repeat(24),seq:1,seconds:1}));
 await service.record('two',start);
 const daily=(await store.get('operationsUsageDaily/1970-01-01')).data;
 assert.equal(daily.activeUsers,2);assert.equal(daily.firstLaunches,2);
});
test('download-link requests are separate from first launches and contain no personal content',async()=>{
 const store=new MemoryStore(),service=new UsageService(store,{now:()=>100000});
 await service.download();await service.download();
 const totals=(await store.get('operationsMetrics/current')).data;
 assert.equal(totals.downloadRequests,2);assert.equal(totals.firstLaunches||0,0);
 assert.equal(JSON.stringify([...store.docs]).includes('email'),false);
 await assert.rejects(service.record('one',{...start,message:'private'}));
});
