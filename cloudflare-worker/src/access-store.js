import {googleRequest,unpack} from './operations.js';
export class AccessStore {
  constructor(env){this.env=env;this.name=`projects/${env.FIREBASE_PROJECT_ID}/databases/maalish/documents`;this.url='https://firestore.googleapis.com/v1/'+this.name;}
  async get(path){const doc=await googleRequest(this.env,this.url+'/'+path);return {data:doc?(doc.fields?.dataJson?.stringValue?JSON.parse(doc.fields.dataJson.stringValue):unpack(doc)):null,version:doc?.updateTime??null};}
  fields(data){
    const fields={dataJson:{stringValue:JSON.stringify(data)}};
    for(const key of ['ownerId','uid','targetUid','status','createdAt','updatedAt','active','enforce','day','admin','action','target','at']){
      const value=data[key];if(value===undefined)continue;
      fields[key]=typeof value==='boolean'?{booleanValue:value}:typeof value==='number'?{integerValue:String(value)}:{stringValue:value};
    }
    return fields;
  }
  async commit(changes){
    const writes=changes.map(change=>({...(change.data===undefined?{verify:this.name+'/'+change.path}:change.data===null?{delete:this.name+'/'+change.path}:{update:{name:this.name+'/'+change.path,fields:this.fields(change.data)}}),currentDocument:change.version?{updateTime:change.version}:{exists:false}}));
    try{await googleRequest(this.env,this.url+':commit','POST',{writes});}
    catch(error){if(/\(409\)|\(400\)|\(412\)/.test(error.message))error.conflict=true;throw error;}
  }
  async list(collection,filters=[],limit=1000){
    const fieldFilter=([key,value])=>({fieldFilter:{field:{fieldPath:key},op:'EQUAL',value:typeof value==='boolean'?{booleanValue:value}:{stringValue:String(value)}}});
    const rows=await googleRequest(this.env,this.url+':runQuery','POST',{structuredQuery:{from:[{collectionId:collection}],limit,...(filters.length?{where:filters.length===1?fieldFilter(filters[0]):{compositeFilter:{op:'AND',filters:filters.map(fieldFilter)}}}:{})}});
    return (rows||[]).filter(row=>row.document).map(({document})=>({id:document.name.split('/').pop(),...JSON.parse(document.fields.dataJson.stringValue)}));
  }
  async page(collection,cursor='',limit=100){
    if(cursor&&!/^[A-Za-z0-9_-]{1,128}$/.test(cursor))throw new Error('Invalid cursor');
    const rows=await googleRequest(this.env,this.url+':runQuery','POST',{structuredQuery:{from:[{collectionId:collection}],limit:limit+1,orderBy:[{field:{fieldPath:'__name__'},direction:'ASCENDING'}],
      ...(cursor?{startAt:{values:[{referenceValue:this.name+'/'+collection+'/'+cursor}],before:false}}:{})}});
    const all=(rows||[]).filter(row=>row.document).map(({document})=>({id:document.name.split('/').pop(),...JSON.parse(document.fields.dataJson.stringValue)}));
    return {items:all.slice(0,limit),nextCursor:all.length>limit?all[limit-1].id:''};
  }
}
