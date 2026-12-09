let ctx,access,providers,issueNonce,issueBody;
const cursors={codesCursor:'',requestsCursor:'',membersCursor:''},candidates={reply:null,transcription:null},busy=new Set();
const modeLabels={open:'مفتوح بجوجل',invite:'بالدعوات',closed:'مغلق للطلبات الجديدة'};
export function initializeManagement(context){
  ctx=context;const {$,action,api}=ctx;
  $('accessConfigForm').onsubmit=event=>{event.preventDefault();action(async()=>{
    if(!access)throw Error('حدّث البيانات الأول.');
    await api('access/config',{...access.config,mode:$('registrationMode').value,maxMembers:Number($('registrationCap').value),
      openUntil:$('registrationUntil').value?new Date($('registrationUntil').value).getTime():0,defaultAllowance:Number($('defaultAllowance').value)});
    await refreshAccess();
  });};
  $('reloadAccess').onclick=()=>action(async()=>{for(const key of Object.keys(cursors))cursors[key]='';await refreshAccess();});
  for(const [button,key,response]of [['nextCodes','codesCursor','codesNextCursor'],['nextRequests','requestsCursor','requestsNextCursor'],['nextMembers','membersCursor','membersNextCursor']]){
    $(button).onclick=()=>action(async()=>{cursors[key]=access?.[response]||'';await refreshAccess();});
  }
  $('issueInviteForm').onsubmit=event=>{event.preventDefault();if(busy.has('issue'))return;action(async()=>{
    busy.add('issue');$('issueInviteForm').querySelector('button').disabled=true;
    try{
      issueNonce??=crypto.randomUUID();
      issueBody??={requestId:issueNonce,maxUses:Number($('inviteMaxUses').value),expiresAt:Date.now()+Number($('inviteDays').value)*86400000,targetUid:$('inviteTargetUid').value.trim()};
      const result=await api('access/issue',issueBody);
      issueNonce=null;issueBody=null;$('issuedInvite').hidden=false;$('issuedInvite').replaceChildren();
      const code=document.createElement('strong');code.textContent=result.code;code.dir='ltr';
      const copy=document.createElement('button');copy.className='secondary';copy.textContent='نسخ الدعوة';copy.onclick=()=>action(()=>navigator.clipboard.writeText(inviteText(result.code)));
      $('issuedInvite').append(code,document.createTextNode(' '),copy);await refreshAccess();
    }finally{busy.delete('issue');$('issueInviteForm').querySelector('button').disabled=false;}
  });};
  $('issueInviteForm').oninput=()=>{if(!busy.has('issue')){issueNonce=null;issueBody=null;}};
  $('allowanceForm').onsubmit=event=>{event.preventDefault();action(async()=>{
    const uid=$('allowanceUid').value.trim();if($('allowanceRevoke').checked&&!confirm('إلغاء الأكواد الصادرة من الحساب ده؟ الأشخاص المقبولون يفضلوا داخلين.'))return;
    await api('access/allowance',{uid,remaining:Number($('allowanceValue').value),revokeIssued:$('allowanceRevoke').checked});await refreshAccess();
  });};
  for(const purpose of ['reply','transcription']){
    const prefix=purpose==='reply'?'reply':'audio',form=$(prefix+'ProviderForm');
    form.oninput=()=>{candidates[purpose]=null;form.dataset.dirty='true';syncProviderButtons();};
    form.onsubmit=event=>{event.preventDefault();runProvider(purpose,async()=>{
      const result=await api('providers/test',{purpose,provider:purpose==='reply'?$('replyProvider').value:'openai',model:$(prefix+'Model').value.trim(),key:$(prefix+'Key').value.trim()});
      $(prefix+'Key').value='';candidates[purpose]=result;
      $(prefix+'ProviderStatus').textContent='الاختبار نجح. راجع الاختيار واضغط تفعيل خلال ١٥ دقيقة: '+result.provider+' · '+result.model;
    });};
    $('activate'+capitalize(prefix)+'Provider').onclick=()=>runProvider(purpose,async()=>{
      if(!candidates[purpose])throw Error('اختبر الإعدادات الأول.');
      await api('providers/activate',{id:candidates[purpose].id});candidates[purpose]=null;delete form.dataset.dirty;await refreshProviders();
    });
    $('rollback'+capitalize(prefix)+'Provider').onclick=()=>runProvider(purpose,async()=>{
      if(!confirm('اختبار الإعداد السابق والرجوع له لو الاتصال شغال؟'))return;
      await api('providers/rollback',{purpose,revision:providers[purpose].revision});candidates[purpose]=null;delete form.dataset.dirty;await refreshProviders();
    });
  }
}
const capitalize=value=>value[0].toUpperCase()+value.slice(1);
const inviteText=code=>'دعوة ليك لمعلش 🤍\nالكود: '+code+'\nhttps://maalish.pages.dev/?invite='+encodeURIComponent(code);
function button(parent,label,handler,kind='secondary'){
  const element=document.createElement('button');element.type='button';element.textContent=label;element.className=kind;element.onclick=()=>ctx.action(handler);parent.append(element);return element;
}
function tableRow(parent,values){
  const tr=document.createElement('tr');for(const value of values){const td=document.createElement('td');td.textContent=value;tr.append(td);}parent.append(tr);return tr;
}
function localDate(value){if(!value)return '';const date=new Date(value);return new Date(date.getTime()-date.getTimezoneOffset()*60000).toISOString().slice(0,16);}
async function refreshAccess(){
  const {$,api,cards,num,date}=ctx;access=await api('access?'+new URLSearchParams(cursors));
  cards($('accessCards'),[['المستخدمون المقبولون',num(access.membersTotal),'حساب الإدارة خارج الحد العددي'],['وضع التسجيل الفعّال',modeLabels[access.effectiveMode],'المستخدم الحالي يفضل داخل'],['رصيد الحساب الجديد',num(access.config.defaultAllowance),'دعوات جديدة للحساب الواحد']]);
  $('accessEffective').textContent=modeLabels[access.effectiveMode];
  $('registrationMode').value=access.config.mode;$('registrationCap').value=access.config.maxMembers;
  $('registrationUntil').value=localDate(access.config.openUntil);$('defaultAllowance').value=access.config.defaultAllowance;
  $('inviteRows').replaceChildren();for(const code of access.codes){
    const tr=tableRow($('inviteRows'),[code.code,code.ownerId,num(code.used)+' / '+num(code.maxUses),date(code.expiresAt),code.status==='revoked'?'متوقف':code.used>=code.maxUses?'مستخدم بالكامل':code.expiresAt<Date.now()?'منتهي':'متاح','']);
    button(tr.lastElementChild,'نسخ',()=>navigator.clipboard.writeText(inviteText(code.code)));
    if(code.status==='active')button(tr.lastElementChild,'إيقاف',async()=>{if(confirm('إيقاف كود الدعوة ده؟')){await api('access/revoke',{id:code.id});await refreshAccess();}},'danger');
  }
  $('inviteRequestRows').replaceChildren();for(const request of access.requests){
    const tr=tableRow($('inviteRequestRows'),[request.email,request.message||'—',{pending:'قيد المراجعة',approved:'مقبول',declined:'مرفوض'}[request.status]||request.status,date(request.createdAt),'']);
    if(request.status!=='approved')button(tr.lastElementChild,'قبول',async()=>{await api('access/decision',{uid:request.uid,decision:'approve'});await refreshAccess();},'accent');
    if(request.status==='pending')button(tr.lastElementChild,'رفض',async()=>{await api('access/decision',{uid:request.uid,decision:'decline'});await refreshAccess();},'danger');
    if(request.code)button(tr.lastElementChild,'نسخ الكود',()=>navigator.clipboard.writeText(inviteText(request.code)));
  }
  $('memberRows').replaceChildren();for(const member of access.members){
    const tr=tableRow($('memberRows'),[member.email,member.uid,{admin:'إدارة',existing:'حساب سابق',open:'تسجيل مفتوح',invitation:'دعوة'}[member.source]||member.source,num(member.remaining),'']);
    button(tr.lastElementChild,'تعديل الرصيد',async()=>{$('allowanceUid').value=member.uid;$('allowanceValue').value=member.remaining;$('allowanceUid').focus();$('allowanceForm').scrollIntoView({behavior:'smooth',block:'center'});});
  }
  $('nextCodes').hidden=!access.codesNextCursor;$('nextRequests').hidden=!access.requestsNextCursor;$('nextMembers').hidden=!access.membersNextCursor;
}
function duration(seconds){const value=Number(seconds||0),minutes=Math.floor(value/60);return minutes>=60?ctx.num(Math.floor(minutes/60))+' س '+ctx.num(minutes%60)+' د':ctx.num(minutes)+' د '+ctx.num(Math.floor(value%60))+' ث';}
async function refreshUsage(){
  const {$,api,cards,num}=ctx,data=await api('usage?'+ctx.rangeParams()),period=data.daily.reduce((total,day)=>{for(const key of ['seconds','sessions','firstLaunches','downloadRequests'])total[key]=(total[key]||0)+(day[key]||0);return total;},{});
  cards($('usageCards'),[['طلبات التحميل المسجّلة',num(period.downloadRequests),'قد تتكرر لنفس الشخص'],['أول تشغيل أبلغ عنه التطبيق',num(period.firstLaunches),'في الفترة، بعد الدخول'],['حسابات استخدمت الواجهة',num(data.periodUsers),'حسابات فريدة خلال الفترة'],['الوقت المسجّل',duration(period.seconds),'في الواجهة فقط'],['متوسط وقت جلسة الواجهة',period.sessions?duration(period.seconds/period.sessions):'—','مش مدة جلسة الفضفضة بالضرورة'],['رجعوا في يوم تاني',num(data.returningUsers),'نشاط في تاريخين UTC أو أكتر']]);
  $('retentionSummary').textContent=(data.retention?Object.entries(data.retention).map(([day,row])=>'رجوع بعد '+day+' يوم: '+(row.eligible?num(row.returned)+' من '+num(row.eligible):'لسه مفيش حسابات اكتملت لها المدة')).join(' · '):'')+(data.activityCapped?' · بيانات النشاط محدودة؛ قلّل الفترة لتحليل أدق.':'');
  $('usageRows').replaceChildren();for(const day of [...data.daily].reverse())tableRow($('usageRows'),[day.day,num(day.downloadRequests),num(day.firstLaunches),num(day.activeUsers),num(day.sessions),duration(day.seconds)]);
}
function syncProviderButtons(){
  if(!ctx)return;for(const purpose of ['reply','transcription']){const prefix=purpose==='reply'?'Reply':'Audio';ctx.$('activate'+prefix+'Provider').disabled=busy.has(purpose)||!candidates[purpose];ctx.$('rollback'+prefix+'Provider').disabled=busy.has(purpose)||!providers?.[purpose]?.canRollback;}
}
async function runProvider(purpose,callback){
  if(busy.has(purpose))return;busy.add(purpose);const prefix=purpose==='reply'?'reply':'audio',form=ctx.$(prefix+'ProviderForm');
  for(const element of form.elements)element.disabled=true;
  try{await ctx.action(callback);}finally{busy.delete(purpose);for(const element of form.elements)element.disabled=false;syncProviderButtons();}
}
async function refreshProviders(){
  const {$,api}=ctx;providers=await api('providers');for(const purpose of ['reply','transcription']){
    const value=providers[purpose],prefix=purpose==='reply'?'reply':'audio',form=$(prefix+'ProviderForm');
    if(!candidates[purpose])$(prefix+'ProviderStatus').textContent='الفعّال: '+value.provider+' · '+value.model+' · '+(value.keyConfigured?'مفتاح محفوظ':'مفيش مفتاح')+(value.updatedAt?' · '+ctx.date(value.updatedAt):'');
    if(!form.dataset.dirty){$(prefix+'Model').value=value.model;if(purpose==='reply')$('replyProvider').value=value.provider;}
  }syncProviderButtons();
}
export async function refreshManagement(){if(!ctx)return;await Promise.all([refreshAccess(),refreshUsage(),refreshProviders()]);}
