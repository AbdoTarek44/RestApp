import {verifyFirebaseToken} from './auth.js';
import {requireAdmin,accountAllowed} from './operations.js';
import {AccessStore} from './access-store.js';
import {AccessError} from './access-service.js';
import {readBody} from './access-api.js';
import {ContentReports} from './content-reports.js';
const response=(v,status=200)=>Response.json(v,{status,headers:{'cache-control':'no-store','x-content-type-options':'nosniff'}});
export async function handleContentReports(request,env){
 const url=new URL(request.url),admin=url.pathname.startsWith('/api/admin/content-reports');
 try{
  let user;try{user=admin?await requireAdmin(request,env):await verifyFirebaseToken(request.headers.get('authorization')?.match(/^Bearer (\S+)$/i)?.[1],env.FIREBASE_PROJECT_ID);}catch{throw new AccessError('authentication_required',admin?403:401);}
  if(!admin&&(user.firebase?.sign_in_provider!=='google.com'||user.email_verified!==true||!await accountAllowed(env,user)))throw new AccessError('account_disabled');
  if(admin&&request.method==='POST'&&request.headers.get('origin')!==url.origin)throw new AccessError('origin_rejected');
  if(!(await env.CHAT_RATE_LIMITER.limit({key:'content-report:'+user.sub})).success)throw new AccessError('report_limit',429);
  const store=new AccessStore(env),service=new ContentReports(store);
  if(!admin){
   if(url.pathname!=='/content-reports'||request.method!=='POST')return response({error:'Not found'},404);
   return response(await service.submit(user.sub,await readBody(request,4096)),201);
  }
  if(request.method==='GET'){
   if(url.pathname==='/api/admin/content-reports'){const cursor=url.searchParams.get('cursor')||'';if(cursor&&!/^[a-f0-9]{64}$/.test(cursor))throw new AccessError('invalid_report',400);return response(await store.page('contentReportQueue',cursor,50));}
   const id=url.pathname.slice('/api/admin/content-reports/'.length);
   return response(await service.detail(id));
  }
  if(url.pathname==='/api/admin/content-reports/close'&&request.method==='POST'){
   const body=await readBody(request,1024);
   if(!body||Object.keys(body).some(k=>!['id','status'].includes(k)))throw new AccessError('invalid_report',400);
   return response(await service.close(body.id,body.status,user.email));
  }
  return response({error:'Not found'},404);
 }catch(e){const code=e instanceof AccessError?e.code:'unavailable';
  return response({code,error:({reply_unavailable:'الرد لسه بيتحفظ أو اتحذف. جرّب تاني بعد المزامنة.',report_limit:'وصلت للحد المتاح. جرّب بعدين.',invalid_report:'راجع بيانات البلاغ.'})[code]||'تعذّر تنفيذ الطلب. سجّل الدخول وجرّب تاني.'},e instanceof AccessError?e.status:503);
 }
}
export async function deleteContentReportData(env,uid){await new ContentReports(new AccessStore(env)).deleteUser(uid);}
