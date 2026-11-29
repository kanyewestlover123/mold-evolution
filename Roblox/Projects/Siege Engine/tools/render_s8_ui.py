"""Approximate offline rendering of actual headless instances, not Studio."""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
FONT='C:/Windows/Fonts/arialbd.ttf'
INK=(30,36,40)
def rgb(c):return tuple(round(v*255) for v in c)
def render(node,im,box):
 if not node.get('visible',True):return
 x,y,w,h=box;d=ImageDraw.Draw(im)
 if node['class']!='ScreenGui' and node['transparency']<1:d.rounded_rectangle((x,y,x+w,y+h),radius=8,fill=rgb(node['color']),outline=INK,width=3)
 text=node.get('text','')
 if text:
  sz=max(8,int(h*.78))
  while sz>8:
   f=ImageFont.truetype(FONT,sz)
   if d.textlength(text,font=f)<w-8:break
   sz-=1
  f=ImageFont.truetype(FONT,sz)
  d.text((x+w/2,y+h/2),text,font=f,anchor='mm',fill=rgb(node.get('textColor',[1,1,1])),stroke_width=2,stroke_fill=INK)
 for c in sorted(node.get('children',[]),key=lambda c:c['z']):
  sx,ox,sy,oy=c['position'];sw,ow,sh,oh=c['size'];cw,ch=c.get('absolute',[w*sw+ow,h*sh+oh]);ax,ay=c.get('anchor',[0,0])
  if node['class']=='ScrollingFrame':
   layer=im.copy()
   render(c,layer,(x+w*sx+ox-ax*cw,y+h*sy+oy-ay*ch,cw,ch))
   im.paste(layer.crop((int(x),int(y),int(x+w),int(y+h))),(int(x),int(y)))
  else:render(c,im,(x+w*sx+ox-ax*cw,y+h*sy+oy-ay*ch,cw,ch))
for entry in json.loads(Path('build/s8-ui-layout.json').read_text()):
 w,h=entry['size'];im=Image.new('RGB',(w,h),(172,214,234))
 p=entry['index'];sw,ow,sh,oh=p['size'];pw,ph=p['absolute'];sx,ox,sy,oy=p['position'];ax,ay=p['anchor']
 render(p,im,(w*sx+ox-ax*pw,h*sy+oy-ay*ph,pw,ph))
 im.save(f'build/s8-index-{w}x{h}.png')
