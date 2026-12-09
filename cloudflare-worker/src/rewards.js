import {CHARACTERS} from './character-catalog.js';
import {AccessError,AccessService} from './access-service.js';
export const STARTERS=CHARACTERS.filter(c=>c.tier==='starter').map(c=>c.id);
const rewards=CHARACTERS.filter(c=>c.tier==='reward');
const defaults=()=>rewards.map(c=>({id:c.id,metric:c.metric,threshold:c.threshold,enabled:true}));
const change=(path,doc,data)=>({path,version:doc.version,...(data===undefined?{}:{data})});
const initial=()=>({completed:0,activeDays:0,resumedDays:0,grants:{}});
export function validateRules(rules){
 if(!Array.isArray(rules)||rules.length!==12||new Set(rules.map(r=>r?.id)).size!==12||rules.some(r=>!r||Object.keys(r).some(k=>!['id','metric','threshold','enabled'].includes(k))||!rewards.some(c=>c.id===r.id)||!['completed','activeDays','resumedDays'].includes(r.metric)||!Number.isInteger(r.threshold)||r.threshold<1||r.threshold>1000||typeof r.enabled!=='boolean'))throw new AccessError('invalid_rules',400);
 return rules.map(r=>({...r}));
}
export class RewardService {
 constructor(store,{now=Date.now,source=async()=>{throw new AccessError('conversation_unavailable',409);}}={}){this.store=store;this.now=now;this.source=source;this.access=new AccessService(store);}
 async guards(uid){const account=await this.access.guard(uid),config=await this.store.get('admissionConfig/current'),member=await this.store.get('memberships/'+uid);
  if(config.data?.enforce&&member.data?.active!==true)throw new AccessError('account_disabled');
  return [account,change('admissionConfig/current',config),change('memberships/'+uid,member)];}
 async rules(){const doc=await this.store.get('rewardConfig/current');return {...doc,rules:doc.data?validateRules(doc.data.rules):defaults()};}
 view(state,config,avatar){const progress=state||initial();return {catalog:CHARACTERS,rules:config.rules,revision:config.version,progress:{completed:progress.completed,activeDays:progress.activeDays,resumedDays:progress.resumedDays},earned:Object.keys(progress.grants||{}),avatarId:STARTERS.includes(avatar)||progress.grants?.[avatar]?avatar:STARTERS[0],selectedOnce:progress.selectedOnce===true};}
 async snapshot(uid){await this.guards(uid);const [state,config,avatar]=await Promise.all([this.store.get('rewardMembers/'+uid),this.rules(),this.store.get('users/'+uid+'/preferences/avatar')]);return this.view(state.data,config,avatar.data?.avatarId);}
 earn(state,rules){const newly=[];state.grants={...state.grants};for(const rule of rules)if(rule.enabled&&!state.grants[rule.id]&&state[rule.metric]>=rule.threshold){state.grants[rule.id]={at:this.now(),source:'earned'};newly.push(rule.id);}return newly;}
 async save(uid,doc,state,config,guards,extra=[],newly=[]){
  const writes=[...guards,change('rewardConfig/current',config),change('rewardMembers/'+uid,doc,{...state,uid,updatedAt:this.now()}),...extra];
  if(newly.length){const metrics=await this.store.get('rewardMetrics/current'),data=structuredClone(metrics.data||{earned:{},selections:{}});data.earned??={};for(const id of newly)data.earned[id]=(data.earned[id]||0)+1;writes.push(change('rewardMetrics/current',metrics,data));}
  await this.store.commit(writes);
 }
 async refresh(uid){return this.access.retry(async()=>{const guards=await this.guards(uid),doc=await this.store.get('rewardMembers/'+uid),config=await this.rules(),state={...(doc.data||initial())};const newly=this.earn(state,config.rules);
  if(newly.length)await this.save(uid,doc,state,config,guards,[],newly);
  return {...await this.snapshot(uid),newlyUnlocked:newly};});}
 async select(uid,id){if(!CHARACTERS.some(c=>c.id===id))throw new AccessError('invalid_avatar',400);
  return this.access.retry(async()=>{const guards=await this.guards(uid),doc=await this.store.get('rewardMembers/'+uid),config=await this.rules(),state={...(doc.data||initial())};
   if(!STARTERS.includes(id)&&!state.grants?.[id])throw new AccessError('avatar_locked');
   const path='users/'+uid+'/preferences/avatar',avatar=await this.store.get(path),stats=await this.store.get('rewardMetrics/current'),metrics=structuredClone(stats.data||{earned:{},selections:{}});metrics.selections??={};
   if(avatar.data?.avatarId!==id||!state.selectedOnce){if(state.selectedOnce&&avatar.data?.avatarId)metrics.selections[avatar.data.avatarId]=Math.max(0,(metrics.selections[avatar.data.avatarId]||0)-1);metrics.selections[id]=(metrics.selections[id]||0)+1;}
   await this.save(uid,doc,{...state,selectedOnce:true},config,guards,[change(path,avatar,{avatarId:id,updatedAt:this.now()}),change('rewardMetrics/current',stats,metrics)]);return {ok:true,avatarId:id};
  });
 }
 async event(uid,cid,phase){
  if(!/^[A-Za-z0-9_-]{1,80}$/.test(cid||'')||!['open','activity','finish'].includes(phase))throw new AccessError('invalid_event',400);
  return this.access.retry(async()=>{
   const guards=await this.guards(uid),source=await this.source(uid,cid);
   if(!source||source.ownerId!==uid||source.deleted)throw new AccessError('conversation_unavailable',409);
   const day=new Date(this.now()).toISOString().slice(0,10),path='rewardMembers/'+uid,dayPath='users/'+uid+'/rewardDays/'+day,receiptPath='users/'+uid+'/rewardConversations/'+cid;
   const [doc,daily,receipt,config]=await Promise.all([this.store.get(path),this.store.get(dayPath),this.store.get(receiptPath),this.rules()]);
   const state={...(doc.data||initial())},counts={...(daily.data||{completed:0})},r={...(receipt.data||{})};
   const user=source.userCount||0,assistant=source.assistantCount||0;
   if(phase==='open'){r.opened=true;r.userBaseline=user;r.assistantBaseline=assistant;}
   else {
    if(user>=1&&assistant>=1&&!counts.active){counts.active=true;state.activeDays++;}
    if(r.opened&&user>r.userBaseline&&assistant>r.assistantBaseline){if(!counts.resumed){counts.resumed=true;state.resumedDays++;}r.opened=false;}
    if(phase==='finish'&&source.closed&&user>=2&&assistant>=2&&!r.finished){r.finished=true;if(counts.completed<2){counts.completed++;state.completed++;}}
   }
   const newly=this.earn(state,config.rules),extra=[change(dayPath,daily,{...counts,day}),change(receiptPath,receipt,r),change('users/'+uid+'/conversations/'+cid,{version:source.version})];
   await this.save(uid,doc,state,config,guards,extra,newly);return {ok:true,newlyUnlocked:newly,progress:{completed:state.completed,activeDays:state.activeDays,resumedDays:state.resumedDays}};
  });
 }
 async grant(uid,id){if(!rewards.some(c=>c.id===id))throw new AccessError('invalid_avatar',400);return this.access.retry(async()=>{
  const guards=await this.guards(uid),doc=await this.store.get('rewardMembers/'+uid),config=await this.rules(),state={...(doc.data||initial()),grants:{...(doc.data?.grants||{})}};
  const newly=state.grants[id]?[]:[id];if(newly.length){state.grants[id]={at:this.now(),source:'admin'};await this.save(uid,doc,state,config,guards,[],newly);}return {ok:true,newlyUnlocked:newly};
 });}
 async updateRules(revision,rules){const validated=validateRules(rules),doc=await this.rules();if(doc.version!==revision)throw new AccessError('configuration_changed',409);await this.store.commit([change('rewardConfig/current',doc,{rules:validated,updatedAt:this.now()})]);return {ok:true};}
}
