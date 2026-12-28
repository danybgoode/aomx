from px import *
R=random.Random
class Face(Cv):
    def __init__(s,w,h,side): super().__init__(w,h); s.off=0 if side=='l' else -1; s.side=side
    def c(s,r,l):
        if r in('lamp','neon','glass','glow'): return C(r,l)
        return C(r,max(0,l+s.off))
def wall(f,ramp,l,y0=0,y1=None,seed=1,rough=.5):
    y1=f.h if y1 is None else y1; r=R(seed)
    f.rect(0,y0,f.w,y1-y0,f.c(ramp,l))
    for _ in range(int(f.w*(y1-y0)/95*rough)):         # worn paint: short clusters, never lone dots
        x=r.randrange(1,max(2,f.w-6)); y=r.randrange(y0+2,max(y0+3,y1-2)); w=r.choice([2,3,4,5])
        k=f.c(ramp,l+r.choice([-1,-1,1])); f.h_(x,y,w,k)
        if r.random()<.6: f.h_(x+1,y+1,max(1,w-2),k)
def cornice(f,y,ramp,l,k=1):
    f.h_(0,y,f.w,f.c(ramp,l+1)); f.rect(0,y+1,f.w,2,f.c(ramp,l)); f.h_(0,y+3,f.w,f.c(ramp,l-2))
    if k:
        for x in range(1,f.w,4): f.rect(x,y+4,2,1,f.c(ramp,l-1))
def under(f,y,n=2):                                      # cast shadow below any ledge
    for j in range(n):
        if y+j<f.h: f.p[y+j]=SHADE[f.p[y+j]]
HOME=R(20)
def glass(f,x,y,w,h,lit=.55):
    G='glow' if HOME.random()<lit else 'glass'
    f.rect(x,y,w,h,f.c(G,1)); f.h_(x,y,w,C(G,0)); f.v_(x,y,h,C(G,0))
    for i in range(min(w,h)):                             # one diagonal glint
        X=x+w-2-i//1; Y=y+2+i
        if x<X<x+w and Y<y+h-1: f.px(X,Y,C(G,2)); 
        if x<X-1 and Y<y+h-1 and w>5: f.px(X-1,Y,C(G,2))
    if w>3: f.px(x+w-2,y+2,C(G,3))
