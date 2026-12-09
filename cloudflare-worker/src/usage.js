import {AccessError} from './access-service.js';
const write=(path,doc,data)=>({path,version:doc.version,data});
const add=(data,delta)=>{const result={...data};for(const [key,value]of Object.entries(delta))result[key]=Number(result[key]||0)+value;return result;};
export class UsageService{
  constructor(store,{now=Date.now}={}){this.store=store;this.now=now;}
  async retry(work){for(let i=0;i<5;i++){try{return await work();}catch(error){if(!error.conflict||i===4)throw error;}}}
  async download(){return this.retry(async()=>{
    const day=new Date(this.now()).toISOString().slice(0,10),path='operationsUsageDaily/'+day;
    const [daily,total]=await Promise.all([this.store.get(path),this.store.get('operationsMetrics/current')]);
    await this.store.commit([write(path,daily,{...add(daily.data||{},{downloadRequests:1}),day}),write('operationsMetrics/current',total,add(total.data||{},{downloadRequests:1}))]);
  });}
  validate(body){
    if(!body||Object.keys(body).some(key=>!['installId','sessionId','seq','seconds','version'].includes(key))||
      !/^[A-Za-z0-9]{20,40}$/.test(body.installId||'')||!/^[A-Za-z0-9]{20,40}$/.test(body.sessionId||'')||
      !Number.isInteger(body.seq)||body.seq<0||body.seq>2000||!Number.isInteger(body.seconds)||body.seconds<0||body.seconds>60||
      typeof body.version!=='string'||!/^\d{1,3}\.\d{1,3}\.\d{1,3}\+\d{1,7}$/.test(body.version)||body.seq===0&&body.seconds!==0)throw new AccessError('invalid_usage',400);
  }
  async record(uid,body){
    this.validate(body);if(!/^[A-Za-z0-9_-]{1,128}$/.test(uid))throw new AccessError('invalid_account',400);
    return this.retry(async()=>{
      const now=this.now(),day=new Date(now).toISOString().slice(0,10),base='users/'+uid;
      const sessionPath=base+'/usageSessions/'+body.sessionId,installationPath=base+'/installations/'+body.installId,userDayPath=base+'/usageDays/'+day,dailyPath='operationsUsageDaily/'+day;
      const [session,installation,userDay,daily,total,account,config,member]=await Promise.all([sessionPath,installationPath,userDayPath,dailyPath,'operationsMetrics/current','operationsUsers/'+uid,'admissionConfig/current','memberships/'+uid].map(path=>this.store.get(path)));
      if(account.data?.disabled||account.data?.deleting||config.data?.enforce&&member.data?.active!==true)throw new AccessError('account_disabled');
      if(session.data){
        if(session.data.installId!==body.installId)throw new AccessError('invalid_usage',400);
        if(body.seq<=session.data.seq)return {ok:true,duplicate:true};
        if(body.seq!==session.data.seq+1)throw new AccessError('usage_sequence_gap',409);
      }else if(body.seq!==0)throw new AccessError('usage_sequence_gap',409);
      const seconds=session.data?Math.min(body.seconds,Math.max(0,Math.floor((now-session.data.lastAt)/1000)+2)):0;
      const delta={seconds,sessions:session.data?0:1,firstLaunches:installation.data?0:1,activeUsers:userDay.data?0:1};
      const writes=[
        write(sessionPath,session,{installId:body.installId,seq:body.seq,lastAt:now,seconds:(session.data?.seconds||0)+seconds,startedAt:session.data?.startedAt||now,version:body.version}),
        write(userDayPath,userDay,{...add(userDay.data||{},delta),uid,day}),
        write(dailyPath,daily,{...add(daily.data||{},delta),day}),
        write('operationsMetrics/current',total,add(total.data||{},delta)),
        {path:'operationsUsers/'+uid,version:account.version},{path:'admissionConfig/current',version:config.version},{path:'memberships/'+uid,version:member.version},
      ];
      if(!installation.data)writes.push(write(installationPath,installation,{createdAt:now,firstDay:day,version:body.version}));
      await this.store.commit(writes);return {ok:true};
    });
  }
}
