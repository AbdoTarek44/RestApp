import {landingHtml,landingCss,landingJs,PUBLIC_ASSETS} from './landing-assets.js';
import {RELEASE,RELEASES} from './download-release.js';
import {AccessStore} from './access-store.js';
import {UsageService} from './usage.js';
import {CHARACTERS} from './character-catalog.js';
const baseHeaders={'x-content-type-options':'nosniff','referrer-policy':'strict-origin-when-cross-origin','x-frame-options':'DENY'};
const csp="default-src 'none'; style-src 'self'; script-src 'self'; img-src 'self'; connect-src 'self'; base-uri 'none'; frame-ancestors 'none'; form-action 'none'";
const immutablePath='/download/'+RELEASE.filename.toLowerCase();
const releasesByPath=new Map(RELEASES.map(release=>['/download/'+release.filename.toLowerCase(),release]));
function staticResponse(request,body,type,cache='public, max-age=300'){
 const headers={...baseHeaders,'content-type':type,'cache-control':cache};
 if(type.startsWith('text/html'))headers['content-security-policy']=csp;
 return new Response(request.method==='HEAD'?null:body,{headers});
}
export async function handlePublicSite(request,env,ctx){
 const path=new URL(request.url).pathname;
 const art=new Map(CHARACTERS.map(c=>['/assets/characters/'+c.id+'.png',c.id]));
 art.set('/assets/maalish-mascot.png','mascot');art.set('/assets/maalish-icon-v15.png','icon');
 if(art.has(path)){
  if(!['GET','HEAD'].includes(request.method))return new Response('Method not allowed',{status:405,headers:{allow:'GET, HEAD'}});
  const bytes=await env.MAALISH_DOWNLOADS?.get('art/v15/'+art.get(path)+'.png','arrayBuffer');
  return bytes?new Response(request.method==='HEAD'?null:bytes,{headers:{...baseHeaders,'content-type':'image/png','cache-control':'public,max-age=86400,immutable'}}):new Response('Not found',{status:404});
 }
 const known=['/','/site.css','/site.js','/download/android','/download/sha256','/api/release'].includes(path)||releasesByPath.has(path)||Object.hasOwn(PUBLIC_ASSETS,path);
 if(!known)return null;
 if(!['GET','HEAD'].includes(request.method))return new Response('Method not allowed',{status:405,headers:{...baseHeaders,allow:'GET, HEAD'}});
 if(path==='/')return staticResponse(request,landingHtml,'text/html; charset=utf-8');
 if(path==='/site.css')return staticResponse(request,landingCss,'text/css; charset=utf-8');
 if(path==='/site.js')return staticResponse(request,landingJs,'text/javascript; charset=utf-8');
 if(Object.hasOwn(PUBLIC_ASSETS,path))return staticResponse(request,Uint8Array.from(atob(PUBLIC_ASSETS[path]),c=>c.charCodeAt(0)),'image/png','public, max-age=86400');
 if(path==='/download/android'){
  if(request.method==='GET'&&env.GOOGLE_OPERATIONS_CREDENTIALS&&ctx?.waitUntil){
    ctx.waitUntil((async()=>{const limit=await env.CHAT_RATE_LIMITER?.limit({key:'download:'+String(request.headers.get('cf-connecting-ip')||'unknown')});if(limit?.success)await new UsageService(new AccessStore(env)).download();})().catch(()=>{}));
  }
  return new Response(null,{status:302,headers:{...baseHeaders,location:immutablePath,'cache-control':'no-cache'}});
 }
 if(path==='/download/sha256')return staticResponse(request,RELEASE.sha256+'  '+RELEASE.filename+'\n','text/plain; charset=utf-8');
 if(path==='/api/release')return staticResponse(request,JSON.stringify({version:RELEASE.version,build:RELEASE.build,label:RELEASE.label,size:RELEASE.size,sha256:RELEASE.sha256,minSdk:RELEASE.minSdk,download:immutablePath}),'application/json; charset=utf-8','no-cache');
 return downloadResponse(request,env.MAALISH_DOWNLOADS,releasesByPath.get(path));
}
export async function downloadResponse(request,kv,release=RELEASE){
 if(!kv)return new Response('Download temporarily unavailable',{status:503,headers:{...baseHeaders,'retry-after':'60','cache-control':'no-store'}});
 const etag='"'+release.sha256+'"';
 const headers={...baseHeaders,'content-type':'application/vnd.android.package-archive',
  'content-disposition':'attachment; filename="'+release.filename+'"','accept-ranges':'bytes',etag,
  'cache-control':'public, max-age=31536000, immutable','x-robots-tag':'noindex','x-checksum-sha256':release.sha256};
 const matches=(request.headers.get('if-none-match')||'').split(',').map(x=>x.trim());
 if(matches.includes(etag)||matches.includes('*'))return new Response(null,{status:304,headers});
 let start=0,end=release.size-1,status=200;
 const range=request.headers.get('range'),ifRange=request.headers.get('if-range');
 if(range&&(!ifRange||ifRange===etag)){
  const match=/^bytes=(\d*)-(\d*)$/.exec(range);
  let valid=!!match&&(match[1]!==''||match[2]!=='');
  if(valid){
   if(match[1]===''){const suffix=Number(match[2]);valid=Number.isSafeInteger(suffix)&&suffix>0;start=Math.max(0,release.size-suffix);}
   else{start=Number(match[1]);if(match[2]!=='')end=Math.min(Number(match[2]),release.size-1);}
   valid=valid&&Number.isSafeInteger(start)&&Number.isSafeInteger(end)&&start>=0&&start<release.size&&end>=start;
  }
  if(!valid)return new Response(null,{status:416,headers:{...headers,'content-range':'bytes */'+release.size}});
  status=206;headers['content-range']=`bytes ${start}-${end}/${release.size}`;
 }
 headers['content-length']=String(end-start+1);
 if(request.method==='HEAD')return new Response(null,{status,headers});
 let offset=0;
 const segments=release.chunks.map(chunk=>{const part={...chunk,offset};offset+=chunk.size;return part;}).filter(p=>p.offset<=end&&p.offset+p.size>start);
 let index=0,cancelled=false;
 const stream=new ReadableStream({
  async pull(controller){
   if(cancelled)return;
   if(index>=segments.length){controller.close();return;}
   try{
    const part=segments[index++],data=await kv.get(part.key,'arrayBuffer');
    if(cancelled)return;
    if(!data||data.byteLength!==part.size)throw new Error('Download part unavailable');
    const bytes=new Uint8Array(data),from=Math.max(0,start-part.offset),to=Math.min(part.size,end-part.offset+1);
    controller.enqueue(bytes.subarray(from,to));
   }catch{if(!cancelled)controller.error(new Error('Download temporarily unavailable'));}
  },
  cancel(){cancelled=true;}
 });
 return new Response(stream,{status,headers});
}
