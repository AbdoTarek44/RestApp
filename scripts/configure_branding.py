from pathlib import Path
import shutil
root=Path(__file__).resolve().parents[1]
manifest=Path('android/app/src/main/AndroidManifest.xml')
s=manifest.read_text(encoding='utf-8').replace('android:label="معلش تجربة"','android:label="معلش"')
assert 'android:label="معلش"' in s
manifest.write_text(s,encoding='utf-8')
res=Path('android/app/src/main/res')
shutil.copytree(root/'branding/android',res,dirs_exist_ok=True)
(res/'drawable').mkdir(parents=True,exist_ok=True)
(res/'drawable-nodpi').mkdir(parents=True,exist_ok=True)
shutil.copyfile(root/'branding/maalish-icon.png',res/'drawable-nodpi/maalish_icon_art.png')
(res/'drawable/maalish_foreground.xml').write_text('<inset xmlns:android="http://schemas.android.com/apk/res/android" android:inset="8%"><bitmap android:src="@drawable/maalish_icon_art" android:gravity="fill"/></inset>',encoding='utf-8')
(res/'values/maalish_colors.xml').write_text('<resources><color name="maalish_icon_background">#153047</color></resources>',encoding='utf-8')
for name in ['ic_launcher.xml','ic_launcher_round.xml']:
 p=res/'mipmap-anydpi-v26'/name;p.parent.mkdir(parents=True,exist_ok=True)
 p.write_text('<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@color/maalish_icon_background"/><foreground android:drawable="@drawable/maalish_foreground"/></adaptive-icon>',encoding='utf-8')
assets=Path('assets/branding');assets.mkdir(parents=True,exist_ok=True)
for name in ['increase-logo.png','maalish-icon.png','maalish-mascot.png','mascot-listening.png','mascot-comforting.png']:shutil.copyfile(root/'branding'/name,assets/name)
shutil.copytree(root/'assets/characters',Path('assets/characters'),dirs_exist_ok=True)
p=Path('pubspec.yaml');s=p.read_text(encoding='utf-8')
if '    - assets/branding/' not in s:s=s.replace('  uses-material-design: true','  uses-material-design: true\n  assets:\n    - assets/branding/\n    - assets/characters/')
p.write_text(s,encoding='utf-8')
