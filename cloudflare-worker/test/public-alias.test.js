import {test} from 'node:test';
import assert from 'node:assert/strict';
import publicSite from '../../public-download/src/worker.js';
const upstreamOrigin='https://maalish-ai.maalish-abdotarek44.workers.dev';
const request=(path='/',options={})=>new Request('https://maalish.pages.dev'+path,options);
test('Pages address serves the page without exposing the old canonical origin',async()=>{
 const old=globalThis.fetch;let called;
 globalThis.fetch=async(url,options)=>{called={url,options};return new Response('<link rel="canonical" href="'+upstreamOrigin+'/"><meta content="'+upstreamOrigin+'/assets/maalish-icon.png">',{headers:{'content-type':'text/html; charset=utf-8'}});};
 try{const response=await publicSite.fetch(request('/?tracking=ignored'));const text=await response.text();assert.equal(response.status,200);assert.ok(text.includes('https://maalish.pages.dev/'));assert.equal(text.includes('abdotarek44'),false);assert.equal(called.url,upstreamOrigin+'/');assert.equal(called.options.redirect,'manual');}finally{globalThis.fetch=old;}
});
test('Pages download stays on the new address and forwards range headers, not credentials',async()=>{
 const old=globalThis.fetch;let received;
 globalThis.fetch=async(url,options)=>{received=options;return new Response(null,{status:302,headers:{location:'/download/maalish-v12.apk'}});};
 try{const response=await publicSite.fetch(request('/download/android',{headers:{range:'bytes=10-20',authorization:'Bearer must-not-forward',cookie:'private-cookie'}}));assert.equal(response.headers.get('location'),'https://maalish.pages.dev/download/maalish-v12.apk');assert.equal(received.headers.get('range'),'bytes=10-20');assert.equal(received.headers.has('authorization'),false);assert.equal(received.headers.has('cookie'),false);}finally{globalThis.fetch=old;}
});
test('Pages streams APK bytes and metadata unchanged',async()=>{
 const old=globalThis.fetch;globalThis.fetch=async()=>new Response(Uint8Array.from([2,3,4]),{status:206,headers:{'content-range':'bytes 2-4/10','content-type':'application/vnd.android.package-archive','content-length':'3'}});
 try{const r=await publicSite.fetch(request('/download/maalish-v12.apk'));assert.equal(r.status,206);assert.equal(r.headers.get('content-range'),'bytes 2-4/10');assert.deepEqual([...new Uint8Array(await r.arrayBuffer())],[2,3,4]);}finally{globalThis.fetch=old;}
});
test('Pages public alias cannot proxy admin, account, chat or arbitrary paths',async()=>{
 for(const path of ['/admin','/api/admin/users','/chat','/account','/anything','/download/https://evil.test'])assert.equal((await publicSite.fetch(request(path))).status,404);
 assert.equal((await publicSite.fetch(request('/',{method:'POST'}))).status,405);
});
test('Pages fails generically on upstream failures and rejects unexpected redirect origins',async()=>{
 const old=globalThis.fetch;
 try{globalThis.fetch=async()=>{throw Error('private upstream detail');};const r=await publicSite.fetch(request());assert.equal(r.status,502);assert.equal((await r.text()).includes('private upstream detail'),false);
 globalThis.fetch=async()=>new Response(null,{status:302,headers:{location:'https://unexpected.test/'}});assert.equal((await publicSite.fetch(request('/download/android'))).status,502);
 }finally{globalThis.fetch=old;}
});

test('Pages keeps V13-V17 immutable APK links available',async()=>{
 const old=globalThis.fetch;globalThis.fetch=async()=>new Response(null,{status:200});
 try{for(const version of [13,14,15,16,17])assert.equal((await publicSite.fetch(request('/download/maalish-v'+version+'.apk'))).status,200);}
 finally{globalThis.fetch=old;}
});
