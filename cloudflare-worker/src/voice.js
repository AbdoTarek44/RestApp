import {verifyFirebaseToken} from './auth.js';
import {googleRequest,unpack,accountAllowed} from './operations.js';
import {getActiveProvider} from './provider-runtime.js';
export const MAX_VOICE_BYTES=560000;
const ID=/^[a-zA-Z0-9]{20,40}$/;
const reply=(data,status=200)=>Response.json(data,{status,headers:{'cache-control':'no-store'}});
const database=env=>`projects/${env.FIREBASE_PROJECT_ID}/databases/maalish/documents`;
const endpoint=name=>'https://firestore.googleapis.com/v1/'+name;
const fields=data=>Object.fromEntries(Object.entries(data).map(([key,value])=>[key,
  typeof value==='number'?{integerValue:String(value)}:{stringValue:value}]));
export function validVoice(bytes,duration){
  return bytes.length>=32&&bytes.length<=MAX_VOICE_BYTES&&new TextDecoder().decode(bytes.slice(4,8))==='ftyp'
    &&Number.isInteger(duration)&&duration>=500&&duration<=90000;
}
async function guard(env,uid,cid){
  const base=database(env),parent=`${base}/users/${uid}/conversations/${cid}`,account=`${base}/operationsUsers/${uid}`;
  const admission=`${base}/admissionConfig/current`,member=`${base}/memberships/${uid}`;
  const [conversation,operations,admissionDoc,memberDoc]=await Promise.all([parent,account,admission,member].map(name=>googleRequest(env,endpoint(name))));
  if(!conversation||unpack(conversation).deleted||unpack(operations).disabled||unpack(operations).deleting)throw new Error('Unavailable');
  if(unpack(admissionDoc).enforce===true&&unpack(memberDoc).active!==true)throw new Error('Unavailable');
  return [conversation,{name:account,...operations},{name:admission,...admissionDoc},{name:member,...memberDoc}].map(doc=>({verify:doc.name,
    currentDocument:doc.updateTime?{updateTime:doc.updateTime}:{exists:false}}));
}
async function commit(env,writes){return googleRequest(env,endpoint(database(env))+':commit','POST',{writes});}

export async function handleVoice(request,env){
  const parts=new URL(request.url).pathname.split('/').filter(Boolean),cid=parts[1],vid=parts[2];
  if(parts[0]!=='voice'||!ID.test(cid||'')||(vid&&!ID.test(vid))||parts.length>3)return reply({error:'Not found'},404);
  let identity;
  try{identity=await verifyFirebaseToken(request.headers.get('authorization')?.match(/^Bearer (\S+)$/i)?.[1],env.FIREBASE_PROJECT_ID);}
  catch{return reply({error:'Authentication required'},401);}
  const uid=identity.sub,collection=`${database(env)}/users/${uid}/conversations/${cid}/voice`,name=`${collection}/${vid}`;
  try{
    // Deletion is allowed after the owner has written a conversation tombstone.
    if(request.method==='DELETE'&&!vid){
      while(true){
        const page=await googleRequest(env,endpoint(collection)+'?pageSize=100');
        if(!page?.documents?.length)break;
        await commit(env,page.documents.map(doc=>({delete:doc.name})));
      }
      return reply({ok:true});
    }
    const checks=await guard(env,uid,cid);
    if(!await accountAllowed(env,identity))return reply({error:'Admission required'},403);
    if(request.method==='GET'&&vid){
      const doc=await googleRequest(env,endpoint(name));
      if(!doc||unpack(doc).status!=='done')return reply({error:'Not found'},404);
      const bytes=Uint8Array.from(atob(doc.fields.audio.bytesValue),c=>c.charCodeAt(0));
      return new Response(bytes,{headers:{'content-type':'audio/mp4','cache-control':'private, no-store','x-content-type-options':'nosniff'}});
    }
    if(request.method!=='POST'||!vid)return reply({error:'Not found'},404);
    const limited=await env.CHAT_RATE_LIMITER.limit({key:`voice:${uid}`});
    if(!limited.success)return reply({error:'Too many requests'},429);
    if(request.headers.get('content-type')!=='audio/mp4'||Number(request.headers.get('content-length'))>MAX_VOICE_BYTES)return reply({error:'Invalid audio'},413);
    const reader=request.body?.getReader();if(!reader)return reply({error:'Invalid audio'},400);
    let length=0;const chunks=[];
    while(true){const {done,value}=await reader.read();if(done)break;length+=value.length;
      if(length>MAX_VOICE_BYTES){await reader.cancel();return reply({error:'Audio too large'},413);}chunks.push(value);}
    const bytes=new Uint8Array(length);let offset=0;for(const chunk of chunks){bytes.set(chunk,offset);offset+=chunk.length;}
    const duration=Number(request.headers.get('x-duration-ms'));
    if(!validVoice(bytes,duration))return reply({error:'Invalid audio'},400);
    const hash=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',bytes))).map(x=>x.toString(16).padStart(2,'0')).join('');
    const existing=await googleRequest(env,endpoint(name)),old=unpack(existing);
    if(existing&&(old.hash!==hash||old.duration!==duration))return reply({error:'Audio ID conflict'},409);
    if(old.status==='done')return reply({transcript:old.transcript});
    if(old.status==='pending'&&Date.now()-old.started<90000)return reply({error:'Audio processing; retry later'},409);
    // Atomic claim prevents double ASR billing on concurrent retries. Parent and
    // account preconditions fence both conversation and account deletion.
    const claim={name,fields:fields({hash,duration,status:'pending',started:Date.now()})};
    try{await commit(env,[...checks,{update:claim,currentDocument:existing?{updateTime:existing.updateTime}:{exists:false}}]);}
    catch{return reply({error:'Audio processing; retry later'},409);}
    const claimed=await googleRequest(env,endpoint(name));
    try{
      const form=new FormData();form.set('file',new Blob([bytes],{type:'audio/mp4'}),'voice.m4a');
      const transcription=await getActiveProvider(env,'transcription');
      form.set('model',transcription.model);form.append('languages[]','ar');
      const response=await fetch('https://api.openai.com/v1/audio/transcriptions',{method:'POST',
        headers:{authorization:`Bearer ${transcription.key}`},body:form,signal:AbortSignal.timeout(30000)});
      if(!response.ok){await response.body?.cancel();throw new Error('ASR unavailable');}
      const result=await response.json(),transcript=typeof result.text==='string'?result.text.trim():'';
      if(!transcript||transcript.length>5000)throw new Error('Unclear audio');
      let binary='';for(const byte of bytes)binary+=String.fromCharCode(byte);
      const finished={name,fields:{...fields({hash,duration,status:'done',started:Date.now(),transcript}),audio:{bytesValue:btoa(binary)}}};
      await commit(env,[...await guard(env,uid,cid),{update:finished,currentDocument:{updateTime:claimed.updateTime}}]);
      return reply({transcript});
    }catch{
      // Release only our own claim. Never recreate a document after deletion.
      await commit(env,[{delete:name,currentDocument:{updateTime:claimed.updateTime}}]).catch(()=>{});
      return reply({error:'تعذّر فهم التسجيل. جرّب إرساله تاني أو سجّل رسالة أوضح.'},502);
    }
  }catch{return reply({error:'التسجيل مش متاح دلوقتي. اتأكد إن الفضفضة اتزامنت وجرّب تاني.'},409);}
}
