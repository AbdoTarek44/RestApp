import {verifyFirebaseToken} from './auth.js';
import {requireAdmin,googleRequest} from './operations.js';
import {AccessStore} from './access-store.js';
import {AccessService,AccessError,validateAccessConfig} from './access-service.js';
const response=(value,status=200)=>Response.json(value,{status,headers:{'cache-control':'no-store','x-content-type-options':'nosniff'}});
const errors={invitation_required:'التسجيل دلوقتي بالدعوات. اكتب كود الدعوة أو اطلب دعوة.',invalid_invitation:'كود الدعوة غير متاح. راجعه أو اطلب دعوة جديدة.',closed:'التسجيل الجديد مقفول مؤقتًا. تقدر تبعت طلب دعوة.',no_allowance:'رصيد الدعوات المتاح عندك خلص.',account_disabled:'الحساب غير متاح دلوقتي.',google_required:'سجّل بحساب Google عشان تكمل.',invalid_config:'إعدادات التسجيل غير صالحة.'};
async function identity(request,env){
  let user;try{user=await verifyFirebaseToken(request.headers.get('authorization')?.match(/^Bearer (\S+)$/i)?.[1],env.FIREBASE_PROJECT_ID);}catch{throw new AccessError('authentication_required',401);}
  if(user.firebase?.sign_in_provider!=='google.com'||user.email_verified!==true||!user.email)throw new AccessError('google_required');
  return user;
}
export async function readBody(request,limit=4096){
  if(Number(request.headers.get('content-length'))>limit)throw new AccessError('request_too_large',413);
  const reader=request.body?.getReader();if(!reader)throw new AccessError('invalid_request',400);
  const chunks=[];let size=0;while(true){const {done,value}=await reader.read();if(done)break;size+=value.length;if(size>limit){await reader.cancel();throw new AccessError('request_too_large',413);}chunks.push(value);}
  const bytes=new Uint8Array(size);let offset=0;for(const chunk of chunks){bytes.set(chunk,offset);offset+=chunk.length;}
  try{return JSON.parse(new TextDecoder().decode(bytes));}catch{throw new AccessError('invalid_request',400);}
}
function only(body,keys){if(!body||typeof body!=='object'||Array.isArray(body)||Object.keys(body).some(key=>!keys.includes(key)))throw new AccessError('invalid_request',400);}
export async function handleAccess(request,env){
  const url=new URL(request.url),store=new AccessStore(env),service=new AccessService(store),adminRoute=url.pathname.startsWith('/api/admin/access');
  try{
    if(url.pathname==='/access/config'&&request.method==='GET')return response(await service.publicConfig());
    let actor;
    if(adminRoute){try{actor=await requireAdmin(request,env);}catch{return response({error:'وصول إداري مطلوب.'},403);}}
    else actor=await identity(request,env);
    if(request.method==='POST'&&adminRoute&&request.headers.get('origin')!==url.origin)return response({error:'Origin rejected'},403);
    const limited=await env.CHAT_RATE_LIMITER.limit({key:(adminRoute?'access-admin:':'access:')+actor.sub});
    if(!limited.success)return response({error:'محاولات كتير. استنى دقيقة وجرّب تاني.'},429);
    const uid=actor.sub;
    if(request.method==='GET'){
      if(url.pathname==='/access/status')return response(await service.status(uid));
      if(url.pathname==='/access/invitations'){const status=await service.status(uid);if(!status.allowed)throw new AccessError('invitation_required');return response({remaining:status.remaining,codes:await store.list('invitations',[['ownerId',uid]],100)});}
      if(url.pathname==='/api/admin/access'){
        const [config,stats,codes,requests,members]=await Promise.all([service.config(),store.get('admissionStats/current'),store.page('invitations',url.searchParams.get('codesCursor')||''),store.page('invitationRequests',url.searchParams.get('requestsCursor')||''),store.page('memberships',url.searchParams.get('membersCursor')||'')]);
        return response({config:config.data,effectiveMode:(await service.publicConfig()).mode,membersTotal:stats.data?.members||0,codes:codes.items,requests:requests.items,members:members.items,
          codesNextCursor:codes.nextCursor,requestsNextCursor:requests.nextCursor,membersNextCursor:members.nextCursor,listLimit:100});
      }
      return response({error:'Not found'},404);
    }
    if(request.method!=='POST')return response({error:'Not found'},404);
    const body=await readBody(request);let result,action;
    if(url.pathname==='/access/admit'){
      only(body,['code','termsVersion']);if(body.termsVersion!==14)throw new AccessError('terms_required',400);
      const lookup=await googleRequest(env,`https://identitytoolkit.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/accounts:lookup`,'POST',{localId:[uid]});
      const live=lookup?.users?.[0];if(!live||live.disabled||Number(live.validSince||0)>actor.auth_time)throw new AccessError('account_disabled');
      const admin=String(env.ADMIN_EMAILS||'').toLowerCase().split(',').map(value=>value.trim()).includes(actor.email.toLowerCase());
      return response(await service.admit({uid,email:actor.email,createdAt:Number(live.createdAt||0),admin},body.code||''));
    }
    if(url.pathname==='/access/request'){only(body,['message']);return response(await service.request({uid,email:actor.email},body.message||''));}
    if(url.pathname==='/access/invitations'){only(body,['requestId']);return response(await service.issue(uid,body));}
    if(!adminRoute)return response({error:'Not found'},404);
    if(url.pathname==='/api/admin/access/config'){
      only(body,['mode','maxMembers','openUntil','defaultAllowance','existingBefore','enforce']);const config=validateAccessConfig(body),doc=await store.get('admissionConfig/current');
      // Cutover/authorization enforcement is deployment-managed, not editable by form input.
      const baseline=(await service.config()).data;
      if(config.existingBefore!==baseline.existingBefore||config.enforce!==baseline.enforce)throw new AccessError('invalid_config',400);
      await store.commit([{path:'admissionConfig/current',version:doc.version,data:config}]);result={ok:true};action='registration-config';
    }else if(url.pathname==='/api/admin/access/issue'){
      only(body,['requestId','maxUses','expiresAt','targetUid']);result=await service.issue(uid,body,true);action='invitation-issued';
    }else if(url.pathname==='/api/admin/access/revoke'){
      only(body,['id']);result=await service.revoke(body.id);action='invitation-revoked';
    }else if(url.pathname==='/api/admin/access/allowance'){
      only(body,['uid','remaining','revokeIssued']);result=await service.setAllowance(body.uid,body.remaining,body.revokeIssued===true);action='invitation-allowance';
    }else if(url.pathname==='/api/admin/access/decision'){
      only(body,['uid','decision']);result=await service.decideRequest(body.uid,body.decision,uid);action='invitation-request-'+body.decision;
    }else return response({error:'Not found'},404);
    const auditPath='operationsAudit/'+crypto.randomUUID(),audit=await store.get(auditPath);
    await store.commit([{path:auditPath,version:audit.version,data:{admin:actor.email,action,target:body.uid||body.id||'registration',at:new Date().toISOString()}}]);
    return response(result);
  }catch(error){
    if(error instanceof AccessError)return response({error:errors[error.code]||'الطلب غير متاح. راجع البيانات وجرّب تاني.',code:error.code},error.status);
    return response({error:'تعذّر تنفيذ الطلب دلوقتي. جرّب تاني.'},503);
  }
}

