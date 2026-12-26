"""Compile the desktop TableLayout files into Godot screen coordinates."""
from pathlib import Path
from xml.etree import ElementTree as ET
import json,sys,shutil,struct
base=Path(sys.argv[1])
dest=Path(__file__).resolve().parents[1]/'game/assets'
def copy(path):
 p=dest/path
 if not p.exists():
  p.parent.mkdir(exist_ok=True,parents=True)
  shutil.copyfile(base/path,p)
 return path
def axis(t,start,extent,dim):
 count=int(t.get(dim+'s'))
 weights=[1.0]*count
 for x in t.findall(dim+'size'):
  weights[int(x.get(dim))-1]=-float(x.get('fixed')) if x.get('fixed') else float(x.get('relative',1))
 unit=(extent+sum(x for x in weights if x<0))/max(1e-10,sum(x for x in weights if x>0))
 edges=[start]
 for x in weights: edges.append(edges[-1]+(x*unit if x>0 else -x))
 return edges
def read(t,x,y,w,h):
 xs=axis(t,x,w,'col')
 ys=axis(t,y,h,'row')
 for c in t.findall('cell'):
  i=int(c.get('col'))-1;j=int(c.get('row'))-1
  xx=xs[i];yy=ys[j];ww=xs[i+int(c.get('colspan',1))]-xx;hh=ys[j+int(c.get('rowspan',1))]-yy
  if not len(c): continue
  b=c[0]
  if b.tag=='TableLayout':read(b,xx,yy,ww,hh);continue
  if b.tag not in ["Paragraph","Button","CheckButton"]: continue
  cap=b.find('text-caption') if b.tag!='Paragraph' else b
  style=styles.get(cap.get('style',''),{}) if cap is not None else {}
  pt=int(cap.get('font-size',style.get('font-size',17))) if cap is not None else 16
  text=(cap.text or '').strip() if cap is not None else ''
  images={k.tag:copy(k.get('src')) for k in b if k.tag.startswith('image') and k.get('src')}
  name=b.get('name','')
  align=c.get('halign','center')
  if images:
   iw,ih=struct.unpack('>II',(dest/images['image']).read_bytes()[16:24])
   bw=min(ww-3,int(b.get('width',iw)));bh=min(hh-3,int(b.get('height',ih)))
   if name.startswith('File') and screen!='newgame' or name=='Autosave':bw=ww-2
   xx+=(ww-bw)*{'left':0,'center':0.5,'right':1}.get(align,0.5)
   yy+=(hh-bh)*0.5
   ww,hh=bw,bh
  result.append(dict(rect=[xx,yy,ww,hh],kind=b.tag,id=name,text=text,images=images,pt=pt,align=align))
screens={}
for img in ['checkbox_red.png','checkbox_red_checked.png']: copy('images/gui/checkbox/'+img)
styles={}
for screen in ['mainmenu','newgame','loadgame','savegame','options','credits','minimapswitchbuttons']:
 r=ET.parse(base/'gui'/(screen+'.xml')).getroot()
 styles.update({s.get('name'):s.attrib for s in r.iter('DefineStyle')})
 for b in r.iter('Image'):copy(b.get('src'))
 if screen=='mainmenu': continue
 if screen=='minimapswitchbuttons':
  screens['modes']=[[copy(b.find('image-caption').get('src')),(b.findtext('tooltip') or '').strip()] for b in r.iter('CheckButton')]
  continue
 result=[]
 read(r.find('TableLayout'),0,0,1280,800)
 screens[screen]=result
 if screen=='newgame':
  entry=dict(next(x for x in result if x['id']=='File5'))
  entry['id']='File6';entry['rect']=list(entry['rect']);entry['rect'][1]+=entry['rect'][1]-next(x for x in result if x['id']=='File4')['rect'][1]
  result.append(entry)
(dest/'desktop.json').write_text(json.dumps(screens,ensure_ascii=False,indent=1))
