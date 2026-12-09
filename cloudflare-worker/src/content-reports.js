import {AccessError,AccessService} from './access-service.js';
export const REPORT_REASONS=['unsafe','abuse','sexual','privacy','incorrect','other'];
const validId=v=>typeof v==='string'&&/^[A-Za-z0-9_-]{1,128}$/.test(v);
const change=(path,doc,data)=>({path,version:doc.version,...(data===undefined?{}:{data})});
export class ContentReports {
 constructor(store,{now=Date.now}={}){this.store=store;this.now=now;this.access=new AccessService(store);}
 async submit(uid,body){
  if(!body||typeof body!=='object'||Array.isArray(body)||Object.keys(body).some(k=>!['conversationId','messageId','reason','note','consent'].includes(k))||!validId(body.conversationId)||!validId(body.messageId)||!REPORT_REASONS.includes(body.reason)||typeof body.note!=='string'||body.note.length>500||body.consent!==true)throw new AccessError('invalid_report',400);
  const digest=await crypto.subtle.digest('SHA-256',new TextEncoder().encode(uid+'\0'+body.conversationId+'\0'+body.messageId));
  const id=Array.from(new Uint8Array(digest),b=>b.toString(16).padStart(2,'0')).join('');
  return this.access.retry(async()=>{
   const guard=await this.access.guard(uid),path='contentReportQueue/'+id,existing=await this.store.get(path);
   if(existing.data)return {ok:true,id,duplicate:true};
   const conversationPath='users/'+uid+'/conversations/'+body.conversationId,messagePath=conversationPath+'/messages/'+body.messageId;
   const [conversation,message,quota]=await Promise.all([this.store.get(conversationPath),this.store.get(messagePath),this.store.get('contentReportQuota/'+uid)]);
   if(conversation.data?.ownerId!==uid||conversation.data.deleted||message.data?.ownerId!==uid||message.data.fromUser!==false||typeof message.data.text!=='string'||!message.data.text||message.data.text.length>8000)throw new AccessError('reply_unavailable',409);
   const day=new Date(this.now()).toISOString().slice(0,10),count=quota.data?.day===day?quota.data.count:0;
   if(count>=5)throw new AccessError('report_limit',429);
   const record={uid,reason:body.reason,status:'open',createdAt:this.now(),updatedAt:this.now()};
   await this.store.commit([guard,change(conversationPath,conversation),change(messagePath,message),
    change(path,existing,record),change('contentReportQuota/'+uid,quota,{uid,day,count:count+1}),
    {path:'users/'+uid+'/contentReports/'+id,version:null,data:{...record,reply:message.data.text,note:body.note.trim()}}]);
   return {ok:true,id,duplicate:false};
  });
 }
 async detail(id){
  if(!/^[a-f0-9]{64}$/.test(id||''))throw new AccessError('invalid_report',400);
  const index=await this.store.get('contentReportQueue/'+id);if(!index.data)throw new AccessError('not_found',404);
  const account=await this.store.get('operationsUsers/'+index.data.uid);
  if(account.data?.deleting)throw new AccessError('not_found',404);
  const content=await this.store.get('users/'+index.data.uid+'/contentReports/'+id);
  return {id,...index.data,reply:content.data?.reply||'',note:content.data?.note||''};
 }
 async close(id,status,admin){
  if(!/^[a-f0-9]{64}$/.test(id||'')||!['reviewed','dismissed'].includes(status))throw new AccessError('invalid_report',400);
  return this.access.retry(async()=>{
   const path='contentReportQueue/'+id,doc=await this.store.get(path);if(!doc.data)throw new AccessError('not_found',404);
   const contentPath='users/'+doc.data.uid+'/contentReports/'+id,content=await this.store.get(contentPath);
   await this.store.commit([change(path,doc,{...doc.data,status,updatedAt:this.now()}),...(content.data?[change(contentPath,content,null)]:[]),
    {path:'operationsAudit/'+crypto.randomUUID(),version:null,data:{admin,action:'content-report-'+status,target:id,at:new Date(this.now()).toISOString()}}]);
   return {ok:true};
  });
 }
 async deleteUser(uid){
  // Account is fenced as deleting before this cleanup; no new reports can commit.
  while(true){const rows=await this.store.list('contentReportQueue',[['uid',uid]],100);if(!rows.length)break;
   const writes=[];for(const row of rows){const path='contentReportQueue/'+row.id,doc=await this.store.get(path);if(doc.data)writes.push(change(path,doc,null));}
   if(writes.length)await this.store.commit(writes);
  }
  const q=await this.store.get('contentReportQuota/'+uid);if(q.data)await this.store.commit([change('contentReportQuota/'+uid,q,null)]);
  // Private report bodies live under users/{uid}, included by recursive account purge.
 }
}
