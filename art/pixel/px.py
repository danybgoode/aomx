"""Indexed pixel-art engine for Battle for La Roma. Every pixel is a palette index: nothing is
resampled, blurred or alpha-blended. World axes: a runs down-right, b runs down-left, z runs up.
Screen: x = a - b, y = (a + b) / 2 - z  (2:1 dimetric; one map tile = 24 world units = 48x24 px)."""
import numpy as np, random

RAMPS = {  # dark -> light. Shadows lean violet, lights lean warm: that is the whole look.
 'ink':   ['1b1028','2f1e3f'],
 'stone': ['4b3150','7a5265','a97c78','d0a688','ebcda6','faebcd'],   # cantera
 'white': ['5d5a86','8f8fb4','bfc3d8','e6e6e6','fffdf4'],           # lime wash, marble, cloth
 'road':  ['2a2743','383655','484868','5b5d7c','767b95'],
 'walk':  ['5a4764','80687c','a68d91','c6b0a6','ddccb9','eee2cc'],
 'brick': ['4a1834','7d2638','b03f3d','d8694a','f29c69'],
 'red':   ['6b1038','a81b3d','de3440','ff6f5c'],
 'gold':  ['7d3f22','bd6d20','eba22b','ffd04f','fff0a3'],
 'pink':  ['64124f','a81c73','e23c93','ff83b5','ffc2d4'],
 'jaca':  ['2f1c57','4c2f86','7049b4','9a72dc','c6a4f4','ead3ff'],
 'leaf':  ['10293a','194a43','2f713f','629b3c','a3c64c','dfe678'],
 'teal':  ['0e3548','15616f','2a9a94','74d3b8','c4f3d8'],
 'blue':  ['161f50','243f92','3873cf','6fb2f0','bfe6fa'],
 'skin':  ['592634','8a4538','ba7049','dd9e69','f6ca96'],
 'wood':  ['381c2c','60362e','915b38','bf8a50','deb77a'],
 'club':  ['161f50','243f92','3873cf','6fb2f0'],                    # swapped per club
 'glass': ['1d2348','2c3f6b','4d6f95','9cc6cf'],                    # lit from inside at night
 'wave':  ['1f6fae','2f8ac4','4aa8d6','2f8ac4','7fd0e6','4aa8d6'],  # colour-cycled water
 'lamp':  ['d9cfa8','fff3c4'],                                      # bulbs
 'neon':  ['b53a7a','ff8fc0'],
 'glow':  ['1d2348','2c3f6b','4d6f95','9cc6cf'],                    # same glass by day; somebody is home at night
 'tela':  ['6b1038','a81b3d','de3440','ff6f5c'],                    # a uniform's cloth: red at the stand, club colour in a match
}
PAL=[(0,0,0)]; IDX={}
for n,cs in RAMPS.items():
    IDX[n]=[]
    for c in cs:
        IDX[n].append(len(PAL)); PAL.append(tuple(int(c[i:i+2],16) for i in (0,2,4)))
NAMES=[None]+[(n,i) for n,cs in RAMPS.items() for i in range(len(cs))]
INK=IDX['ink'][0]
def C(r,l):
    R=IDX[r]; return R[max(0,min(len(R)-1,int(l)))]
# shadow = one honest step down the same ramp, never a black veil
SHADE=np.arange(len(PAL),dtype=np.uint8)
for i,n in enumerate(NAMES):
    if n and n[0] not in('wave','lamp','neon','glass','glow'): SHADE[i]=C(n[0],n[1]-1) if n[1]>0 else i
def shade(idx,k=1):
    for _ in range(k): idx=SHADE[idx]
    return idx
# selective outline: each colour's own dark, not black
OUT=np.full(len(PAL),INK,np.uint8)
for i,n in enumerate(NAMES):
    if n and n[0] not in('ink','wave','lamp','neon','glass','glow','road'): OUT[i]=C(n[0],0)

def tag(p,person=False):
    """Alpha that tells the game what a pixel is, so it can light up at night: 254 anything, 250 bulbs, 249 neon, and
    windows somebody is home behind in three turns, 253 first, 251 last. A person is 248: they keep more of their colour, so a fight reads at night."""
    kind=lambda r:np.isin(p,IDX[r]); a=np.where(p>0,248 if person else 254,0).astype(np.uint8); a[kind('lamp')]=250; a[kind('neon')]=249; g=kind('glow'); a[g]=253
    if person: return a
    seen=np.zeros(p.shape,bool)
    for y,x in zip(*np.nonzero(g)):
        if seen[y,x]: continue
        todo=[(y,x)]; seen[y,x]=True; pane=[]
        while todo:
            j,i=todo.pop(); pane.append((j,i))
            for dj in(-2,-1,0,1,2):                                      # a window's bars don't split it
                for di in(-2,-1,0,1,2):
                    v,u=j+dj,i+di
                    if 0<=v<p.shape[0] and 0<=u<p.shape[1] and g[v,u] and not seen[v,u]: seen[v,u]=True; todo.append((v,u))
        for j,i in pane: a[j,i]=253-(x*7+y*3)%3
    return a