def window(f,x,y,w,h,frame='white',fl=3,door='teal',ped=True,sill=True):
    f.rect(x-2,y-2,w+4,h+2,f.c(frame,fl)); f.v_(x+w+1,y-2,h+2,f.c(frame,fl-1))
    if ped:
        f.h_(x-3,y-3,w+6,f.c(frame,fl+1)); f.h_(x-3,y-2,w+6,f.c(frame,fl-1)); f.rect(x+w//2-1,y-4,3,2,f.c(frame,fl+1))
    glass(f,x,y,w,h)
    f.v_(x+w//2,y,h,f.c(door,2)); f.h_(x,y+h//3,w,f.c(door,2)); f.v_(x+w-1,y,h,f.c(door,1))
    if sill: f.h_(x-3,y+h,w+6,f.c(frame,fl+1)); f.h_(x-2,y+h+1,w+4,f.c(frame,fl-2))
def door(f,x,y,w,h,ramp='teal',arch=False,frame='white'):
    f.rect(x-2,y-2,w+4,h+2,f.c(frame,3)); f.h_(x-3,y-3,w+6,f.c(frame,4))
    f.rect(x,y,w,h,f.c(ramp,1)); f.h_(x,y,w,INK); f.v_(x,y,h,INK)
    f.v_(x+w//2,y+1,h-1,f.c(ramp,0))
    for q in (x+2,x+w//2+2):
        f.rect(q,y+3,max(1,w//2-3),h//3,f.c(ramp,2)); f.rect(q,y+5+h//3,max(1,w//2-3),h//3,f.c(ramp,2))
        f.h_(q,y+3,max(1,w//2-3),f.c(ramp,3))
    f.px(x+w//2+1,y+h//2+1,f.c('gold',3))
def shutter(f,x,y,w,h,ramp='white',l=2,tag=None):
    f.rect(x,y,w,h,f.c(ramp,l))
    for j in range(0,h,3): f.h_(x,y+j,w,f.c(ramp,l-1))
    f.h_(x,y,w,INK); f.v_(x,y,h,f.c(ramp,l-2))
    if tag:
        for i in range(w-6):
            yy=y+h//2+round(3*np.sin(i*.9)); f.px(x+3+i,yy,f.c(tag,2)); f.px(x+3+i,yy+1,f.c(tag,1))
def sign(f,x,y,w,h,t,bg,fg,bl=2,fll=3,sh=0):
    f.rect(x,y,w,h,f.c(*((bg,bl)))); f.h_(x,y,w,f.c(bg,bl+1)); f.h_(x,y+h-1,w,f.c(bg,bl-1))
    text(f,x+(w-tw(t))//2,y+(h-5)//2,t,f.c(fg,fll),f.c(bg,sh))
def talavera(f,x,y,w,h):
    for j in range(h):
        for i in range(w):
            u,v=i%6,j%6; k=f.c('white',4)
            if (u,v) in((2,2),(3,2),(2,3),(3,3)): k=f.c('gold',3)
            elif (u in(2,3) and v in(1,4)) or (v in(2,3) and u in(1,4)): k=f.c('blue',2)
            elif u==v or u==5-v: k=f.c('blue',1 if u in(0,5) else 2)
            f.px(x+i,y+j,k)
# --- things that stick out of walls (world space) -----------------------------------------------
def awning(cv,side,a,b,u,w,z,out=9,drop=6,r1='red',r2='white',stripe=4):
    """Striped cloth, folded down from the wall. The lip is scalloped."""
    for i in range(w):
        band=(i//stripe)%2; r,l=(r1,2) if band else (r2,4)
        if side=='r': l-=1 if r==r1 else 1
        for t in range(out+1):
            zz=z-round(drop*t/out)
            if side=='l': x,y=P(a+u+i,b+t,zz)
            else: x,y=P(a+t,b-u-i-1,zz)
            for q in (0,1): cv.px(x,y+q,C(r,l+(1 if t<2 else 0)))
        n=3 if (i%stripe) in range(1,stripe-1) else 2
        zz=z-drop
        x,y=P(a+u+i,b+out,zz) if side=='l' else P(a+out,b-u-i-1,zz)
        for q in range(n): cv.px(x,y+1+q,C(r,l-1))
def balcony(cv,side,a,b,u,w,z,out=5,rail=8,plants=None,seed=1):
    r=R(seed)
    if side=='l': cv.box(a+u,b,z-2,w,out,2,'white',(3,3,1),False)
    else: cv.box(a,b-u-w,z-2,out,w,2,'white',(3,3,1),False)
    def at(i,t,zz): return P(a+u+i,b+t,zz) if side=='l' else P(a+t,b-u-i-1,zz)
    if plants:
        for i in range(1,w-1):
            hh=r.choice([2,3,4,3])
            for q in range(hh):
                x,y=at(i,out-1,z+q+1); cv.px(x,y,C('leaf',1+(q>0)+(q==hh-1)))
            if r.random()<.45: x,y=at(i,out-1,z+hh); cv.px(x,y,C(plants,2)); cv.px(x+1,y,C(plants,3)); cv.px(x,y+1,C(plants,1))
    for i in range(w):
        x,y=at(i,out,z+rail); cv.px(x,y,C('ink',0))
        if i%2==0 or i in(0,w-1):
            for q in range(1,rail): cv.px(x,y+q,C('ink',1) if q!=rail//2 else INK)
        else: cv.px(x,y+rail//2+(i//2)%2,C('ink',1))
def vines(cv,x0,y0,w,ln,seed,flower=None,slope=.5):
    """Hanging bougainvillea: strands of leaf clusters."""
    r=R(seed)
    for i in range(w):
        n=int(ln*(.35+.65*abs(np.sin(i*.37+seed)))*(.6+.4*r.random()))
        for q in range(n):
            t=q/max(1,n); l=2 if (i+q)%4<2 else 1
            if t<.25: l+=1
            c=C('leaf',l)
            if flower and (i*7+q*5+seed)%11<4 and t>.12: c=C(flower,2 if (i+q)%3 else 3)
            if flower and (i*7+q*5+seed)%11==4 : c=C(flower,1)
            cv.px(x0+i,y0+q+int(i*slope),c)
def tinaco(cv,a,b,z,h=13,r=6):
    x,y=P(a,b,z)
    for q in (-4,3): cv.v_(x+q,y-3,4,C('ink',0))
    y-=3
    for i in range(-r,r+1):
        e=round((1-(i/(r+.5))**2)**.5*r/2); l=2 if -4<=i<=-2 else (1 if i<2 else 0)
        for q in range(-h,e+1): cv.px(x+i,y+q,C('road',l+0))
        for q in range(-h-e,-h+e+1): cv.px(x+i,y+q,C('road',3 if i<1 else 2))
    for q in (-3,-7): 
        for i in range(-r,r+1): cv.px(x+i,y+q+round((1-(i/(r+.5))**2)**.5*r/2),C('road',0) if i>-4 else C('road',1))
    cv.rect(x-2,y-h-3,4,2,C('road',2)); cv.h_(x-2,y-h-4,4,C('road',4))
def gas(cv,a,b,z):
    x,y=P(a,b,z)
    for i in range(-3,4): cv.v_(x+i,y-9+(abs(i)==3),10-(abs(i)==3),C('white',3 if i<-1 else 2 if i<2 else 1))
    cv.rect(x-1,y-12,3,2,C('red',2)); cv.px(x-1,y-12,C('red',3))
def antenna(cv,a,b,z):
    x,y=P(a,b,z); cv.v_(x,y-15,16,C('road',1))
    for q,w in((-15,4),(-12,5),(-9,3)): cv.line(x-w,y+q+w//2,x+w,y+q-w//2,C('road',3))
def dish(cv,a,b,z):
    x,y=P(a,b,z); cv.v_(x,y-5,6,C('road',1)); cv.blob(x-1,y-9,5,5,'white',1,4); cv.line(x-1,y-9,x-5,y-12,C('ink',0)); cv.px(x-5,y-12,C('red',2))
def ac(cv,a,b,z):
    cv.box(a,b,z,9,7,7,'white',(4,3,2)); x,y=P(a+4,b+7,z+3); cv.ell(x+.5,y+.5,2.5,2.5,C('road',1)); cv.px(x,y,C('road',3))
def pot(cv,x,y,fl=None,seed=1,s=1):
    cv.rect(x-3,y-4,7,5,C('brick',2)); cv.h_(x-4,y-5,9,C('brick',3)); cv.v_(x+2,y-4,5,C('brick',1)); cv.v_(x+3,y-4,4,C('brick',1))
    leaves(cv,[(x,y-10,6*s,6*s)],'leaf',seed,flower=fl)
# --- foliage ------------------------------------------------------------------------------------
LEAF=[[(0,0),(1,0),(0,1)],[(0,0),(1,0),(1,1)],[(0,0),(-1,0),(0,1)],[(0,0),(1,0),(2,0),(1,1)]]
def leaves(cv,clumps,ramp,seed,flower=None,hi=5,lo=0,dens=1.0,sway=None):
    """Clumps of leaf stamps: dark mass first, then light only where the sun lands. Two lights are
    added up: the whole crown's and each clump's own, so the tree reads as one volume."""
    n=min(hi,len(IDX[ramp])-1)
    gx=sum(c[0] for c in clumps)/len(clumps); gy=sum(c[1] for c in clumps)/len(clumps)
    grx=max(abs(c[0]-gx)+c[2] for c in clumps); gry=max(abs(c[1]-gy)+c[3] for c in clumps)
    big=len(clumps)>1
    for k,(cx,cy,rx,ry) in enumerate(sorted(clumps,key=lambda c:-c[1]*.2+c[0]*.1 if False else c[1])):
        dx=sway[k%len(sway)] if sway else 0; X=cx+dx; rr=R(seed*31+k)
        g=-((cy-gy)/gry*.8+(cx-gx)/grx*.55) if big else 0
        for i in range(int((rx+ry)*2.2)):
            t=rr.random()*6.283; x=X+np.cos(t)*rx*.97; y=cy+np.sin(t)*ry*.97
            for q in rr.choice(LEAF): cv.px(x+q[0],y+q[1],C(ramp,lo+(1 if g*.6-np.sin(t)*.7>.25 else 0)))
        cv.ell(X,cy,rx*.95,ry*.95,lambda x,y:C(ramp,lo+(2 if g*.7-((y-cy)/ry*.8+(x-X)/rx*.4)>.35 else 1 if g*.7-((y-cy)/ry*.8+(x-X)/rx*.4)>-.42 else 0)))
        pts=[]
        for i in range(int(rx*ry*.95*dens)):
            t=rr.random()*6.283; q=rr.random()**.5*.92; u,v=np.cos(t)*q,np.sin(t)*q
            pts.append((-(v*.8+u*.45)+g*.75+(rr.random()-.5)*.22,u,v))
        pts.sort()
        for k2,u,v in pts:
            l=lo+(k2>-.75)+(k2>-.28)+(k2>.16)+(k2>.62)+(k2>1.05)
            c=C(ramp,min(n,l))
            if flower and rr.random()<.22: c=C(flower,2+(k2>.2))
            for q in rr.choice(LEAF): cv.px(X+u*rx+q[0],cy+v*ry+q[1],c)
def tree(kind='jaca',seed=1,s=1.0,frames=6):
    """Returns sway frames: each clump leans by whole pixels, out of phase with its neighbours."""
    r=R(seed); H=int(34*s); cl=[]
    n=int(9*s)+2
    for i in range(n):
        t=i/n*6.283+r.random()*.5; q=.62+.25*r.random()
        cl.append((np.cos(t)*27*s*q,-H-11*s+np.sin(t)*13*s*q,(8+r.random()*3)*s,(6+r.random()*2)*s))
    cl+=[(-7*s,-H-20*s,11*s,8*s),(6*s,-H-17*s,10*s,7*s),(0,-H-9*s,13*s,8*s),(-14*s,-H-9*s,9*s,6*s),(13*s,-H-6*s,9*s,6*s)]
    out=[]
    for f in range(frames):
        cv=Cv(int(74*s)+8,int(84*s)+8,int(37*s)+4,int(80*s)+4)
        w=lambda x0,y0,x1,y1,t:[cv.line(x0+i,y0,x1+(i*.6),y1,C('wood',2 if i==0 else 1 if i<t-1 else 0)) for i in range(t)]
        w(-2,0,-1,-H*.55,max(3,int(4*s))); w(-1,-H*.5,-11*s,-H-4*s,3); w(0,-H*.5,10*s,-H-3*s,3); w(0,-H*.5,0,-H-8*s,3)
        cv.h_(-4,0,8,C('wood',0)); cv.px(-4,-1,C('wood',1)); cv.px(3,-1,C('wood',0))
        sw=[round(np.sin(f/frames*6.283+k*1.7)*.75) for k in range(len(cl))]
        leaves(cv,cl,'jaca' if kind=='jaca' else 'leaf',seed,hi=5 if kind=='jaca' else 4,sway=sw,dens=1.0)
        if kind=='jaca':
            for k in range(int(8*s)):                      # a few green leaves survive in March
                rr=R(seed*9+k); x,y=(rr.random()-.5)*34*s,-H-10*s+(rr.random()-.3)*16*s
                if cv.get(x,y): cv.px(x,y,C('leaf',2)); cv.px(x+1,y,C('leaf',3)); cv.px(x+1,y+1,C('leaf',1))
        out.append(cv)
    return out
def palm(seed=1,h=44,frames=6):
    out=[]
    for f in range(frames):
        cv=Cv(70,90,35,84)
        for q in range(h):
            x=round(np.sin(q/h*1.2)*3); cv.rect(x-2,-q,4,1,C('wood',2 if q%4 else 1)); cv.px(x+1,-q,C('wood',1 if q%4 else 0)); cv.px(x-2,-q,C('wood',3 if q%4 else 2))
        cx,cy=3,-h
        for k,(dx,dy) in enumerate([(-24,8),(24,9),(-20,-6),(20,-5),(-12,16),(13,17),(-9,-14),(9,-14),(0,18)]):
            sw=round(np.sin(f/frames*6.283+k)*1)
            for i in range(26):
                t=i/25; x=cx+(dx+sw)*t; y=cy+dy*t-14*t*(1-t)+t*t*5
                l=3 if dy<0 else 2
                cv.px(x,y,C('leaf',l)); cv.px(x,y+1,C('leaf',l-1))
                if i%2: 
                    ln=round(5*np.sin(t*3)+1)
                    for q in range(ln): cv.px(x+(1 if dx>0 else -1)*q*.4,y+1+q,C('leaf',l-1 if q<ln-1 else max(0,l-2)))
        cv.blob(3,-h+1,3,3,'gold',0,2); out.append(cv)
    return out
