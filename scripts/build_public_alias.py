from pathlib import Path
import shutil,json
root=Path(__file__).resolve().parents[1]
out=root/'public-download/dist';out.mkdir(parents=True,exist_ok=True)
shutil.copyfile(root/'public-download/src/worker.js',out/'_worker.js')
(out/'index.html').write_text((root/'landing/index.html').read_text(encoding='utf-8-sig').replace('https://maalish-ai.maalish-abdotarek44.workers.dev','https://maalish.pages.dev'),encoding='utf-8')
(out/'_routes.json').write_text(json.dumps({'version':1,'include':['/*'],'exclude':[]}),encoding='utf-8')