class Cv:
    def __init__(s,w,h,ox=0,oy=0): s.w,s.h,s.ox,s.oy=w,h,ox,oy; s.p=np.zeros((h,w),np.uint8)
    def px(s,x,y,c):
        x=int(x)+s.ox; y=int(y)+s.oy
        if 0<=x<s.w and 0<=y<s.h and c is not None: s.p[y,x]=c
    def get(s,x,y):
        x=int(x)+s.ox; y=int(y)+s.oy
        return int(s.p[y,x]) if 0<=x<s.w and 0<=y<s.h else 0
    def rect(s,x,y,w,h,c):
        x,y,w,h=round(x),round(y),round(w),round(h)
        X=max(0,x+s.ox);Y=max(0,y+s.oy); s.p[Y:max(0,y+s.oy+h),X:max(0,x+s.ox+w)]=c
    def h_(s,x,y,w,c): s.rect(x,y,w,1,c)
    def v_(s,x,y,h,c): s.rect(x,y,1,h,c)
    def line(s,x0,y0,x1,y1,c,t=1):
        x0,y0,x1,y1=map(round,(x0,y0,x1,y1)); dx,dy=abs(x1-x0),-abs(y1-y0); sx=1 if x0<x1 else -1; sy=1 if y0<y1 else -1; e=dx+dy
        while True:
            for i in range(t):
                for j in range(t): s.px(x0+i,y0+j,c)
            if x0==x1 and y0==y1: break
            e2=2*e
            if e2>=dy: e+=dy; x0+=sx
            if e2<=dx: e+=dx; y0+=sy
    def blob(s,cx,cy,rx,ry,ramp,lo=0,hi=9,lx=-.55,ly=-.75,amb=.12,cols=None):
        """Solid lit like a ball: hard bands, no blending."""
        n=len(IDX[ramp]) if cols is None else len(cols); hi=min(hi,n-1)
        for y in range(int(cy-ry)-1,int(cy+ry)+2):
            for x in range(int(cx-rx)-1,int(cx+rx)+2):
                u=(x+.5-cx)/rx; v=(y+.5-cy)/ry; d=u*u+v*v
                if d<=1:
                    k=u*lx+v*ly+(1-d)**.5*.45+amb
                    l=lo+(hi-lo)*max(0,min(1,(k+.55)/1.35))
                    s.px(x,y,C(ramp,round(l)) if cols is None else cols[round(l)])
    def ell(s,cx,cy,rx,ry,c):
        for y in range(int(cy-ry)-1,int(cy+ry)+2):
            for x in range(int(cx-rx)-1,int(cx+rx)+2):
                if ((x+.5-cx)/rx)**2+((y+.5-cy)/ry)**2<=1: s.px(x,y,c(x,y) if callable(c) else c)
    def poly(s,pts,c):
        ys=[p[1] for p in pts]
        for y in range(int(min(ys)),int(max(ys))+1):
            xs=[]
            for i in range(len(pts)):
                (x0,y0),(x1,y1)=pts[i],pts[(i+1)%len(pts)]
                if y0==y1: continue
                if min(y0,y1)<=y+.5<max(y0,y1): xs.append(x0+(y+.5-y0)*(x1-x0)/(y1-y0))
            xs.sort()
            for i in range(0,len(xs)-1,2):
                for x in range(round(xs[i]),max(round(xs[i])+1,round(xs[i+1]))): s.px(x,y,c(x,y) if callable(c) else c)
    def blit(s,o,x=0,y=0,flip=False):
        """Draw o so that its origin lands on (x,y)."""
        P=o.p[:,::-1] if flip else o.p; oox=o.w-1-o.ox if flip else o.ox
        X=x+s.ox-oox; Y=y+s.oy-o.oy
        x0,y0=max(0,X),max(0,Y); x1,y1=min(s.w,X+o.w),min(s.h,Y+o.h)
        if x1<=x0 or y1<=y0: return
        src=P[y0-Y:y1-Y,x0-X:x1-X]; d=s.p[y0:y1,x0:x1]; d[src>0]=src[src>0]
    def art(s,x,y,rows,key):
        for j,r in enumerate(rows):
            for i,ch in enumerate(r):
                if ch in key and key[ch] is not None: s.px(x+i,y+j,key[ch])
    def outline(s,c=None,diag=False,sel=True):
        P=s.p; q=P.copy()
        for y in range(s.h):
            for x in range(s.w):
                if P[y,x]: continue
                nb=[(x,y+1),(x+1,y),(x-1,y),(x,y-1)]
                for (i,j) in nb:
                    if 0<=i<s.w and 0<=j<s.h and P[j,i]:
                        q[y,x]=c if c is not None else (OUT[P[j,i]] if sel else INK); break
        s.p=q
    # --- world space ---
    def left(s,flat,a,b,z):
        """Flat drawing (top-left origin) onto a wall facing down-left; z = world height of its top."""
        for i in range(flat.w):
            col=flat.p[:,i]; x=a+i-b; y0=(a+i+b)//2-z
            for j in np.nonzero(col)[0]: s.px(x,y0+j,col[j])
    def right(s,flat,a,b,z):
        """Onto a wall facing down-right, starting at the front corner (a,b)."""
        for i in range(flat.w):
            col=flat.p[:,i]; x=a-b+i; y0=(a+b-i-1)//2-z
            for j in np.nonzero(col)[0]: s.px(x,y0+j,col[j])
    def top(s,a,b,w,d,z,c):
        for x in range(a-b-d-1,a+w-b+1):
            for y in range((a+b)//2-z-1,(a+w+b+d)//2-z+1):
                A=(y+z)+.5+(x+.5)/2; B=(y+z)+.5-(x+.5)/2
                if a<=A<a+w and b<=B<b+d: s.px(x,y,c(A-a,B-b) if callable(c) else c)
    def box(s,a,b,z,w,d,h,ramp,lv=(4,3,1),edge=True):
        """lv = levels for (top, left wall, right wall). Edges get a light line, not an outline."""
        if d: 
            for i in range(w):
                y=(a+i+b+d)//2-z-h
                for j in range(h): s.px(a+i-b-d,y+j,C(ramp,lv[1]))
        for i in range(d):
            y=(a+w+b+d-i-1)//2-z-h
            for j in range(h): s.px(a+w-b-d+i,y+j,C(ramp,lv[2]))
        s.top(a,b,w,d,z+h,C(ramp,lv[0]))
        if edge:
            for i in range(w): s.px(a+i-b-d,(a+i+b+d)//2-z-h,C(ramp,lv[0]+1))
            for i in range(d): s.px(a+w-b-d+i,(a+w+b+d-i-1)//2-z-h,C(ramp,lv[1]+1))
    def crop(s):
        ys,xs=np.nonzero(s.p)
        if len(ys)==0: return s
        x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1
        o=Cv(x1-x0,y1-y0,s.ox-x0,s.oy-y0); o.p=s.p[y0:y1,x0:x1].copy(); return o
def P(x,y,z=0): return x-y,(x+y)//2-z
def save(cv,path,k=1,bg=None):
    from PIL import Image
    p=cv.p if hasattr(cv,'p') else cv
    lut=np.array(PAL,np.uint8); im=lut[p]
    if bg is not None: im[p==0]=bg
    im=np.dstack([im,np.where((p>0)|(bg is not None),255,0).astype(np.uint8)])
    Image.fromarray(im).resize((p.shape[1]*k,p.shape[0]*k),0).save(path)

FONT={k:v.split('/') for k,v in {
'A':'.#./#.#/###/#.#/#.#','B':'##./#.#/##./#.#/##.','C':'.##/#../#../#../.##','D':'##./#.#/#.#/#.#/##.','E':'###/#../##./#../###',
'F':'###/#../##./#../#..','G':'.##/#../#.#/#.#/.##','H':'#.#/#.#/###/#.#/#.#','I':'#/#/#/#/#','J':'..#/..#/..#/#.#/.#.','L':'#../#../#../#../###',
'M':'#...#/##.##/#.#.#/#...#/#...#','N':'#..#/##.#/#.##/#..#/#..#','O':'.#./#.#/#.#/#.#/.#.','P':'##./#.#/##./#../#..','Q':'.#./#.#/#.#/##./.##',
'R':'##./#.#/##./#.#/#.#','S':'.##/#../.#./..#/##.','T':'###/.#./.#./.#./.#.','U':'#.#/#.#/#.#/#.#/###','V':'#.#/#.#/#.#/#.#/.#.','X':'#.#/#.#/.#./#.#/#.#',
'Y':'#.#/#.#/.#./.#./.#.','Z':'###/..#/.#./#../###','K':'#.#/#.#/##./#.#/#.#','1':'.#/##/.#/.#/.#','2':'##./..#/.#./#../###','5':'###/#../##./..#/##.','3':'##./..#/.#./..#/##.','0':'.#./#.#/#.#/#.#/.#.','7':'###/..#/.#./.#./.#.',
'?':'##./..#/.#./.../.#.','Ñ':'###/.../##./#.#/#.#','6':'.##/#../###/#.#/###','8':'###/#.#/###/#.#/###','9':'###/#.#/###/..#/##.',' ':'../../../../..','$':'.##/##./.#./.##/##.','!':'#/#/#/./#','W':'#...#/#...#/#.#.#/##.##/#...#',"'":'#/#/././.','.':'././././#','4':'#.#/#.#/###/..#/..#'}.items()}
def text(cv,x,y,t,c,sh=None):
    for ch in t:
        g=FONT[ch]
        for j,r in enumerate(g):
            for i,k in enumerate(r):
                if k=='#':
                    if sh is not None: cv.px(x+i+1,y+j+1,sh)
        for j,r in enumerate(g):
            for i,k in enumerate(r):
                if k=='#': cv.px(x+i,y+j,c)
        x+=len(g[0])+1
    return x
def tw(t): return sum(len(FONT[c][0])+1 for c in t)-1
