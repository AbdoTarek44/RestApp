// The structured response starts with a JSON text property. Decode only its
// string value; never show JSON metadata or unfinished Unicode escapes.
export class ReplyTextDecoder {
  constructor(){this.raw='';this.emitted='';}
  push(chunk){
    this.raw+=chunk;
    if(this.raw.length>64000)throw new Error('Reply too large');
    const prefix=this.raw.match(/^\s*\{\s*"text"\s*:\s*"/);
    if(!prefix)return '';
    let out='',i=prefix[0].length;
    while(i<this.raw.length){
      const c=this.raw[i++];if(c==='"')break;
      if(c!=='\\'){out+=c;continue;}
      if(i>=this.raw.length)break;
      const escape=this.raw[i++];
      if(escape==='u'){
        const hex=this.raw.slice(i,i+4);if(!/^[0-9a-f]{4}$/i.test(hex))break;
        out+=String.fromCharCode(parseInt(hex,16));i+=4;
      }else{
        const value={'"':'"','\\':'\\','/':'/','b':'\b','f':'\f','n':'\n','r':'\r','t':'\t'}[escape];
        if(value===undefined)throw new Error('Invalid JSON escape');out+=value;
      }
    }
    if(/[\uD800-\uDBFF]$/.test(out))out=out.slice(0,-1);
    if(!out.startsWith(this.emitted))throw new Error('Unstable reply');
    const delta=out.slice(this.emitted.length);this.emitted=out;return delta;
  }
}

export async function* readSse(body){
  const reader=body.getReader(),decoder=new TextDecoder();let buffer='';
  try{
    while(true){
      const {done,value}=await reader.read();
      buffer+=done?decoder.decode():decoder.decode(value,{stream:true});
      // Normalize only complete lines; split CRLF must remain intact.
      let match;
      while((match=/\r?\n\r?\n/.exec(buffer))){
        const frame=buffer.slice(0,match.index);buffer=buffer.slice(match.index+match[0].length);
        const data=frame.split(/\r?\n/).filter(s=>s.startsWith('data:')).map(s=>s.slice(5).trimStart()).join('\n');
        if(data&&data!=='[DONE]')yield JSON.parse(data);
      }
      if(buffer.length>256000)throw new Error('Stream frame too large');
      if(done)break;
    }
  }finally{await reader.cancel().catch(()=>{});reader.releaseLock();}
}

export function replyStream(generate,{requestId,acute,complete,failed,normalize}){
  const encoder=new TextEncoder(),abort=new AbortController();
  let resolve;const finished=new Promise(r=>resolve=r);
  const body=new ReadableStream({
    async start(controller){
      const emit=(event,data)=>controller.enqueue(encoder.encode(`event: ${event}\ndata: ${JSON.stringify(data)}\n\n`));
      try{
        emit('start',{requestId,safetyMode:acute});
        const upstream=await generate(abort.signal),text=new ReplyTextDecoder();let final;
        for await(const item of readSse(upstream.body)){
          if(item.type==='response.output_text.delta'){
            const delta=text.push(item.delta);if(delta)emit('delta',{text:delta});
          }else if(item.type==='response.completed'){final=item.response;}
          else if(['error','response.failed','response.incomplete'].includes(item.type))throw new Error('Incomplete reply');
        }
        if(!final||final.status!=='completed')throw new Error('Missing completed response');
        const reply=normalize(final);emit('done',reply);controller.close();await complete(final);
      }catch{await failed();try{emit('error',{error:'تعذّر إكمال الرد. جرّب تاني.'});}catch{}}
      finally{abort.abort();try{controller.close();}catch{}resolve();}
    },
    cancel(){abort.abort();}
  });
  return {response:new Response(body,{headers:{'content-type':'text/event-stream; charset=utf-8','cache-control':'no-store','x-request-id':requestId,'access-control-allow-origin':'*','access-control-expose-headers':'x-request-id'}}),finished};
}
