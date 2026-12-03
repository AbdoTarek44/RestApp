export class MemoryStore {
  docs=new Map();sequence=0;
  async get(path){const doc=this.docs.get(path);return doc?structuredClone(doc):{data:null,version:null};}
  async commit(writes){
    for(const write of writes)if((this.docs.get(write.path)?.version??null)!==write.version)throw Object.assign(Error('conflict'),{conflict:true});
    for(const write of writes)if(write.data===null)this.docs.delete(write.path);else if(write.data!==undefined)this.docs.set(write.path,{data:structuredClone(write.data),version:String(++this.sequence)});
  }
  async list(collection,filters=[],limit=1000){return [...this.docs].filter(([path,doc])=>path.startsWith(collection+'/')&&path.split('/').length===collection.split('/').length+1&&filters.every(([key,value])=>doc.data[key]===value)).slice(0,limit).map(([path,doc])=>({id:path.split('/').pop(),...structuredClone(doc.data)}));}
  seed(path,data){this.docs.set(path,{data,version:String(++this.sequence)});}
}
