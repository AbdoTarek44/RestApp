from pathlib import Path
import json
root=Path(__file__).resolve().parents[1]
rows=json.loads((root/'config/characters.json').read_text(encoding='utf-8'))
assert len(rows)==24 and len({x['id'] for x in rows})==24
public=[{k:v for k,v in row.items() if k!='art'} for row in rows]
(root/'cloudflare-worker/src/character-catalog.js').write_text('export const CHARACTERS = '+json.dumps(public,ensure_ascii=False,indent=2)+';\n',encoding='utf-8')
out=root/'v15_patch/lib/widgets';out.mkdir(parents=True,exist_ok=True)
lines=["import 'package:flutter/material.dart';",'class AvatarChoice { final String id,name,tier,metric; final int threshold; const AvatarChoice(this.id,this.name,this.tier,this.metric,this.threshold); }','const avatarChoices = [']
for row in public:lines.append('  AvatarChoice('+','.join(json.dumps(row.get(k,''),ensure_ascii=False) for k in ['id','name','tier','metric'])+','+str(row.get('threshold',0))+'),')
lines+=[' ];',"AvatarChoice avatarById(String id) => avatarChoices.firstWhere((a)=>a.id==id,orElse:()=>avatarChoices.first);",'''class AvatarFace extends StatelessWidget {
 final String id; final double size;
 const AvatarFace({super.key,required this.id,this.size=90});
 @override Widget build(BuildContext context)=>Semantics(image:true,label:'شخصية ${avatarById(id).name}',child:SizedBox.square(dimension:size,child:Image.asset('assets/characters/${avatarById(id).id}.png',fit:BoxFit.contain,cacheWidth:(size*3).ceil().clamp(192,1024),errorBuilder:(context,error,stack)=>const Icon(Icons.face_retouching_natural))));
}''']
(out/'avatar_face.dart').write_text('\n'.join(lines),encoding='utf-8')
