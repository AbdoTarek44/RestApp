export class AccessError extends Error {
  constructor(code,status=403){super(code);this.code=code;this.status=status;}
}
export const defaultAccess={mode:'open',maxMembers:0,openUntil:0,defaultAllowance:3,existingBefore:0,enforce:false};
export function validateAccessConfig(value){
  if(!value||Object.keys(value).some(key=>!Object.hasOwn(defaultAccess,key))||
    !['open','invite','closed'].includes(value.mode)||typeof value.enforce!=='boolean'||
    !Number.isInteger(value.defaultAllowance)||value.defaultAllowance<0||value.defaultAllowance>100||
    !Number.isInteger(value.maxMembers)||value.maxMembers<0||value.maxMembers>10000000||
    !Number.isSafeInteger(value.openUntil)||value.openUntil<0||
    !Number.isSafeInteger(value.existingBefore)||value.existingBefore<0)throw new AccessError('invalid_config',400);
  return {...value};
}
const normalize=code=>String(code||'').trim().toUpperCase().replace(/[ -]/g,'');
const codeHash=async code=>Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(code)))).map(value=>value.toString(16).padStart(2,'0')).join('');
const check=(path,snapshot)=>({path,version:snapshot.version});
const update=(path,snapshot,data)=>({...check(path,snapshot),data});
const validUid=uid=>typeof uid==='string'&&/^[A-Za-z0-9_-]{1,128}$/.test(uid);
const validNonce=nonce=>typeof nonce==='string'&&/^[A-Za-z0-9_-]{16,80}$/.test(nonce);
function randomCode(){const chars='ABCDEFGHJKLMNPQRSTUVWXYZ23456789',bytes=crypto.getRandomValues(new Uint8Array(12));return Array.from(bytes,byte=>chars[byte%chars.length]).join('');}

