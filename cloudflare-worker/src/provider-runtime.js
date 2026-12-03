import {REPLY_SCHEMA} from './reply-contract.js';
import {readSse} from './streaming.js';
import {ProviderConfig} from './provider-config.js';
import {AccessStore} from './access-store.js';
const cache=new Map();
export function clearProviderCache(env){for(const key of cache.keys())if(key.startsWith(env.FIREBASE_PROJECT_ID+'|'))cache.delete(key);}
export async function getActiveProvider(env,purpose='reply'){
  if(!env.GOOGLE_OPERATIONS_CREDENTIALS)return {purpose,provider:'openai',model:purpose==='reply'?(env.MAALISH_MODEL||'gpt-6.1-terra'):'gpt-transcribe',key:env.OPENAI_API_KEY||''};
  const id=env.FIREBASE_PROJECT_ID+'|'+purpose,cached=cache.get(id);if(cached&&cached.until>Date.now())return cached.value;
  const value=await new ProviderConfig(new AccessStore(env),env).resolve(purpose);cache.set(id,{value,until:Date.now()+5000});return value;
}
const asOpenAI=(text,usage={})=>({status:'completed',output:[{type:'message',content:[{type:'output_text',text}]}],usage:{input_tokens:usage.promptTokenCount||0,output_tokens:(usage.candidatesTokenCount||0)+(usage.thoughtsTokenCount||0)}});
export async function generateReply(active,contents,instruction,acute,config,stream=false,signal){
  const timeout=AbortSignal.timeout(stream?15000:12000),abort=signal?AbortSignal.any([signal,timeout]):timeout;
  const system=`${instruction}\nSafety signal from server: acute=${acute}. If acute=true you MUST set safetyMode=true and use need=safety, stage=safety.`;
  if(active.provider==='openai'){
    const reasoning=/^gpt-(?:6|5\.[1-9])/.test(active.model)?{effort:'none'}:/^gpt-5/.test(active.model)?{effort:'minimal'}:/^o[1-9]/.test(active.model)?{effort:'low'}:undefined;
    const response=await fetch('https://api.openai.com/v1/responses',{method:'POST',signal:abort,
      headers:{'content-type':'application/json',authorization:'Bearer '+active.key},body:JSON.stringify({
        model:active.model,store:false,...(stream?{stream:true}:{}),...(reasoning?{reasoning}:{}),
        ...(!reasoning||reasoning.effort==='none'?{temperature:config.temperature}:{}),
        input:[{role:'developer',content:system},...contents.map(message=>({role:message.role==='model'?'assistant':'user',content:message.parts.map(part=>part.text).join('\n')}))],
        max_output_tokens:config.maxOutputTokens,text:{format:{type:'json_schema',name:'maalish_reply',strict:true,schema:REPLY_SCHEMA}},
      })});
    if(!response.ok){await response.body?.cancel();throw new Error('Reply provider unavailable');}
    return stream?response:response.json();
  }
  if(active.provider!=='gemini')throw new Error('Unsupported provider');
  const endpoint='https://generativelanguage.googleapis.com/v1beta/models/'+encodeURIComponent(active.model)+(stream?':streamGenerateContent?alt=sse':':generateContent');
  const response=await fetch(endpoint,{method:'POST',signal:abort,headers:{'content-type':'application/json','x-goog-api-key':active.key},body:JSON.stringify({
    systemInstruction:{parts:[{text:system}]},contents,
    generationConfig:{temperature:config.temperature,maxOutputTokens:config.maxOutputTokens,responseMimeType:'application/json',responseJsonSchema:REPLY_SCHEMA,
      ...(/^gemini-2\.5/.test(active.model)?{thinkingConfig:{thinkingBudget:0}}:{})},
  })});
  if(!response.ok){await response.body?.cancel();throw new Error('Reply provider unavailable');}
  if(!stream){const data=await response.json(),candidate=data.candidates?.[0];if(data.promptFeedback?.blockReason||candidate?.finishReason!=='STOP')throw new Error('Incomplete reply');
    return asOpenAI((candidate.content?.parts||[]).filter(part=>!part.thought).map(part=>part.text||'').join(''),data.usageMetadata);}
  const encoder=new TextEncoder();let reader;
  const body=new ReadableStream({async start(controller){
    let text='',usage={},completed=false;
    const emit=item=>controller.enqueue(encoder.encode('data: '+JSON.stringify(item)+'\n\n'));
    try{
      reader=readSse(response.body);
      for await(const data of reader){
        if(data.error||data.promptFeedback?.blockReason)throw new Error('Blocked reply');
        const candidate=data.candidates?.[0];
        for(const part of candidate?.content?.parts||[]){if(part.thought||!part.text)continue;text+=part.text;emit({type:'response.output_text.delta',delta:part.text});}
        if(data.usageMetadata)usage=data.usageMetadata;
        if(candidate?.finishReason){if(candidate.finishReason!=='STOP')throw new Error('Incomplete reply');completed=true;}
      }
      if(!completed||!text)throw new Error('Missing completed reply');emit({type:'response.completed',response:asOpenAI(text,usage)});controller.close();
    }catch{try{emit({type:'response.failed'});controller.close();}catch{}}
  },async cancel(){await reader?.return?.();}});
  return new Response(body,{headers:{'content-type':'text/event-stream'}});
}
export async function testProvider(value){
  if(value.purpose==='transcription'){
    const response=await fetch('https://api.openai.com/v1/models/'+encodeURIComponent(value.model),{headers:{authorization:'Bearer '+value.key},signal:AbortSignal.timeout(12000)});
    if(!response.ok){await response.body?.cancel();throw new Error('Model unavailable');}await response.body?.cancel();return;
  }
  const response=await generateReply(value,[{role:'user',parts:[{text:'اختبار اتصال صناعي فقط. رد بجملة مصرية قصيرة تقول إن الاتصال شغال.'}]}],
    'Return the exact required JSON schema. Keep text one short Arabic sentence. Use expression=listening, showIntentChoices=false, safetyMode=false, emotion=neutral, intensity=1, categories=[other], need=listen, stage=opening, memoryCandidates=[], sessionTitle=اختبار, conversationSummary="".',false,{temperature:.5,maxOutputTokens:400});
  if(response.status!=='completed')throw new Error('Incomplete reply');
  const raw=(response.output||[]).flatMap(item=>item.content||[]).filter(item=>item.type==='output_text').map(item=>item.text).join('');
  const parsed=JSON.parse(raw);
  for(const key of REPLY_SCHEMA.required)if(!Object.hasOwn(parsed,key))throw new Error('Unsupported schema');
  if(typeof parsed.text!=='string'||!parsed.text.trim()||!Array.isArray(parsed.categories)||typeof parsed.safetyMode!=='boolean')throw new Error('Unsupported schema');
}
