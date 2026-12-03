// Exact UTC-day return among newly admitted, non-migrated accounts. Today is
// excluded from eligibility because its observation window is still open.
export function retention(members,activity,{from,to,now=Date.now()}){
 const daysByUser=new Map();
 for(const row of activity){const days=daysByUser.get(row.uid)||new Set();days.add(row.day);daysByUser.set(row.uid,days);}
 const today=new Date(now).toISOString().slice(0,10),result={1:{eligible:0,returned:0},7:{eligible:0,returned:0}};
 for(const member of members){
  if(['admin','existing'].includes(member.source)||!Number.isFinite(member.createdAt))continue;
  const first=new Date(member.createdAt).toISOString().slice(0,10);if(first<from||first>to)continue;
  for(const day of [1,7]){const target=new Date(Date.parse(first)+day*86400000).toISOString().slice(0,10);
   if(target>to||target>=today)continue;
   result[day].eligible++;if(daysByUser.get(member.uid)?.has(target))result[day].returned++;
  }
 }return result;
}
