import {test} from 'node:test';
import assert from 'node:assert/strict';
import {ReplyTextDecoder, readSse,replyStream} from '../src/streaming.js';

test('only streams text field, including split escapes and emoji',()=>{
  const raw=JSON.stringify({text:'سامعك "بجد"\n🤍',secret:'never emit'});
  const decoder=new ReplyTextDecoder();let result='';
  for(const char of raw)result+=decoder.push(char);
  assert.equal(result,'سامعك "بجد"\n🤍');
});
test('completed reply is visible before telemetry finishes, failure never emits done',async()=>{
  let release;const pending=new Promise(r=>release=r),events=[];
  const upstream=items=>new Response(items.map(item=>`data: ${JSON.stringify(item)}\n\n`).join(''));
  const run=replyStream(async()=>upstream([{type:'response.output_text.delta',delta:'{"text":"hello"}'},
    {type:'response.completed',response:{status:'completed',text:'hello'}}]),{
      requestId:'test',acute:false,normalize:value=>({text:value.text}),complete:()=>pending,failed:async()=>events.push('failed')});
  const reader=run.response.body.getReader();let text='';
  while(!text.includes('event: done')){const value=await reader.read();text+=new TextDecoder().decode(value.value);}
  assert.match(text,/hello/);release();await run.finished;
  const fail=replyStream(async()=>upstream([{type:'response.output_text.delta',delta:'{"text":"partial'},
    {type:'response.incomplete'}]),{requestId:'test',acute:false,normalize:()=>{throw Error();},complete:async()=>{},failed:async()=>events.push('failed')});
  const output=await fail.response.text();assert.match(output,/event: error/);assert.doesNotMatch(output,/event: done/);
  assert.equal(events.length,1);
});
test('streams early, before metadata or completed object',()=>{
  const d=new ReplyTextDecoder();
  assert.equal(d.push('{"text":"أنا سامعك'),'أنا سامعك');
  assert.equal(d.push('","categories":["work"]}'),'');
});
test('SSE handles split UTF8 and CRLF and bounded payloads',async()=>{
  const bytes=new TextEncoder().encode('event: delta\r\ndata: {"text":"أهلًا🤍"}\r\n\r\ndata: [DONE]\n\n');
  const stream=new ReadableStream({start(c){for(const b of bytes)c.enqueue(Uint8Array.of(b));c.close();}});
  const out=[];for await(const item of readSse(stream))out.push(item);
  assert.deepEqual(out,[{text:'أهلًا🤍'}]);
});
