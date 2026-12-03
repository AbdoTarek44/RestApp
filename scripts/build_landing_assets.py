from pathlib import Path
import json,base64
root=Path(__file__).resolve().parents[1]
items={'landingHtml':root/'landing/index.html','landingCss':root/'landing/styles.css','landingJs':root/'landing/app.js'}
lines=['export const '+name+' = '+json.dumps(p.read_text(encoding='utf-8-sig'),ensure_ascii=False)+';' for name,p in items.items()]
assets={name:base64.b64encode((root/'branding'/file).read_bytes()).decode() for name,file in [('/assets/maalish-icon.png','maalish-icon.png'),('/assets/increase-logo.png','increase-logo.png')]}
lines.append('export const PUBLIC_ASSETS = '+json.dumps(assets)+';')
(root/'cloudflare-worker/src/landing-assets.js').write_text('\n'.join(lines)+'\n',encoding='utf-8')
