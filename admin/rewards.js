let ctx,state,cursor='';
const metrics={completed:'فضفضات مكتملة',activeDays:'أيام استخدام مختلفة',resumedDays:'أيام تكملة فضفضات قديمة'};
export function initializeRewards(context){ctx=context;
 ctx.$('reloadRewards').onclick=()=>ctx.action(()=>refreshRewards());
 ctx.$('nextRewardMembers').onclick=()=>ctx.action(async()=>{cursor=state.nextCursor||'';await refreshRewards();});
 ctx.$('rewardRulesForm').onsubmit=e=>{e.preventDefault();ctx.action(async()=>{
  if(!state)throw Error('حدّث البيانات الأول.');
  const rules=state.rules.map(rule=>({id:rule.id,metric:ctx.$('rewardMetric-'+rule.id).value,threshold:Number(ctx.$('rewardThreshold-'+rule.id).value),enabled:ctx.$('rewardEnabled-'+rule.id).checked}));
  await ctx.api('rewards/rules',{revision:state.revision,rules});await refreshRewards();
 });};
 ctx.$('rewardGrantForm').onsubmit=e=>{e.preventDefault();ctx.action(async()=>{
  const uid=ctx.$('rewardGrantUid').value.trim(),avatarId=ctx.$('rewardGrantId').value;
  if(!confirm('فتح الشخصية للحساب ده؟ هتفضل عنده حتى لو شروطها اتغيرت.'))return;
  await ctx.api('rewards/grant',{uid,avatarId});ctx.$('rewardGrantStatus').textContent='الشخصية اتفتحت للحساب. هتظهر عند تحديث مجموعته؛ مفيش إشعار اتبعت.';await refreshRewards();
 });};
}
function cell(tr,text){const td=document.createElement('td');td.textContent=text;tr.append(td);return td;}
export async function refreshRewards(){if(!ctx)return;const {$,api,num,cards}=ctx;state=await api('rewards?'+new URLSearchParams({cursor}));
 const earned=Object.values(state.stats.earned||{}).reduce((a,b)=>a+b,0);
 cards($('rewardCards'),[['كائنات البداية','١٢','متاحة من أول اختيار'],['شخصيات المكافآت','١٢','بتتفتح حسب الشروط'],['عمليات فتح الشخصيات',num(earned),'تراكمية، تشمل الفتح اليدوي']]);
 $('rewardCatalogRows').replaceChildren();$('rewardGrantId').replaceChildren();
 for(const avatar of state.catalog){const tr=document.createElement('tr'),art=document.createElement('td'),img=document.createElement('img');img.src='/assets/characters/'+avatar.id+'.png';img.alt=avatar.name;img.width=64;img.height=64;img.loading='lazy';img.style.objectFit='contain';art.append(img);tr.append(art);cell(tr,avatar.name);cell(tr,avatar.tier==='starter'?'من البداية':'مكافأة');
  cell(tr,num(state.stats.earned?.[avatar.id]||0));cell(tr,num(state.stats.selections?.[avatar.id]||0));
  const rule=state.rules.find(r=>r.id===avatar.id),controls=document.createElement('td');
  if(rule){const select=document.createElement('select');select.id='rewardMetric-'+avatar.id;select.setAttribute('aria-label','أساس فتح '+avatar.name);for(const [value,label]of Object.entries(metrics)){const o=document.createElement('option');o.value=value;o.textContent=label;select.append(o);}select.value=rule.metric;
   const threshold=document.createElement('input');threshold.type='number';threshold.id='rewardThreshold-'+avatar.id;threshold.min='1';threshold.max='1000';threshold.required=true;threshold.value=rule.threshold;threshold.setAttribute('aria-label','العدد المطلوب لفتح '+avatar.name);
   const label=document.createElement('label'),enabled=document.createElement('input');enabled.type='checkbox';enabled.id='rewardEnabled-'+avatar.id;enabled.checked=rule.enabled;label.append(enabled,document.createTextNode('تفعيل الفتح الجديد'));controls.append(select,threshold,label);
   const option=document.createElement('option');option.value=avatar.id;option.textContent=avatar.name;$('rewardGrantId').append(option);
  }else controls.textContent='متاحة دائمًا';tr.append(controls);$('rewardCatalogRows').append(tr);
 }
 $('rewardMemberRows').replaceChildren();for(const member of state.members){const tr=document.createElement('tr');for(const value of [member.uid,num(member.completed),num(member.activeDays),num(member.resumedDays),num(member.earned.length)])cell(tr,value);
  const td=document.createElement('td'),button=document.createElement('button');button.type='button';button.className='secondary';button.textContent='فتح شخصية';button.onclick=()=>{$('rewardGrantUid').value=member.uid;$('rewardGrantUid').focus();$('rewardGrantForm').scrollIntoView({behavior:'smooth',block:'center'});};td.append(button);tr.append(td);$('rewardMemberRows').append(tr);
 }$('nextRewardMembers').hidden=!state.nextCursor;
}
