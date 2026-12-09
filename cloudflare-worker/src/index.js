import {handleContentReports,deleteContentReportData} from './content-report-api.js';
import {handlePublicSite} from './public-site.js';
import {replyStream} from './streaming.js';
import {handleVoice} from './voice.js';
import {handleAccess,deleteAccessData} from './access-api.js';
import {SYSTEM_PROMPT} from './reply-contract.js';
import {generateReply,getActiveProvider} from './provider-runtime.js';
import {handleProviderAdmin} from './provider-api.js';
import {handleMember} from './member-api.js';
import {handleRewards,deleteRewardData} from './reward-api.js';
import {runReminders,handleEngagement,adminEngagement,deleteEngagementData,setUserPushStatus} from './engagement.js';
import { verifyFirebaseToken } from './auth.js';
import { handleAdmin, appSettings, accountAllowed, trackRequest, deleteOwnAccount, requireAdmin } from './operations.js';
import { adminHtml, adminApp, adminManagement, adminRewards, adminReports, privacyHtml, deletionHtml } from './admin-assets.js';


function json(data, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'access-control-allow-origin': '*',
      'access-control-allow-headers': 'content-type,authorization',
      'cache-control': 'no-store',
      'access-control-allow-methods': 'GET,POST,DELETE,OPTIONS',
      'access-control-expose-headers': 'server-timing,x-request-id',
      ...extraHeaders
    }
  });
}

function normalizeMessages(messages) {
  if (!Array.isArray(messages)) return [];
  const normalized = messages
    .filter(m => m && typeof m.content === 'string' && ['user', 'assistant'].includes(m.role))
    .slice(-20)
    .map(m => ({
      role: m.role === 'assistant' ? 'model' : 'user',
      parts: [{ text: m.content.slice(0, 5000) }]
    }));
  const combined = [];
  for (const message of normalized) {
    if (combined.at(-1)?.role === message.role) combined.at(-1).parts.push(...message.parts);
    else combined.push(message);
  }
  return combined;
}

function acuteSafetySignal(text) {
  const value = String(text || '').toLowerCase();
  const patterns = [
    /انتحار|انتحر|اقتل نفسي|أقتل نفسي|اموت نفسي|أموت نفسي|مش عايز أعيش|مش عايزة أعيش/,
    /هقتله|هقتلها|هأقتله|هأقتلها|اقتل حد|أقتل حد/,
    /ضربني|بيضربني|بيهددني|هددني|عنف|اغتصاب|اعتداء|تحرش بطفل|طفل.*اعتداء/,
    /suicide|kill myself|hurt myself|kill him|kill her|domestic violence|rape|child abuse/
  ];
  return patterns.some(p => p.test(value));
}

function openaiText(response) {
  if(response.status!=='completed')throw new Error('Incomplete AI response');
  const parts=(response.output||[]).filter(v=>v.type==='message').flatMap(v=>v.content||[]);
  if(parts.some(v=>v.type==='refusal'))throw new Error('AI response refused');
  return parts.filter(v=>v.type==='output_text').map(v=>v.text).join('');
}

