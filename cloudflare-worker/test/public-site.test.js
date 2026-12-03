import {test} from 'node:test';
import assert from 'node:assert/strict';
import {handlePublicSite,downloadResponse} from '../src/public-site.js';
import {RELEASE,RELEASES} from '../src/download-release.js';
const release={filename:'Maalish-test.apk',size:10,sha256:'a'.repeat(64),chunks:[{key:'a',size:4},{key:'b',size:4},{key:'c',size:2}]};
function fixture(){const calls=[],data={a:[0,1,2,3],b:[4,5,6,7],c:[8,9]};return {calls,kv:{get:async(key,type)=>{assert.equal(type,'arrayBuffer');calls.push(key);return Uint8Array.from(data[key]).buffer;}}};}
const req=(headers={},method='GET')=>new Request('https://example.com/download/test.apk',{method,headers});
test('public landing and assets need no account, respect methods and do not expose admin access',async()=>{
 const page=await handlePublicSite(new Request('https://example.com/'),{});assert.equal(page.status,200);const text=await page.text();
 assert.ok(text.includes('نزّل معلش للأندرويد'));assert.ok(text.includes('Increase'));assert.ok(text.includes('/download/android'));assert.equal(text.includes('href="/admin"'),false);
 assert.ok(page.headers.get('content-security-policy').includes("script-src 'self'"));
 const icon=await handlePublicSite(new Request('https://example.com/assets/maalish-icon.png'),{});assert.equal(icon.headers.get('content-type'),'image/png');assert.ok((await icon.arrayBuffer()).byteLength>0);
 assert.equal((await handlePublicSite(new Request('https://example.com/',{method:'POST'}),{})).status,405);
 assert.equal(await handlePublicSite(new Request('https://example.com/api/admin/users'),{}),null);
});
test('latest download redirects only to the immutable local APK path',async()=>{
 const response=await handlePublicSite(new Request('https://example.com/download/android'),{});assert.equal(response.status,302);assert.equal(response.headers.get('location'),'/download/'+RELEASE.filename.toLowerCase());
});
test('every published immutable APK path keeps its own original hash and size',async()=>{
 for(const item of RELEASES){
  const response=await handlePublicSite(new Request('https://example.com/download/'+item.filename.toLowerCase(),{method:'HEAD'}),{MAALISH_DOWNLOADS:{get:()=>{throw Error('HEAD must not read storage');}}});
  assert.equal(response.status,200);assert.equal(response.headers.get('x-checksum-sha256'),item.sha256);assert.equal(Number(response.headers.get('content-length')),item.size);
 }
});
test('download reassembles exact bytes and declares safe resumable attachment headers',async()=>{
 const {kv,calls}=fixture(),response=await downloadResponse(req(),kv,release);
 assert.equal(response.status,200);assert.equal(response.headers.get('content-length'),'10');assert.equal(response.headers.get('accept-ranges'),'bytes');
 assert.match(response.headers.get('content-disposition'),/^attachment;/);assert.equal(response.headers.get('x-content-type-options'),'nosniff');
 assert.deepEqual([...new Uint8Array(await response.arrayBuffer())],[0,1,2,3,4,5,6,7,8,9]);assert.deepEqual(calls,['a','b','c']);
});
test('range and suffix downloads cross chunk boundaries without serving wrong bytes',async()=>{
 for(const [range,expected,header]of [['bytes=3-7',[3,4,5,6,7],'bytes 3-7/10'],['bytes=-3',[7,8,9],'bytes 7-9/10'],['bytes=8-999',[8,9],'bytes 8-9/10']]){
  const {kv}=fixture(),response=await downloadResponse(req({range}),kv,release);assert.equal(response.status,206);assert.equal(response.headers.get('content-range'),header);
  assert.deepEqual([...new Uint8Array(await response.arrayBuffer())],expected);
 }
});
test('invalid ranges, missing storage, HEAD and conditional requests behave without reading the APK',async()=>{
 for(const range of ['bytes=10-','bytes=7-3','bytes=-0','bytes=0-1,3-5','bytes=not-a-number']){
  const {kv,calls}=fixture(),response=await downloadResponse(req({range}),kv,release);assert.equal(response.status,416);assert.equal(calls.length,0);
 }
 const {kv,calls}=fixture();const head=await downloadResponse(req({},'HEAD'),kv,release);assert.equal(head.status,200);assert.equal((await head.arrayBuffer()).byteLength,0);assert.equal(calls.length,0);
 const cached=await downloadResponse(req({'if-none-match':'"'+release.sha256+'"'}),kv,release);assert.equal(cached.status,304);assert.equal(calls.length,0);
 assert.equal((await downloadResponse(req(),null,release)).status,503);
});
test('changed If-Range falls back to a full file and corrupted chunks fail the stream',async()=>{
 const {kv}=fixture(),full=await downloadResponse(req({range:'bytes=3-7','if-range':'"old"'}),kv,release);assert.equal(full.status,200);assert.equal((await full.arrayBuffer()).byteLength,10);
 const broken=await downloadResponse(req(),{get:async()=>null},release);await assert.rejects(broken.arrayBuffer());
});
