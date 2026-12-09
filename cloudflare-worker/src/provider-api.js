import {requireAdmin} from './operations.js';
import {AccessStore} from './access-store.js';
import {AccessError} from './access-service.js';
import {ProviderConfig} from './provider-config.js';
import {testProvider,clearProviderCache} from './provider-runtime.js';
import {readBody} from './access-api.js';
const respond=(value,status=200)=>Response.json(value,{status,headers:{'cache-control':'no-store','x-content-type-options':'nosniff'}});
const messages={provider_test_failed:'اختبار الاتصال أو صيغة الرد ما نجحش. الإعدادات الحالية لسه شغالة.',configuration_changed:'الإعدادات اتغيرت بعد الاختبار. اختبر الاختيار من جديد.',key_required:'اكتب مفتاح الخدمة دي الأول.',invalid_provider:'راجع الخدمة والموديل والمفتاح.',encryption_unavailable:'تشفير إعدادات الخدمة لسه مش متاح.'};
export async function handleProviderAdmin(request,env){
  let actor;try{actor=await requireAdmin(request,env);}catch{return respond({error:'وصول إداري مطلوب.'},403);}
  const url=new URL(request.url),store=new AccessStore(env),service=new ProviderConfig(store,env,{test:testProvider});
  try{
    if(request.method==='GET'&&url.pathname==='/api/admin/providers')return respond({reply:await service.status('reply'),transcription:await service.status('transcription')});
    if(request.method!=='POST')return respond({error:'Not found'},404);
    if(request.headers.get('origin')!==url.origin)return respond({error:'Origin rejected'},403);
    if(!(await env.CHAT_RATE_LIMITER.limit({key:'provider-config:'+actor.sub})).success)return respond({error:'محاولات كتير. استنى شوية وجرّب تاني.'},429);
    const body=await readBody(request);
    if(!body||typeof body!=='object'||Array.isArray(body))throw new AccessError('invalid_provider',400);
    let result,action;
    if(url.pathname==='/api/admin/providers/test'){result=await service.testCandidate(actor.sub,body);action='provider-tested';}
    else if(url.pathname==='/api/admin/providers/activate'&&Object.keys(body).length===1){result=await service.activate(actor.sub,body.id);action='provider-activated';clearProviderCache(env);}
    else if(url.pathname==='/api/admin/providers/rollback'&&Object.keys(body).every(key=>['purpose','revision'].includes(key))){result=await service.rollback(actor.sub,body.purpose,body.revision);action='provider-rollback';clearProviderCache(env);}
    else return respond({error:'Not found'},404);
    const path='operationsAudit/'+crypto.randomUUID(),doc=await store.get(path);await store.commit([{path,version:doc.version,data:{admin:actor.email,action,target:result.purpose+':'+(result.provider||'')+':'+(result.model||''),at:new Date().toISOString()}}]);
    return respond(result);
  }catch(error){return respond({error:error instanceof AccessError?(messages[error.code]||'الطلب غير متاح. اختبر الاختيار من جديد.'):'تعذّر حفظ إعدادات الخدمة.'},error instanceof AccessError?error.status:503);}
}
