"""La Roma from OpenStreetMap: real streets, turned to the game's grid and drawn in palette tones.
Map data (c) OpenStreetMap contributors, ODbL."""
import json,sys
from hitos import *
LAT,LON=19.4186,-99.1625
KX=111320*cos(LAT*pi/180); KY=110600
def project(lat,lon,rot):
    x,y=(lon-LON)*KX,(lat-LAT)*KY; c,s=cos(rot),sin(rot); return x*c-y*s,-(x*s+y*c)     # metres; +y south
W_={'trunk':3,'primary':3,'secondary':3,'tertiary':2,'residential':2,'living_street':1,'pedestrian':1}
def build(path):
    d=json.load(open(path))['elements']; roads=[]; parks=[]; ang=[]
    for e in d:
        if 'geometry' not in e: continue
        g=[(p['lat'],p['lon']) for p in e['geometry']]; t=e['tags']
        if 'highway' in t: roads.append((t.get('name',''),t['highway'].replace('_link',''),g))
        elif len(g)>3: parks.append((t.get('name',''),g))
    ors=[g for n,h,g in roads if 'Orizaba' in n and h=='tertiary']; v=[project(*p,0) for g in ors for p in(g[0],g[-1])]
    a=min(v,key=lambda q:q[1]); b=max(v,key=lambda q:q[1]); rot=np.arctan2(b[0]-a[0],b[1]-a[1])
    return roads,parks,rot
def draw(path):
    roads,parks,rot=build(path); M=6.0; HX,HY=1000,960                   # one pixel cell = 6 m
    n,mv=int(2*HX/M),int(2*HY/M); g=np.zeros((mv,n),np.uint8); kind={'primary':2,'trunk':2,'secondary':2}
    def cell(p): x,y=project(*p,-rot) if False else project(*p,ROT); return (x+HX)/M,(y+HY)/M
    global ROT; best=None
    for ROT in(rot,-rot):                                               # keep whichever turn makes Orizaba vertical
        q=[cell(p) for nme,h,gg in roads if 'Orizaba' in nme and h=='tertiary' for p in(gg[0],gg[-1])]; sp=max(a for a,_ in q)-min(a for a,_ in q)
        if best is None or sp<best[0]: best=(sp,ROT)
    ROT=best[1]
    base=Cv(n,mv); 
    for y in range(mv):
        for x in range(n): base.p[y,x]=C('stone',4)
    for nme,gg in parks:
        pts=[cell(p) for p in gg]
        a=abs(sum(pts[i][0]*pts[(i+1)%len(pts)][1]-pts[(i+1)%len(pts)][0]*pts[i][1] for i in range(len(pts))))/2
        if a>12: base.poly(pts,lambda x,y:C('leaf',2 if (x*7+y*5)%11 else 3))
    for lvl in(1,2):
        for nme,h,gg in roads:
            big=h in kind
            if (2 if big else 1)!=lvl: continue
            t=W_.get(h,1)+(1 if 'Insurgentes' in nme or 'Reforma' in nme or 'Chapultepec' in nme else 0); c=C('gold',3) if 'Insurgentes' in nme else C('gold',2) if big else C('walk',5)
            pts=[cell(p) for p in gg]
            for i in range(len(pts)-1): base.line(*pts[i],*pts[i+1],c,t)
    return base,cell
if __name__=='__main__':
    from PIL import Image
    base,cell=draw(sys.argv[1]); fx,fy,fs=86,56,160                          # 96 x 96 tiles at 10 m a tile
    for i in range(-1,fs+1):                                            # everything outside the playable square steps down a shade
        pass
    yy,xx=np.mgrid[0:base.h,0:base.w]; out=(xx<fx)|(xx>=fx+fs)|(yy<fy)|(yy>=fy+fs); base.p[out]=shade(base.p[out],2)
    for i in range(fs):
        if i%8<6:
            for q in((fx+i,fy),(fx+i,fy+fs-1),(fx,fy+i),(fx+fs-1,fy+i)): base.px(*q,C('blue',2))
    crop=Cv(300,190); crop.p=base.p[42:232,16:316].copy(); lut=np.array(PAL,np.uint8)
    Image.fromarray(lut[crop.p]).save(sys.argv[2],optimize=True)
    pts={'cibeles':(19.41960,-99.16715),'insurgentes':(19.42345,-99.16325),'rio':(19.41945,-99.15950)}
    print({k:(round(cell(p)[0]-16),round(cell(p)[1]-42)) for k,p in pts.items()})
