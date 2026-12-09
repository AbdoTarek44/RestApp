const ORIGIN='https://maalish-ai.maalish-abdotarek44.workers.dev';
const PUBLIC_ORIGIN='https://maalish.pages.dev';
const ALLOWED=new Set(['/','/site.css','/site.js','/assets/maalish-icon.png','/assets/maalish-icon-v15.png','/assets/maalish-mascot.png','/assets/increase-logo.png','/privacy','/delete-account','/download/android','/download/maalish-v12.apk','/download/maalish-v13.apk','/download/maalish-v14.apk','/download/maalish-v15.apk','/download/maalish-v16.apk','/download/maalish-v17.apk','/download/sha256','/api/release']);
const fail=(status,text)=>new Response(text,{status,headers:{'content-type':'text/plain; charset=utf-8','cache-control':'no-store','x-content-type-options':'nosniff'}});
export default {
 async fetch(request){
  const incoming=new URL(request.url);
  if(!ALLOWED.has(incoming.pathname))return fail(404,'Not found');
  if(!['GET','HEAD'].includes(request.method))return new Response('Method not allowed',{status:405,headers:{allow:'GET, HEAD','x-content-type-options':'nosniff'}});
  try{
   const forwarded=new Headers();
   for(const name of ['range','if-range','if-none-match','if-modified-since']){const value=request.headers.get(name);if(value)forwarded.set(name,value);}
   const upstream=await fetch(ORIGIN+incoming.pathname,{method:request.method,headers:forwarded,redirect:'manual'});
   const headers=new Headers(upstream.headers);
   const location=headers.get('location');
   if(location){const target=new URL(location,ORIGIN);if(target.origin!==ORIGIN)return fail(502,'Service temporarily unavailable');headers.set('location',incoming.origin+target.pathname+target.search);}
   if((headers.get('content-type')||'').includes('text/html')){
    headers.delete('content-length');headers.delete('content-encoding');headers.delete('etag');
    if(request.method==='HEAD')return new Response(null,{status:upstream.status,headers});
    const html=(await upstream.text()).replaceAll(ORIGIN,PUBLIC_ORIGIN);
    return new Response(html,{status:upstream.status,headers});
   }
   return new Response(request.method==='HEAD'?null:upstream.body,{status:upstream.status,headers});
  }catch{return fail(502,'Service temporarily unavailable');}
 }
};
