import {test} from 'node:test';
import assert from 'node:assert/strict';
import {generateReply} from '../src/provider-runtime.js';
import {readSse} from '../src/streaming.js';
const active={provider:'gemini',model:'gemini-2.5-flash',key:'private-test-key'};
const contents=[{role:'user',parts:[{text:'synthetic'}]}];
const config={temperature:.5,maxOutputTokens:400};
test('Gemini uses only the trusted host, private header and the shared schema',async()=>{
 const saved=globalThis.fetch;
 try{globalThis.fetch=async(url,options)=>{
  assert.equal(url,'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent');
  assert.equal(options.headers['x-goog-api-key'],active.key);
  const body=JSON.parse(options.body);assert.equal(body.generationConfig.responseMimeType,'application/json');
  assert.equal(body.generationConfig.thinkingConfig.thinkingBudget,0);assert.deepEqual(body.contents,contents);
  assert.match(body.systemInstruction.parts[0].text,/acute=true/);
  return Response.json({candidates:[{finishReason:'STOP',content:{parts:[{thought:true,text:'hidden'},{text:'{"text":"ok"}'}]}}],usageMetadata:{promptTokenCount:12,candidatesTokenCount:4,thoughtsTokenCount:2}});
 };
 const result=await generateReply(active,contents,'system',true,config);
 assert.equal(result.output[0].content[0].text,'{"text":"ok"}');assert.equal(result.usage.output_tokens,6);
 }finally{globalThis.fetch=saved;}
});
test('Gemini streaming preserves deltas and requires successful completion',async()=>{
 const saved=globalThis.fetch;
 try{for(const finish of ['STOP','MAX_TOKENS',null]){
  globalThis.fetch=async()=>new Response([{candidates:[{content:{parts:[{text:'{"text":"ok"}'}]}}]},...(finish?[{candidates:[{finishReason:finish}],usageMetadata:{promptTokenCount:3,candidatesTokenCount:4}}]:[])].map(x=>'data: '+JSON.stringify(x)+'\n\n').join(''));
  const response=await generateReply(active,contents,'system',false,config,true),events=[];
  for await(const event of readSse(response.body))events.push(event);
  assert.equal(events[0].type,'response.output_text.delta');
  assert.equal(events.at(-1).type,finish==='STOP'?'response.completed':'response.failed');
 }}finally{globalThis.fetch=saved;}
});
test('Gemini blocks and upstream errors fail without leaking provider response',async()=>{
 const saved=globalThis.fetch;
 try{for(const response of [Response.json({promptFeedback:{blockReason:'SAFETY'}}),new Response('private-test-key',{status:403})]){
  globalThis.fetch=async()=>response;
  await assert.rejects(generateReply(active,contents,'system',false,config),error=>!error.message.includes(active.key));
 }}finally{globalThis.fetch=saved;}
});