export async function deleteAccessData(env,uid){
  const store=new AccessStore(env),service=new AccessService(store);
  for(const collection of ['invitations','invitationIssues']){
    while(true){const rows=await store.list(collection,[['ownerId',uid]],100);if(!rows.length)break;
      const snapshots=await Promise.all(rows.map(row=>store.get(collection+'/'+row.id)));
      await store.commit(rows.map((row,index)=>({path:collection+'/'+row.id,version:snapshots[index].version,data:null})));}
  }
  while(true){const rows=await store.list('invitations',[['targetUid',uid]],100);if(!rows.length)break;
    const docs=await Promise.all(rows.map(row=>store.get('invitations/'+row.id)));await store.commit(rows.map((row,index)=>({path:'invitations/'+row.id,version:docs[index].version,data:null})));}
  await service.retry(async()=>{
    const path='memberships/'+uid,requestPath='invitationRequests/'+uid;
    const [member,request,stats]=await Promise.all([store.get(path),store.get(requestPath),store.get('admissionStats/current')]);
    const writes=[];if(member.data){writes.push({path,version:member.version,data:null});if(member.data.source!=='admin')writes.push({path:'admissionStats/current',version:stats.version,data:{members:Math.max(0,(stats.data?.members||0)-1),updatedAt:Date.now()}});}
    if(request.data)writes.push({path:requestPath,version:request.version,data:null});if(writes.length)await store.commit(writes);
  });
}
