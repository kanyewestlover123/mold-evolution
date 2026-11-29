from pathlib import Path
import shutil,hashlib,cv2,json
from PIL import Image,ImageDraw,ImageFont
vault=Path(r'C:/Users/Selim/Desktop/Roblox')
source=Path(r'C:/Users/Selim/.codex/codex-remote-attachments/01a1e1ae-0429-7272-995e-5841f031b513/694A9FCD-A3AF-4946-96EF-62282333EEED')
meta=[]
for i,p in enumerate(sorted(source.glob('*.mp4')),1):
 name=p.name.split('-',1)[1];dst=vault/'References/Videos'/name
 assert not dst.exists() or hashlib.sha256(dst.read_bytes()).digest()==hashlib.sha256(p.read_bytes()).digest()
 if not dst.exists():shutil.copy2(p,dst)
 cap=cv2.VideoCapture(str(dst));fps=cap.get(cv2.CAP_PROP_FPS);frames=int(cap.get(cv2.CAP_PROP_FRAME_COUNT));duration=frames/fps
 w,h=int(cap.get(3)),int(cap.get(4));times=[duration*j/12 for j in range(12)]
 sheet=Image.new('RGB',(4*250,3*280),(234,239,232));draw=ImageDraw.Draw(sheet)
 for j,t in enumerate(times):
  cap.set(cv2.CAP_PROP_POS_MSEC,t*1000);ok,frame=cap.read()
  if ok:
   im=Image.fromarray(cv2.cvtColor(frame,cv2.COLOR_BGR2RGB));im.thumbnail((246,250))
   x=(j%4)*250;y=(j//4)*280;sheet.paste(im,(x+(250-im.width)//2,y));draw.text((x+6,y+253),f'{t:.2f}s',fill=(25,35,25))
 cap.release();out=f'S10 new reference {i} contact sheet.jpg';sheet.save(vault/'References/Images'/out,quality=90)
 meta.append(dict(file=name,duration=round(duration,3),fps=fps,width=w,height=h,sha256=hashlib.sha256(dst.read_bytes()).hexdigest(),sheet=out))
print(json.dumps(meta,indent=2))
(vault/'Coordination/Tools/s10-reference-metadata.json').write_text(json.dumps(meta,indent=2))