export default {
  async scheduled(controller,env){return runReminders(env,controller.scheduledTime);},
  async fetch(request, env, ctx) {
    const publicResponse=await handlePublicSite(request,env,ctx);
    if(publicResponse)return publicResponse;
    const started = performance.now();
    let identity, usage = {};
    let tracked = false;
    const marks = {};
    const requestId = crypto.randomUUID();
    const respond = (body, status = 200) => {
      if (identity && !tracked && ctx?.waitUntil) {
        tracked = true;
        ctx.waitUntil(trackRequest(env, identity, status, performance.now()-started, usage).catch(() => {}));
      }
      return json(body, status, {
      'server-timing': [...Object.entries(marks).map(([name, duration]) => `${name};dur=${duration.toFixed(1)}`), `total;dur=${(performance.now() - started).toFixed(1)}`].join(', '),
      'x-request-id': requestId
    });
    };
    if (request.method === 'OPTIONS') return respond({ ok: true });

    const url = new URL(request.url);
    if(url.pathname==='/content-reports'||url.pathname.startsWith('/api/admin/content-reports'))return handleContentReports(request,env);
    if(url.pathname==='/rewards'||url.pathname.startsWith('/rewards/')||url.pathname.startsWith('/api/admin/rewards'))return handleRewards(request,env);
    if(url.pathname==='/profile/avatar'||url.pathname==='/metrics/usage'||url.pathname==='/api/admin/usage')return handleMember(request,env);
    if(url.pathname.startsWith('/api/admin/providers'))return handleProviderAdmin(request,env);
    if(url.pathname.startsWith('/access/')||url.pathname.startsWith('/api/admin/access'))return handleAccess(request,env);
    if(url.pathname.startsWith('/voice/'))return handleVoice(request,env);
    if (['/privacy','/delete-account'].includes(url.pathname) && request.method==='GET') {
      return new Response(url.pathname==='/privacy'?privacyHtml:deletionHtml,{headers:{
        'content-type':'text/html; charset=utf-8','cache-control':'no-cache','x-content-type-options':'nosniff',
        'content-security-policy':"default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; frame-ancestors 'none'"}});
    }
    if (url.pathname === '/account' && request.method === 'DELETE') return deleteOwnAccount(request,env,async(env,uid)=>{await deleteContentReportData(env,uid);await deleteEngagementData(env,uid);await deleteRewardData(env,uid);await deleteAccessData(env,uid);});
    if(url.pathname.startsWith('/push/') || url.pathname.startsWith('/insights/')) return handleEngagement(request,env);
    if(url.pathname.startsWith('/api/admin/notifications') || url.pathname==='/api/admin/insights') {
      let admin; try{admin=await requireAdmin(request,env);}catch{return respond({error:'الدخول للإدارة محتاج حساب مصرّح له وتسجيل دخول حديث.'},403);}
      return adminEngagement(request,env,admin);
    }
    if (url.pathname.startsWith('/api/admin/')) return handleAdmin(request,env,setUserPushStatus);
    if (['/admin','/admin/','/admin/app.js','/admin/management.js','/admin/rewards.js','/admin/reports.js'].includes(url.pathname) && request.method === 'GET') {
      const script = url.pathname.endsWith('.js');
      return new Response(script ? (url.pathname.endsWith('/reports.js')?adminReports:url.pathname.endsWith('/rewards.js')?adminRewards:url.pathname.endsWith('/management.js')?adminManagement:adminApp) : adminHtml, {headers:{
        'content-type': script ? 'application/javascript; charset=utf-8' : 'text/html; charset=utf-8',
        'cache-control':'no-store','x-content-type-options':'nosniff','referrer-policy':'no-referrer',
        'cross-origin-opener-policy':'same-origin-allow-popups',
        'content-security-policy': "default-src 'self'; script-src 'self' https://www.gstatic.com https://apis.google.com; style-src 'self' 'unsafe-inline'; connect-src 'self' https://*.googleapis.com https://securetoken.googleapis.com https://identitytoolkit.googleapis.com https://www.gstatic.com; frame-src https://maalish-8cd54.firebaseapp.com https://accounts.google.com; img-src 'self' data: https://*.googleusercontent.com; object-src 'none'; base-uri 'none'; frame-ancestors 'none'"
      }});
    }
    if (url.pathname === '/app-config' && request.method === 'GET') {
      try { const config=await appSettings(env); return respond({announcement:config.announcement,maintenance:config.maintenance}); }
      catch { return respond({error:'Configuration unavailable'},503); }
    }

    if (url.pathname === '/health' && request.method === 'GET') {
      try{const active=await getActiveProvider(env,'reply');return respond({ok:true,service:'maalish-ai',provider:active.provider,model:active.model,keyConfigured:!!active.key});}
      catch{return respond({ok:false,service:'maalish-ai'},503);}
    }

    if (url.pathname !== '/chat' || request.method !== 'POST') {
      return respond({ error: 'Not found' }, 404);
    }

    if (!env.OPENAI_API_KEY && !env.GOOGLE_OPERATIONS_CREDENTIALS) {
      return respond({ error: 'AI service is not configured.' }, 503);
    }

    if (!env.FIREBASE_PROJECT_ID || !env.CHAT_RATE_LIMITER) {
      return respond({ error: 'Service configuration incomplete.' }, 503);
    }
    const token = request.headers.get('authorization')?.match(/^Bearer (\S+)$/i)?.[1];
    const authStarted = performance.now();
    try { identity = await verifyFirebaseToken(token, env.FIREBASE_PROJECT_ID); }
    catch { return respond({ error: 'Authentication required.' }, 401); }
    marks.auth = performance.now() - authStarted;
    let config;
    try {
      const [settings,allowed] = await Promise.all([appSettings(env),accountAllowed(env,identity)]);
      if (!allowed) return respond({error:'Account disabled.'},403);
      config=settings;
      if (config.maintenance) return respond({error:config.maintenanceMessage,maintenance:true},503);
    } catch { return respond({error:'Service configuration unavailable.'},503); }
    const { success } = await env.CHAT_RATE_LIMITER.limit({ key: identity.sub });
    if (!success) return respond({ error: 'Too many requests.' }, 429);
    if (Number(request.headers.get('content-length')) > 65536) return respond({ error: 'Request too large.' }, 413);
    let body;
    try {
      const reader = request.body?.getReader();
      if (!reader) return respond({ error: 'Invalid JSON.' }, 400);
      const chunks = []; let size = 0;
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        size += value.byteLength;
        if (size > 65536) { await reader.cancel(); return respond({ error: 'Request too large.' }, 413); }
        chunks.push(value);
      }
      const bytes = new Uint8Array(size); let offset = 0;
      for (const chunk of chunks) { bytes.set(chunk, offset); offset += chunk.length; }
      body = JSON.parse(new TextDecoder().decode(bytes));
    } catch { return respond({ error: 'Invalid JSON.' }, 400); }

    const contents = normalizeMessages(body?.messages);
    if (!contents.length) return respond({ error: 'messages is required.' }, 400);

    const profile = body?.profile && typeof body.profile === 'object' ? body.profile : {};
    const latest = [...contents].reverse().find(m => m.role === 'user')?.parts?.map(p=>p.text).join('\n') || '';
    const acute = acuteSafetySignal(latest);

    const profileContext = {
      nickname: String(profile.nickname || '').slice(0, 80),
      style: String(profile.style || 'متوازن').slice(0, 40),
      humor: profile.humor !== false,
      adviceOnlyWhenAsked: profile.adviceOnlyWhenAsked !== false,
      conversationSummary: typeof body.conversationSummary === 'string' ? body.conversationSummary.slice(0, 1600) : '',
      memories: Array.isArray(profile.memories)
        ? profile.memories.slice(-20).map(v => String(v).slice(0, 250))
        : []
    };

    const aiStarted = performance.now();
    try {
      // The complete short conversation is already in contents. Defer the
      // rolling summary until it is needed, without changing safety metadata.
      const compact=body.compactContext===true&&contents.length<=10&&!profileContext.conversationSummary;
      const instruction = `${SYSTEM_PROMPT}\nتفضيلات المستخدم: ${JSON.stringify(profileContext)}${compact?'\nللطلب الحالي فقط: المحادثة كاملة قصيرة، لذا conversationSummary يجب أن يكون نصًا فارغًا. memoryCandidates بحد أقصى معلومة واحدة. حافظ على كل حقول الأمان والتصنيف والرد الطبيعي.':''}`;
      const activeProvider=await getActiveProvider(env,'reply');
      if(!activeProvider.key)throw new Error('AI unavailable');
      const generationConfig = compact?{...config,maxOutputTokens:Math.min(config.maxOutputTokens,700)}:config;
      const normalize = response => {
      const parsed = JSON.parse(openaiText(response));
      if (!parsed || typeof parsed.text !== 'string' || !parsed.text.trim()) throw new Error('Invalid AI reply');
      parsed.intensity = Math.max(1, Math.min(10, Number(parsed.intensity || 5)));
      if (!Array.isArray(parsed.categories)) parsed.categories = ['other'];
      if (!Array.isArray(parsed.memoryCandidates)) parsed.memoryCandidates = [];
      parsed.conversationSummary = String(parsed.conversationSummary || '').slice(0,1600);
      parsed.categories = parsed.categories.slice(0, 6);
      parsed.memoryCandidates = parsed.memoryCandidates.slice(0, 3);
      if (acute) {
        parsed.safetyMode = true;
        parsed.need = 'safety';
        parsed.stage = 'safety';
        parsed.expression = 'worried';
      }
        return parsed;
      };
      if(body.stream===true){
        const stream=replyStream(signal=>generateReply(activeProvider,contents,instruction,acute,generationConfig,true,signal),{
          requestId,acute,normalize,
          complete:async response=>{
            usage={promptTokenCount:response.usage?.input_tokens||0,candidatesTokenCount:response.usage?.output_tokens||0};
            await trackRequest(env,identity,200,performance.now()-started,usage).catch(()=>{});
          },
          failed:()=>trackRequest(env,identity,502,performance.now()-started,usage).catch(()=>{})
        });
        ctx?.waitUntil(stream.finished);return stream.response;
      }
      const response=await generateReply(activeProvider,contents,instruction,acute,generationConfig);
      usage={promptTokenCount:response.usage?.input_tokens||0,candidatesTokenCount:response.usage?.output_tokens||0};
      marks.ai=performance.now()-aiStarted;
      return respond(normalize(response));
    } catch (error) {
      marks.ai = performance.now() - aiStarted;
      return respond({ error: 'AI service temporarily unavailable.' }, 502);
    }
  }
};