export class AccessService {
  constructor(store,{now=Date.now}={}){this.store=store;this.now=now;}
  async retry(work){for(let i=0;i<5;i++){try{return await work();}catch(error){if(!error.conflict||i===4)throw error;}}}
  async guard(uid){
    if(!validUid(uid))throw new AccessError('invalid_account',400);
    const account=await this.store.get('operationsUsers/'+uid);
    if(account.data?.disabled||account.data?.deleting)throw new AccessError('account_disabled');
    return check('operationsUsers/'+uid,account);
  }
  mode(config,count){return config.mode==='open'&&((config.openUntil>0&&this.now()>=config.openUntil)||(config.maxMembers>0&&count>=config.maxMembers))?'invite':config.mode;}
  async config(){const doc=await this.store.get('admissionConfig/current');return {...doc,data:validateAccessConfig({...defaultAccess,...doc.data})};}
  async publicConfig(){const [config,stats]=await Promise.all([this.config(),this.store.get('admissionStats/current')]);return {mode:this.mode(config.data,stats.data?.members||0),googleRequired:true,requestsAvailable:true};}
  async status(uid){
    await this.guard(uid);
    const [member,request,config]=await Promise.all([this.store.get('memberships/'+uid),this.store.get('invitationRequests/'+uid),this.publicConfig()]);
    return {allowed:member.data?.active===true,remaining:member.data?.remaining||0,...config,
      request:request.data?{status:request.data.status,code:request.data.status==='approved'?request.data.code||'':'',updatedAt:request.data.updatedAt}:null};
  }
  async admit(user,providedCode=''){
    return this.retry(async()=>{
      const guard=await this.guard(user.uid),memberPath='memberships/'+user.uid;
      const [member,config,stats,request]=await Promise.all([this.store.get(memberPath),this.config(),this.store.get('admissionStats/current'),this.store.get('invitationRequests/'+user.uid)]);
      if(member.data){if(!member.data.active)throw new AccessError('account_disabled');return {allowed:true,remaining:member.data.remaining};}
      const mode=this.mode(config.data,stats.data?.members||0),legacy=config.data.existingBefore>0&&user.createdAt>0&&user.createdAt<config.data.existingBefore;
      const code=normalize(providedCode||(request.data?.status==='approved'?request.data.code:''));
      const writes=[guard,check('admissionConfig/current',config),check('invitationRequests/'+user.uid,request)];
      let source=user.admin?'admin':legacy?'existing':'open';
      if(!user.admin&&!legacy&&(mode!=='open'||code)){
        if(mode==='closed'&&!(request.data?.status==='approved'&&code===normalize(request.data.code)))throw new AccessError('closed');
        if(!/^[A-Z2-9]{12}$/.test(code))throw new AccessError('invitation_required');
        const id=await codeHash(code),path='invitations/'+id,invite=await this.store.get(path),data=invite.data;
        if(!data||data.status!=='active'||data.used>=data.maxUses||data.expiresAt<=this.now()||data.targetUid&&data.targetUid!==user.uid)throw new AccessError('invalid_invitation');
        writes.push(update(path,invite,{...data,used:data.used+1}));source='invitation';
      }
      const data={uid:user.uid,email:user.email,active:true,remaining:config.data.defaultAllowance,source,createdAt:this.now()};
      writes.push(update(memberPath,member,data));
      if(!user.admin)writes.push(update('admissionStats/current',stats,{members:(stats.data?.members||0)+1,updatedAt:this.now()}));
      await this.store.commit(writes);return {allowed:true,remaining:data.remaining};
    });
  }
  async issue(uid,options={},admin=false){
    if(!validNonce(options.requestId))throw new AccessError('invalid_request',400);
    const maxUses=admin?(options.maxUses??1):1,targetUid=admin?(options.targetUid||''):'';
    const expiresAt=admin?(options.expiresAt||this.now()+30*86400000):this.now()+30*86400000;
    if(!Number.isInteger(maxUses)||maxUses<1||maxUses>1000||!Number.isSafeInteger(expiresAt)||expiresAt<=this.now()||expiresAt>this.now()+366*86400000||targetUid&&!validUid(targetUid))throw new AccessError('invalid_invitation',400);
    const receiptPath='invitationIssues/'+await codeHash(uid+'|'+options.requestId);
    return this.retry(async()=>{
      const guard=await this.guard(uid),memberPath='memberships/'+uid;
      const [receipt,member]=await Promise.all([this.store.get(receiptPath),this.store.get(memberPath)]);
      const fingerprint=JSON.stringify({maxUses,targetUid,...(admin?{expiresAt:options.expiresAt||0}: {})});
      if(receipt.data){if(receipt.data.fingerprint!==fingerprint)throw new AccessError('request_conflict',409);return receipt.data.result;}
      if(!admin&&(!member.data?.active||member.data.remaining<1))throw new AccessError('no_allowance');
      const code=randomCode(),id=await codeHash(code),path='invitations/'+id,existing=await this.store.get(path);
      if(existing.data)throw Object.assign(Error('collision'),{conflict:true});
      const data={ownerId:uid,code,status:'active',maxUses,used:0,targetUid,expiresAt,createdAt:this.now(),adminIssued:admin};
      const result={id,...data};
      const writes=[guard,update(path,existing,data),update(receiptPath,receipt,{fingerprint,result,ownerId:uid})];
      if(!admin)writes.push(update(memberPath,member,{...member.data,remaining:member.data.remaining-1}));
      await this.store.commit(writes);return result;
    });
  }
  async revoke(id){
    if(!/^[a-f0-9]{64}$/.test(id||''))throw new AccessError('invalid_invitation',400);
    return this.retry(async()=>{const path='invitations/'+id,doc=await this.store.get(path);if(!doc.data)throw new AccessError('not_found',404);
      await this.store.commit([update(path,doc,{...doc.data,status:'revoked',updatedAt:this.now()})]);return {ok:true};});
  }
  async setAllowance(uid,remaining,revokeIssued=false){
    if(!validUid(uid)||!Number.isInteger(remaining)||remaining<0||remaining>100)throw new AccessError('invalid_allowance',400);
    await this.retry(async()=>{const path='memberships/'+uid,doc=await this.store.get(path);if(!doc.data)throw new AccessError('not_found',404);
      await this.store.commit([update(path,doc,{...doc.data,remaining})]);});
    if(revokeIssued){while(true){const codes=await this.store.list('invitations',[['ownerId',uid],['status','active']],100);if(!codes.length)break;for(const code of codes)await this.revoke(code.id);}}
    return {ok:true};
  }
  async request(user,message=''){
    if(typeof message!=='string'||message.length>500)throw new AccessError('invalid_request',400);
    return this.retry(async()=>{const guard=await this.guard(user.uid),path='invitationRequests/'+user.uid,doc=await this.store.get(path);
      if(doc.data)return {ok:true,status:doc.data.status};
      await this.store.commit([guard,update(path,doc,{uid:user.uid,email:user.email,message,status:'pending',createdAt:this.now(),updatedAt:this.now()})]);return {ok:true,status:'pending'};});
  }
  async decideRequest(uid,decision,adminUid){
    if(!validUid(uid)||!['approve','decline'].includes(decision))throw new AccessError('invalid_request',400);
    await this.guard(uid);
    const path='invitationRequests/'+uid,doc=await this.store.get(path);if(!doc.data)throw new AccessError('not_found',404);
    let code=doc.data.code||'';
    if(decision==='approve'&&!code){const issued=await this.issue(adminUid,{requestId:'approval-'+(await codeHash(uid+'|'+doc.version)).slice(0,24),targetUid:uid,maxUses:1},true);code=issued.code;}
    if(decision==='decline'&&code)await this.revoke(await codeHash(code));
    return this.retry(async()=>{const guard=await this.guard(uid),current=await this.store.get(path);
      if(!current.data)throw new AccessError('not_found',404);
      await this.store.commit([guard,update(path,current,{...current.data,status:decision==='approve'?'approved':'declined',code:decision==='approve'?code:'',reviewer:adminUid,updatedAt:this.now()})]);return {ok:true,code:decision==='approve'?code:''};});
  }
}
