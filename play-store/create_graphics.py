from pathlib import Path
import sys,json
from PIL import Image,ImageDraw,ImageFont
import arabic_reshaper
from bidi.algorithm import get_display
root=Path(__file__).resolve().parents[1];out=Path(sys.argv[1]) if len(sys.argv)>1 else root/'play-store/graphics';out.mkdir(parents=True,exist_ok=True)
fontPath=str(root/'play-store/fonts/NotoSansArabic.ttf')
def font(size):return ImageFont.truetype(fontPath,size)
def ar(s):return get_display(arabic_reshaper.reshape(s))
icon=Image.open(root/'branding/maalish-icon.png').convert('RGB').resize((512,512),Image.Resampling.LANCZOS)
icon.convert('RGBA').save(out/'play-icon-512.png',optimize=True)
mascot=Image.open(root/'branding/maalish-mascot.png').convert('RGBA')
mascot.thumbnail((285,380),Image.Resampling.LANCZOS)
for locale in ['ar','en']:
 im=Image.new('RGB',(1024,500),'#FFF7EA');d=ImageDraw.Draw(im)
 d.ellipse((710,42,1070,435),fill='#DDEFE7')
 d.arc((690,20,1090,460),90,285,fill='#B6DCCE',width=2)
 im.paste(mascot,(737+(255-mascot.width)//2,(500-mascot.height)//2),mascot)
 if locale=='ar':
  title=ar('معلش');subtitle=ar('مكانك الخاص للكلام براحتك')
  d.text((365,110),title,font=font(105),fill='#17324D',anchor='mt',stroke_width=1)
  d.text((365,270),subtitle,font=font(31),fill='#17324D',anchor='mt')
 else:
  d.text((350,120),'Maalish',font=font(88),fill='#17324D',anchor='mt',stroke_width=1)
  d.text((350,280),'Your space to talk freely',font=font(29),fill='#17324D',anchor='mt')
 d.rounded_rectangle((265,376,440,382),radius=3,fill='#00C99B')
 d.text((350,408),'By Increase',font=font(17),fill='#65787C',anchor='mt')
 im.save(out/('feature-'+locale+'.png'),optimize=True)
print(json.dumps({p.name:Image.open(p).size for p in out.glob('*.png')}))

