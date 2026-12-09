"""Verify Play package identity, native 16 KiB structure, signing and backup policy."""
import argparse,hashlib,json,os,re,struct,subprocess,zipfile
from pathlib import Path
from xml.etree import ElementTree as ET
p=argparse.ArgumentParser();p.add_argument('--aab',required=True);p.add_argument('--apk',required=True);p.add_argument('--bundletool',required=True);p.add_argument('--output',required=True);a=p.parse_args()
def run(args):return subprocess.check_output(args,text=True,stderr=subprocess.STDOUT)
def tool(*args):return run(['java','-jar',a.bundletool,*args])
tool('validate','--bundle='+a.aab)
config=tool('dump','config','--bundle='+a.aab)
assert 'PAGE_ALIGNMENT_16K' in config,'AAB must request 16 KiB zip alignment'
manifest=ET.fromstring(tool('dump','manifest','--bundle='+a.aab,'--module=base'))
ns='{http://schemas.android.com/apk/res/android}'
assert manifest.attrib['package']=='com.increase.maalish'
assert manifest.attrib[ns+'versionCode']=='18' and manifest.attrib[ns+'versionName']=='0.17.0'
sdk=manifest.find('uses-sdk');assert int(sdk.attrib[ns+'targetSdkVersion'])>=36 and int(sdk.attrib[ns+'minSdkVersion'])==24
app=manifest.find('application');assert app.attrib.get(ns+'debuggable','false')=='false'
assert app.attrib.get(ns+'allowBackup')=='false';assert app.attrib.get(ns+'usesCleartextTraffic')=='false'
permissions=sorted(x.attrib[ns+'name'] for x in manifest.findall('uses-permission'))
assert not any(any(s in v for s in ['ACCESS_FINE_LOCATION','READ_CONTACTS','READ_PHONE_STATE','MANAGE_EXTERNAL_STORAGE','READ_EXTERNAL_STORAGE','WRITE_EXTERNAL_STORAGE']) for v in permissions)
cert=json.loads(Path('config/android-signing-certificate.json').read_text())['SHA256'].replace(':','').lower()
signature=run(['keytool','-printcert','-jarfile',a.aab]);assert cert in signature.replace(':','').lower()
native=[]
for archivePath in [a.aab,a.apk]:
 with zipfile.ZipFile(archivePath) as z:
  for name in z.namelist():
   if not name.endswith('.so'):continue
   b=z.read(name);assert b[:4]==b'\x7fELF'
   if b[4]!=2:continue
   assert b[5]==1,'Unexpected ELF byte order'
   phoff=struct.unpack_from('<Q',b,32)[0];entry,count=struct.unpack_from('<HH',b,54);loads=[]
   for i in range(count):
    fields=struct.unpack_from('<IIQQQQQQ',b,phoff+i*entry)
    if fields[0]==1:
     _,_,offset,vaddr,_,_,_,align=fields;assert align>=16384 and offset%16384==vaddr%16384,(name,align);loads.append(align)
   assert loads;native.append({'archive':Path(archivePath).suffix,'name':name,'loadAlignment':min(loads)})
  if archivePath==a.apk:
   for item in z.infolist():
    if item.filename.endswith('.so') and item.compress_type==zipfile.ZIP_STORED:
     with open(archivePath,'rb') as f:f.seek(item.header_offset+26);nl,el=struct.unpack('<HH',f.read(4))
     assert (item.header_offset+30+nl+el)%16384==0,item.filename
result={'package':'com.increase.maalish','version':'0.17.0+18','targetSdk':int(sdk.attrib[ns+'targetSdkVersion']),'certificate':cert,'bundleValidated':True,'alignment':'PAGE_ALIGNMENT_16K','nativeLibraries':native,'backupsDisabled':True,'cleartextDisabled':True,'permissions':permissions,'files':{Path(v).name:{'bytes':Path(v).stat().st_size,'sha256':hashlib.sha256(Path(v).read_bytes()).hexdigest()} for v in [a.aab,a.apk]},'runtimeDeviceTest':'Play pre-launch report and physical-device acceptance run after Console upload'}
Path(a.output).write_text(json.dumps(result,indent=2));print(json.dumps({k:v for k,v in result.items() if k!='nativeLibraries'},indent=2))
