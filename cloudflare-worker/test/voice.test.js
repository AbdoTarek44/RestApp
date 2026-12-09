import {test,beforeEach} from 'node:test';
import assert from 'node:assert/strict';
import {handleVoice,validVoice,MAX_VOICE_BYTES} from '../src/voice.js';
const pair=await crypto.subtle.generateKey({name:'RSASSA-PKCS1-v1_5',modulusLength:2048,publicExponent:new Uint8Array([1,0,1]),hash:'SHA-256'},true,['sign','verify']);
const jwk={...await crypto.subtle.exportKey('jwk',pair.publicKey),kid:'voice-test',alg:'RS256'};
const pem='-----BEGIN PRIVATE KEY-----\n'+Buffer.from(await crypto.subtle.exportKey('pkcs8',pair.privateKey)).toString('base64')+'\n-----END PRIVATE KEY-----';
const env={FIREBASE_PROJECT_ID:'voice-test',OPENAI_API_KEY:'fake-private',GOOGLE_OPERATIONS_CREDENTIALS:JSON.stringify({client_email:'fake@example.com',private_key:pem}),CHAT_RATE_LIMITER:{limit:async()=>({success:true})}};
const base='projects/voice-test/databases/maalish/documents/',cid='C'.repeat(24),vid='V'.repeat(24),parent=`users/user1/conversations/${cid}`,audio=`${parent}/voice/${vid}`;
const store=new Map();let sequence=0,asr=0,eraseDuringAsr=false,failAsr=false;
const f=v=>typeof v==='boolean'?{booleanValue:v}:typeof v==='number'?{integerValue:String(v)}:{stringValue:v};
function seed(path,values){const doc={name:base+path,fields:Object.fromEntries(Object.entries(values).map(([k,v])=>[k,f(v)])),updateTime:'rev'+(++sequence)};store.set(path,doc);return doc;}
globalThis.fetch=async(url,options={})=>{
  const path=String(url);
  if(path.includes('/jwk/'))return Response.json({keys:[jwk]});
  if(path.includes('oauth2.googleapis.com'))return Response.json({access_token:'fake',expires_in:3600});
  if(path.includes('/audio/transcriptions')){
    asr++;assert.equal(options.body.get('model'),'gpt-transcribe');assert.equal(options.body.get('languages[]'),'ar');
    assert.equal(options.headers.authorization,'Bearer fake-private');
    if(eraseDuringAsr){seed(parent,{deleted:true});store.delete(audio);}
    return failAsr?Response.json({error:'private provider body'},{status:500}):Response.json({text:'كلام خاص لا يظهر في الفقاعة'});
  }
  if(path.endsWith(':commit')){
    const {writes}=JSON.parse(options.body);
    for(const write of writes){const key=(write.verify||write.update?.name||write.delete).slice(base.length),old=store.get(key),condition=write.currentDocument;
      if(condition?.exists===false&&old||condition?.updateTime&&condition.updateTime!==old?.updateTime)return Response.json({error:'conflict'},{status:409});}
    for(const write of writes){if(write.update)store.set(write.update.name.slice(base.length),{...write.update,updateTime:'rev'+(++sequence)});if(write.delete)store.delete(write.delete.slice(base.length));}
    return Response.json({writeResults:[]});
  }
  const key=decodeURIComponent(path.split('/documents/')[1]?.split('?')[0]||'');
  if(path.includes('?pageSize='))return Response.json({documents:[...store.values()].filter(d=>d.name.startsWith(base+key+'/'))});
  return store.has(key)?Response.json(store.get(key)):Response.json({error:'missing'},{status:404});
};
const encode=value=>Buffer.from(JSON.stringify(value)).toString('base64url');
async function token(uid='user1'){
  const now=Math.floor(Date.now()/1000),raw=encode({alg:'RS256',kid:jwk.kid})+'.'+encode({aud:env.FIREBASE_PROJECT_ID,iss:'https://securetoken.google.com/'+env.FIREBASE_PROJECT_ID,sub:uid,iat:now-1,auth_time:now-1,exp:now+3600});
  return raw+'.'+Buffer.from(await crypto.subtle.sign('RSASSA-PKCS1-v1_5',pair.privateKey,new TextEncoder().encode(raw))).toString('base64url');
}
function bytes(){const value=new Uint8Array(64);value.set(new TextEncoder().encode('ftyp'),4);return value;}
async function call(method='POST',uid='user1',body=bytes(),target=vid){
  return handleVoice(new Request(`https://example.com/voice/${cid}${target?'/'+target:''}`,{method,headers:{authorization:'Bearer '+await token(uid),'content-type':'audio/mp4','x-duration-ms':'1000'},...(method==='POST'?{body}:{} )}),env);
}
beforeEach(()=>{store.clear();seed(parent,{deleted:false});asr=0;eraseDuringAsr=false;failAsr=false;});
test('voice validation rejects fake formats, excessive durations and unbounded files',()=>{
  assert.equal(validVoice(bytes(),1000),true);assert.equal(validVoice(bytes(),90001),false);
  assert.equal(validVoice(new Uint8Array(64),1000),false);assert.equal(validVoice(new Uint8Array(MAX_VOICE_BYTES+1),1000),false);
});
test('voice requires authentication and owner parent; never exposes another user audio',async()=>{
  assert.equal((await handleVoice(new Request(`https://example.com/voice/${cid}/${vid}`),env)).status,401);
  assert.equal((await call('POST','user2')).status,409);assert.equal(asr,0);
  assert.equal((await call()).status,200);assert.equal((await call('GET','user2')).status,409);
  seed('operationsUsers/user1',{disabled:true});assert.equal((await call('GET')).status,409);
});
test('retry is idempotent and private audio playback uses no public URL',async()=>{
  assert.equal((await call()).status,200);assert.equal((await call()).status,200);assert.equal(asr,1);
  const response=await call('GET');assert.equal(response.status,200);assert.equal(response.headers.get('cache-control'),'private, no-store');
  assert.deepEqual(new Uint8Array(await response.arrayBuffer()),bytes());
  const different=bytes();different[60]=1;assert.equal((await call('POST','user1',different)).status,409);
});
test('pending claim blocks duplicate processing and failed ASR can explicitly retry',async()=>{
  failAsr=true;const failure=await call();assert.equal(failure.status,502);assert.doesNotMatch(await failure.text(),/provider body|fake-private/);
  assert.equal(store.has(audio),false);failAsr=false;assert.equal((await call()).status,200);
  store.get(audio).fields.status={stringValue:'pending'};
  assert.equal((await call()).status,409);assert.equal(asr,2);
});
test('deletion during transcription cannot resurrect audio; deletion purges recordings',async()=>{
  eraseDuringAsr=true;assert.equal((await call()).status,502);assert.equal(store.has(audio),false);
  eraseDuringAsr=false;seed(parent,{deleted:false});await call();seed(parent,{deleted:true});
  assert.equal((await call('DELETE','user1',undefined,null)).status,200);assert.equal(store.has(audio),false);
  assert.equal((await call()).status,409);
});
