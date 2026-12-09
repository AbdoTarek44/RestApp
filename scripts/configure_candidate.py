"""Apply the approved permanent identity; keep preview install untouched."""
from pathlib import Path
import shutil
gradle=Path('android/app/build.gradle.kts')
s=gradle.read_text(encoding='utf-8')
s=s.replace('applicationId = "com.maalish.app.maalish_app.preview"','applicationId = "com.increase.maalish"')
s=s.replace('storePassword = "android"','storePassword = System.getenv("MAALISH_STORE_PASSWORD")')
s=s.replace('keyPassword = "android"','keyPassword = System.getenv("MAALISH_KEY_PASSWORD")')
s=s.replace('keyAlias = "androiddebugkey"','keyAlias = System.getenv("MAALISH_KEY_ALIAS")')
assert 'applicationId = "com.increase.maalish"' in s
gradle.write_text(s,encoding='utf-8')
shutil.copyfile('../config/google-services.candidate.json','android/app/google-services.json')

manifest=Path('android/app/src/main/AndroidManifest.xml')
text=manifest.read_text(encoding='utf-8')
text=text.replace('<application', '<application android:allowBackup="false" android:fullBackupContent="@xml/backup_rules" android:dataExtractionRules="@xml/data_extraction_rules" android:usesCleartextTraffic="false"',1)
manifest.write_text(text,encoding='utf-8')
xml=Path('android/app/src/main/res/xml');xml.mkdir(parents=True,exist_ok=True)
excludes=''.join('<exclude domain="'+d+'" path="." />' for d in ['root','file','database','sharedpref','external'])
(xml/'backup_rules.xml').write_text('<?xml version="1.0" encoding="utf-8"?><full-backup-content>'+excludes+'</full-backup-content>',encoding='utf-8')
(xml/'data_extraction_rules.xml').write_text('<?xml version="1.0" encoding="utf-8"?><data-extraction-rules><cloud-backup>'+excludes+'</cloud-backup><device-transfer>'+excludes+'</device-transfer></data-extraction-rules>',encoding='utf-8')
