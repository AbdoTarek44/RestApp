import {verifyFirebaseToken} from './auth.js';
import {accountAllowed,requireAdmin,googleRequest} from './operations.js';
import {AccessStore} from './access-store.js';
import {AccessError} from './access-service.js';
import {UsageService} from './usage.js';
import {AccessService} from './access-service.js';
import {readBody} from './access-api.js';
import {retention} from './retention.js';
import {CHARACTERS} from './character-catalog.js';
import {selectRewardAvatar} from './reward-api.js';
export const AVATAR_IDS=['youssef','adam','omar','salma','nour','laila','lolo','bebo','zizo'];
const respond=(data,status=200)=>Response.json(data,{status,headers:{'cache-control':'no-store','x-content-type-options':'nosniff'}});
export async function handleMember(request,env){
  try{
    const url=new URL(request.url),admin=url.pathname==='/api/admin/usage';
    let user;
    try{user=admin?await requireAdmin(request,env):await verifyFirebaseToken(request.headers.get('authorization')?.match(/^Bearer (\S+)$/i)?.[1],env.FIREBASE_PROJECT_ID);}catch{return respond({error:'Authentication required'},401);}
    const store=new AccessStore(env);
    if(admin){
      if(request.method!=='GET')return respond({error:'Not found'},404);
      const from=url.searchParams.get('from'),to=url.searchParams.get('to');
      if(!/^\d{4}-\d{2}-\d{2}$/.test(from||'')||!/^\d{4}-\d{2}-\d{2}$/.test(to||'')||!Number.isFinite(Date.parse(from))||!Number.isFinite(Date.parse(to))||Date.parse(to)<Date.parse(from)||Date.parse(to)-Date.parse(from)>=90*86400000)return respond({error:'اختار فترة صحيحة لا تزيد عن ٩٠ يومًا.'},400);
      const [total,days,cohortRows]=await Promise.all([store.get('operationsMetrics/current'),store.list('operationsUsageDaily'),
        googleRequest(env,store.url+':runQuery','POST',{structuredQuery:{from:[{collectionId:'usageDays',allDescendants:true}],where:{compositeFilter:{op:'AND',filters:[{fieldFilter:{field:{fieldPath:'day'},op:'GREATER_THAN_OR_EQUAL',value:{stringValue:from}}},{fieldFilter:{field:{fieldPath:'day'},op:'LESS_THAN_OR_EQUAL',value:{stringValue:to}}}]}},limit:20001}})]);
      const activity=(cohortRows||[]).filter(row=>row.document).map(({document})=>JSON.parse(document.fields.dataJson.stringValue));
      const members=await store.list('memberships',[],20001);
      const byUser=new Map();for(const row of activity.slice(0,20000)){const set=byUser.get(row.uid)||new Set();set.add(row.day);byUser.set(row.uid,set);}
      return respond({total:total.data||{},daily:days.filter(day=>day.day>=from&&day.day<=to).sort((a,b)=>a.day.localeCompare(b.day)),
        periodUsers:byUser.size,returningUsers:[...byUser.values()].filter(days=>days.size>1).length,
        retention:activity.length>20000||members.length>20000?null:retention(members,activity,{from,to}),
        activityCapped:activity.length>20000||members.length>20000,activityLimit:20000,definition:'returningUsers = accounts active on at least two UTC dates; retention = exact UTC day after new admission, excluding today, admin and migrated accounts'});
    }
    if(user.firebase?.sign_in_provider!=='google.com'||user.email_verified!==true||!await accountAllowed(env,user))return respond({error:'سجّل الدخول بحساب مقبول عشان تكمل.'},403);
    if(!(await env.CHAT_RATE_LIMITER.limit({key:'member:'+user.sub})).success)return respond({error:'Too many requests'},429);
    const path='users/'+user.sub+'/preferences/avatar';
    if(request.method==='GET'&&url.pathname==='/profile/avatar'){const doc=await store.get(path);return respond({avatarId:doc.data?.avatarId||AVATAR_IDS[0]});}
    if(request.method!=='POST')return respond({error:'Not found'},404);
    const body=await readBody(request,2048);
    if(!body||typeof body!=='object'||Array.isArray(body))throw new AccessError('invalid_request',400);
    if(url.pathname==='/metrics/usage')return respond(await new UsageService(store).record(user.sub,body));
    if(url.pathname==='/profile/avatar'){
      if(Object.keys(body).length===1&&CHARACTERS.some(c=>c.id===body.avatarId))return respond(await selectRewardAvatar(env,user.sub,body.avatarId));
      if(Object.keys(body).length!==1||!AVATAR_IDS.includes(body.avatarId))return respond({error:'اختار شخصية من القائمة.'},400);
      const guard=await new AccessService(store).guard(user.sub),doc=await store.get(path),config=await store.get('admissionConfig/current'),member=await store.get('memberships/'+user.sub);
      if(config.data?.enforce&&member.data?.active!==true)return respond({error:'Admission required'},403);
      await store.commit([guard,{path:'admissionConfig/current',version:config.version},{path:'memberships/'+user.sub,version:member.version},{path,version:doc.version,data:{avatarId:body.avatarId,updatedAt:Date.now()}}]);return respond({ok:true});
    }
    return respond({error:'Not found'},404);
  }catch(error){return respond({error:'تعذّر تنفيذ الطلب.',code:error instanceof AccessError?error.code:'unavailable'},error instanceof AccessError?error.status:503);}
}
