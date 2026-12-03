import {test} from 'node:test';
import assert from 'node:assert/strict';
import {retention} from '../src/retention.js';
test('retention uses matured exact UTC days, excludes migrated and admin accounts',()=>{
 const first=Date.parse('2026-11-01T23:59:00Z'),members=['open','invitation','existing','admin'].map((source,i)=>({uid:String(i),source,createdAt:first}));
 const rows=[{uid:'0',day:'2026-11-02'},{uid:'0',day:'2026-11-02'},{uid:'1',day:'2026-11-08'}];
 assert.deepEqual(retention(members,rows,{from:'2026-11-01',to:'2026-11-30',now:Date.parse('2026-11-08T23:00Z')}),{1:{eligible:2,returned:1},7:{eligible:0,returned:0}});
 assert.deepEqual(retention(members,rows,{from:'2026-11-01',to:'2026-11-30',now:Date.parse('2026-12-01')}),{1:{eligible:2,returned:1},7:{eligible:2,returned:1}});
});
