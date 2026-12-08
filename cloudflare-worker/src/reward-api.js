import {verifyFirebaseToken} from './auth.js';
import {accountAllowed,requireAdmin,googleRequest} from './operations.js';
import {AccessStore} from './access-store.js';
import {AccessError} from './access-service.js';
import {RewardService,STARTERS} from './rewards.js';
import {readBody} from './access-api.js';
const response=(data,status=200)=>Response.json(data,{status,headers:{'cache-control':'no-store','x-content-type-options':'nosniff'}});
export function rewardService(env){const store=new AccessStore(env);return new RewardService(store,{source:async(uid,cid)=>{
 const path='users/'+uid+'/conversations/'+cid,doc=await store.get(path);if(!doc.data||doc.data.ownerId!==uid||doc.data.deleted)throw new AccessError('conversation_unavailable',409);
 // Aggregations read only role counts, never conversation text/transcript/title.
 const counts=await Promise.all([true,false].map(async fromUser=>{
  const rows=await googleRequest(env,store.url+'/'+path+':runAggregationQuery','POST',{structuredAggregationQuery:{structuredQuery:{from:[{collectionId:'messages'}],where:{fieldFilter:{field:{fieldPath:'fromUser'},op:'EQUAL',value:{booleanValue:fromUser}}}},aggregations:[{alias:'total',count:{}}]}});
  return Number(rows?.[0]?.result?.aggregateFields?.total?.integerValue||0);
 }));return {...doc.data,version:doc.version,userCount:counts[0],assistantCount:counts[1]};
 }});}
const only=(value,keys)=>{if(!value||Array.isArray(value)||typeof value!=='object'||Object.keys(value).some(k=>!keys.includes(k)))throw new AccessError('invalid_request',400);};
export async function handleRewards(request,env){
 const url=new URL(request.url),admin=url.pathname.startsWith('/api/admin/rewards');let user;
 try{user=admin?await requireAdmin(request,env):await verifyFirebaseToken(request.headers.get('authorization')?.match(/^Bearer (\S+)$/i)?.[1],env.FIREBASE_PROJECT_ID);}catch{return response({error:'سجّل الدخول بحساب مسموح.',code:'authentication_required'},admin?403:401);}
 try{
  if(!admin&&(user.firebase?.sign_in_provider!=='google.com'||user.email_verified!==true||!await accountAllowed(env,user)))throw new AccessError('account_disabled');
  if(request.method==='POST'&&admin&&request.headers.get('origin')!==url.origin)throw new AccessError('origin_rejected');
  if(!(await env.CHAT_RATE_LIMITER.limit({key:(admin?'rewards-admin:':'rewards:')+user.sub})).success)return response({error:'استنى شوية وجرّب تاني.'},429);
  const service=rewardService(env),store=service.store;
  if(request.method==='GET'){
   if(url.pathname==='/rewards')return response(await service.snapshot(user.sub));
   if(url.pathname==='/api/admin/rewards'){
    const [config,stats,members]=await Promise.all([service.rules(),store.get('rewardMetrics/current'),store.page('rewardMembers',url.searchParams.get('cursor')||'',100)]);
    return response({catalog:(await import('./character-catalog.js')).CHARACTERS,rules:config.rules,revision:config.version,stats:stats.data||{earned:{},selections:{}},members:members.items.map(m=>({uid:m.uid,completed:m.completed,activeDays:m.activeDays,resumedDays:m.resumedDays,earned:Object.keys(m.grants||{})})),nextCursor:members.nextCursor});
   }return response({error:'Not found'},404);
  }
  if(request.method!=='POST')return response({error:'Not found'},404);
  const body=await readBody(request,8192);let result,action;
  if(url.pathname==='/rewards/refresh'){only(body,[]);return response(await service.refresh(user.sub));}
  if(url.pathname==='/rewards/event'){only(body,['conversationId','phase']);return response(await service.event(user.sub,body.conversationId,body.phase));}
  if(url.pathname==='/api/admin/rewards/rules'){only(body,['revision','rules']);result=await service.updateRules(body.revision,body.rules);action='reward-rules';}
  else if(url.pathname==='/api/admin/rewards/grant'){
   only(body,['uid','avatarId']);if(typeof body.uid!=='string'||!/^[A-Za-z0-9_-]{1,128}$/.test(body.uid))throw new AccessError('invalid_account',400);
   const member=await store.get('memberships/'+body.uid);if(!member.data?.active)throw new AccessError('not_found',404);
   result=await service.grant(body.uid,body.avatarId);action='reward-grant';
  }else return response({error:'Not found'},404);
  const audit='operationsAudit/'+crypto.randomUUID();await store.commit([{path:audit,version:null,data:{admin:user.email,action,target:body.uid||'reward-rules',at:new Date().toISOString()}}]);return response(result);
 }catch(error){const code=error instanceof AccessError?error.code:'unavailable';return response({error:({avatar_locked:'الشخصية لسه مقفولة؛ شوف شرط فتحها.',conversation_unavailable:'الفضفضة لسه بتتزامن. التقدم هيتحدّث لما الحفظ يكتمل.',configuration_changed:'الإعدادات اتغيّرت. حدّث الصفحة قبل الحفظ.',invalid_rules:'راجع شروط الشخصيات.',account_disabled:'الحساب غير متاح.'})[code]||'تعذّر تنفيذ الطلب. جرّب تاني.',code},error instanceof AccessError?error.status:503);}
}
export async function selectRewardAvatar(env,uid,id){return rewardService(env).select(uid,id);}
export async function deleteRewardData(env,uid){const store=new AccessStore(env),service=new RewardService(store);await service.access.retry(async()=>{
 const doc=await store.get('rewardMembers/'+uid);if(!doc.data)return;
 const avatar=await store.get('users/'+uid+'/preferences/avatar'),stats=await store.get('rewardMetrics/current');
 const writes=[{path:'rewardMembers/'+uid,version:doc.version,data:null}];
 if(doc.data.selectedOnce&&avatar.data?.avatarId&&stats.data){const data=structuredClone(stats.data);data.selections??={};data.selections[avatar.data.avatarId]=Math.max(0,(data.selections[avatar.data.avatarId]||0)-1);writes.push({path:'rewardMetrics/current',version:stats.version,data});}
 await store.commit(writes);
});}
