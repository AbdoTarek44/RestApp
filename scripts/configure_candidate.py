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
