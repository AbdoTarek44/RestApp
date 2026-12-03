'use strict';
const button=document.getElementById('share'),status=document.getElementById('share-status');
button.addEventListener('click',async()=>{
 const url=location.origin+'/';
 try{
  if(navigator.share){await navigator.share({title:'معلش — مكان للكلام براحتك',text:'نزّل معلش للأندرويد',url});status.textContent='';}
  else if(navigator.clipboard){await navigator.clipboard.writeText(url);status.textContent='اتنسخ الرابط. ابعته لموبايلك أو لحد تحب يجرّب معلش.';}
  else{status.textContent='رابط الصفحة: '+url;}
 }catch(error){if(error.name!=='AbortError')status.textContent='تقدر تشارك الرابط من شريط العنوان في المتصفح.';}
});

const invite=new URLSearchParams(location.search).get("invite");
if(/^[A-Z2-9]{12}$/.test(invite||"")){const info=document.getElementById("invite-code");info.hidden=false;info.textContent="كود دعوتك: "+invite+" — احتفظ بيه وأدخله بعد تسجيل الدخول بجوجل.";}
