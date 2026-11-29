from pathlib import Path
import cv2
from PIL import Image,ImageDraw
v=Path(r'C:/Users/Selim/Desktop/Roblox');seq=[('v14044g50000dbs7g87og65ln5rfjml0.mp4',[14,16,18,20,22,24,27,30,31,32,33]),('v26044gc0000dbpl8g7og65sdjc408eg.mp4',[9,11,13,15,17,19,21,28,30,32,35]),('v14025g50000dbs3msvog65uf9v43s7g.mp4',[0,6,8,11.5,12,12.5,14,17,20,22,24.7,27])]
for i,(name,times) in enumerate(seq,1):
 cap=cv2.VideoCapture(str(v/'References/Videos'/name));sheet=Image.new('RGB',(1200,900),(232,238,230));d=ImageDraw.Draw(sheet)
 for j,t in enumerate(times):
  cap.set(cv2.CAP_PROP_POS_MSEC,t*1000);ok,f=cap.read()
  if ok:
   im=Image.fromarray(cv2.cvtColor(f,cv2.COLOR_BGR2RGB));im.thumbnail((290,270));x=j%4*300;y=j//4*300;sheet.paste(im,(x+(300-im.width)//2,y));d.text((x+8,y+275),str(t)+'s',fill=(25,35,25))
 cap.release();sheet.save(v/f'References/Images/S10 new reference {i} motion detail.jpg',quality=92)
