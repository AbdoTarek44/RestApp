"""Use durable GitHub secrets, never an evictable cache, for Android signing."""
import base64,json,os,subprocess,tempfile
from pathlib import Path
signing=json.loads(os.environ['MAALISH_ANDROID_SIGNING'])
certificate=json.loads(Path('../config/android-signing-certificate.json').read_text(encoding='utf-8'))
with tempfile.TemporaryDirectory(prefix='maalish-signing-') as directory:
    keystore=Path(directory)/'maalish-upload.jks'
    keystore.write_bytes(base64.b64decode(os.environ['MAALISH_ANDROID_KEYSTORE'],validate=True))
    env={**os.environ,'MAALISH_SIGNING_STORE':str(keystore),'MAALISH_STORE_PASSWORD':signing['storePassword'],
         'MAALISH_KEY_PASSWORD':signing['keyPassword'],'MAALISH_KEY_ALIAS':signing['alias']}
    result=subprocess.check_output(['keytool','-list','-v','-keystore',str(keystore),'-storepass:env',
        'MAALISH_STORE_PASSWORD','-alias',signing['alias']],env=env,text=True)
    assert certificate['SHA256'].upper() in result.replace(':',''), 'Signing certificate mismatch'
    for kind in ['appbundle','apk']:
        subprocess.run(['flutter','build',kind,'--release','--dart-define-from-file=../config/firebase.candidate.android.json'],env=env,check=True)
