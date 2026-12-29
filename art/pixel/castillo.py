"""Chapultepec Castle on its hill, cut into one drawing per tile (see relieve.py), and what stands around it: the
monument at its foot, the lions at the gate, two museums, the boats on the lake and the towers of Reforma."""
from relieve import *
from functools import lru_cache
R_=(5.9,7.2); HILL=62; T=72                                               # the hill in tiles; its top; the terrace on it
# --- the hill --------------------------------------------------------------------------------------------------
@lru_cache(None)
def crown(i,j):
    """One tree of the wood on the slope: middle, size."""
    x,y=(i+.5+(rnd(i,j,3)-.5)*.5)*.62,(j+.5+(rnd(i,j,4)-.5)*.5)*.62; r=hypot(x/R_[0],y/R_[1]); a=np.arctan2(y,x)
    if r>.95 or r<.66 or abs(r-ramp(a))<.075 or box_(x,y,TERRACE,-.25): return None
    return x,y,.36+.14*rnd(i,j,5),int(rnd(i,j,6)*4)
def ramp(a):
    """The road that climbs: it leaves the front of the hill and goes once around the side people see."""
    t=(np.pi*.80-a)/(np.pi*1.05); return .97-.30*t if 0<=t<=1 else 9
def box_(x,y,b,m=0): return b[0]+m<x<b[1]-m and b[2]+m<y<b[3]-m
TERRACE=(-3.1,3.1,-3.8,3.7); COLLEGE=(-2.3,2.3,-3.5,-1.0); ALCAZAR=(-2.0,2.0,-.7,2.7); ROOM=(-1.15,1.15,.05,1.95); TOWER=(0,1.0,.50)
def part(x,y):
    d=hypot(x-TOWER[0],y-TOWER[1])
    if d<.24: return 'top',T+86
    if d<TOWER[2]: return 'tower',T+(76 if d>.40 else 73)
    for n,b,h in(('room',ROOM,40),('alcazar',ALCAZAR,26),('college',COLLEGE,19),('terrace',TERRACE,0)):
        if box_(x,y,b): return n,T+h+(3 if not box_(x,y,b,.1) else 0)
    return None,0
def tree_at(x,y):
    best=None; i0,j0=int(np.floor(x/.62)),int(np.floor(y/.62))
    for i in(i0-1,i0,i0+1):
        for j in(j0-1,j0,j0+1):
            c=crown(i,j)
            if c:
                d=hypot(x-c[0],y-c[1])/c[2]
                if d<1:
                    h=slope(c[0],c[1])+3+11*(1-d*d)**.5
                    if h>slope(x,y) and (best is None or h>best[0]): best=(h,(x-c[0])/c[2],(y-c[1])/c[2],c[3])
    return best
def slope(x,y):
    r=hypot(x/R_[0],y/R_[1]); return HILL if r<.6 else HILL*(1-((r-.6)/.4))**.8 if r<1 else 0
def height(x,y):
    n,h=part(x,y)
    if n: return h
    s=slope(x,y); t=tree_at(x,y) if s>0 else None; return t[0] if t else s
def ground(x,y):
    t=tree_at(x,y)
    if t:
        k=(-t[1]*.45-t[2]*.45)*1.1+(1-t[1]**2-t[2]**2)**.5*.9+(rnd(x*24,y*24,2)-.5)*.5
        if t[3]==3: return C('jaca',max(2,min(5,int(2+k*2.4))))
        return C('leaf',max(2,min(4,int(1.6+k*2))))
    r=hypot(x/R_[0],y/R_[1]); a=np.arctan2(y,x); w=abs(r-ramp(a))
    if w<.035: return C('walk',4 if rnd(x*7,y*7)<.8 else 3)
    if w<.047: return C('walk',2)
    return lava(x*3,y*3,3 if y>x else 2) if r>.6 and rnd(x*5,y*5,8)<.75 else C('leaf',2)
def castle_top(x,y,h):
    n,H=part(x,y)
    if not n: return ground(x,y)
    if n=='top': return C('gold',3)
    if h in(T+3,T+22,T+29,T+43,T+76): return C('white',4)                                                       # balustrades
    if n=='terrace': return (C('white',4) if (int(np.floor(x*4))+int(np.floor(y*4)))%2 else C('road',2)) if y>-.9 else C('walk',4)     # black and white marble
    if n=='alcazar': return C('leaf',3 if rnd(x*12,y*12)<.6 else 4) if box_(x,y,ALCAZAR,.32) and int(np.floor((x+y)*3))%4 else C('walk',4)        # the garden on the roof
    if n=='college': return C('brick',3) if int(np.floor(y*24))%5 else C('brick',2)
    return C('walk',4)
def castle_wall(x,y,z):
    n,H=part(x,y)
    t=None if n else tree_at(x,y)
    if t:                                                                                                       # the side of a tree: light above, dark where it meets the rock
        k=(t[0]-z)/17+(t[1]-t[2])*.16+(rnd(x*24,z,2)-.5)*.35; l=2 if k<.42 else 1
        return C('jaca',l) if t[3]==3 else C('leaf',l) if k<1.1 else C('ink',1)
    if not n: return lava(x*3,y*3+z*.13,3 if y>x else 2)
    q=z-T
    if n in('tower','top'):
        s=(x-y+1.0)/.70; l=4 if s<-.1 else 3 if s<.45 else 2                                                    # round: light from the left
        if n=='top': return C('white',l) if int(s*4)%2 else C('glow',2)
        if q>72: return C('white',4)
        if 61<q<70: return C('glow',2) if int(np.floor(s*3.4))%2 else C('white',l)
        if q in(59,60,71): return C('stone',5)
        return C('stone',l) if q%6 else C('stone',l-1)
    b=dict(room=ROOM,alcazar=ALCAZAR,college=COLLEGE,terrace=TERRACE)[n]; left=b[3]-y<b[1]-x; u=(x-b[0] if left else y-b[2])*24; d=0 if left else 1
    if n=='terrace':                                                                                            # the wall that holds the terrace up
        if q>=0: return C('white',4-d) if int(u)%3 else C('stone',2)
        if q==-1: return C('stone',5-d)
        if int(u)%18<3: return C('stone',4-d)
        return C('stone',(3 if rnd(u//5,z//3+(int(u)//18),4)<.75 else 2)-d)
    base,floors=dict(room=(26,1),alcazar=(0,2),college=(0,1))[n]; q-=base; top_=dict(room=14,alcazar=26,college=19)[n]; body='white' if n!='college' else 'stone'; L=(4 if n!='college' else 4)-d
    if q>=top_: return C('white',4-d) if int(u)%3 else C('stone',2)
    if q>=top_-2: return C('stone',5-d)
    f=q//13 if floors==2 else 0; q-=f*13; c=int(u)%9
    if floors==2 and q==0 and f: return C('stone',3-d)
    if 2<=c<=6 and 1<=q<=(10 if n!='college' else 13):
        arch=q>=(9 if n!='college' else 12) and c in(2,6)
        if not arch:
            if n=='alcazar' and f==0: return C('ink',1) if q<8 or c==4 else C('stone',1)                          # an open arcade below
            return C('glow',1 if q>4 else 2) if c!=4 else C('white',2)
    return C(body,L if body=='white' else L)
def castillo():
    tiles=[(x,y) for y in range(-8,8) for x in range(-6,6) if hypot((x+.5)/R_[0],(y+.5)/R_[1])<1]
    out,names=relief(tiles,height,castle_top,castle_wall,184)
    c=out[names.index('0_1')]; x,y=0,-12-(T+86)                                                               # the flag, in the tile the tower's middle is on
    c.rect(x,y-22,1,24,C('white',4))
    for i in range(18):
        w=round(sin(i/18*2*pi)*1.2)
        for j in range(10): c.px(x+1+i,y-21+j+w,[C('leaf',2),C('white',4),C('red',2)][i//6])
    c.rect(x+9,y-17,2,3,C('wood',2)); return out,names
# --- round things ----------------------------------------------------------------------------------------------
def drum(cv,cx,cy,r,h,side,top):
    """A cylinder whose foot is an ellipse around (cx,cy). side(u,z) with u from -1 to 1."""
    for X in range(-r,r):
        u=(X+.5)/r; f=round(cy+(1-u*u)**.5*r/2)
        for z in range(h): cv.px(cx+X,f-z,side(u,z))
    cv.ell(cx,cy-h,r,r/2,top)
def light(u,hi=4): return hi if u<-.15 else hi-1 if u<.5 else hi-2
def columna():
    """One of the six columns of the Altar a la Patria: marble, a wreath of black eagles, a flame."""
    cv=Cv(48,104,24,90); cv.ell(1,1,13,6,C('walk',1))
    drum(cv,0,0,11,4,lambda u,z:C('white',light(u)),C('white',4)); drum(cv,0,-4,8,6,lambda u,z:C('stone',light(u)),C('white',4))
    drum(cv,0,-9,6,48,lambda u,z:C('white',light(u)-(int((u+1)*5.9)%3==1 and u>-.6)),C('white',4))
    drum(cv,0,-56,8,5,lambda u,z:C('stone',light(u,5)),C('stone',5))
    for s in(-1,1): cv.poly([(s*2,-62),(s*10,-70),(s*9,-63),(s*3,-59)],C('ink',1)); cv.px(s*10,-70,C('road',3))
    cv.rect(-3,-68,6,8,C('ink',1)); cv.rect(-2,-70,3,3,C('road',2)); cv.px(-3,-69,C('gold',2)); cv.h_(-4,-61,8,C('gold',2))
    cv.blob(0,-74,4,5,'gold',1,4); cv.rect(-1,-76,2,4,C('lamp',1)); cv.outline(); return cv
def patria():
    """The country, standing, with one son who fights and one who does not get up."""
    cv,a,b=base(74); m=2; cv.box(a+m,b+m,0,40,40,4,'walk',(4,3,2)); cv.box(a+6,b+6,4,32,32,5,'white',(4,3,2)); cv.box(a+11,b+11,9,22,22,26,'stone',(5,4,3))
    x,y=P(a+22,b+22,35)
    for i in range(3): X,Y=P(a+15+i*6,b+33,28); cv.v_(X,Y,14,C('gold',2)); cv.v_(X+1,Y,14,C('gold',1))
    cv.poly([(x-7,y+2),(x+7,y+2),(x+5,y-14),(x-5,y-14)],C('white',3)); cv.rect(x-6,y-24,11,12,C('white',4))              # her
    for i in(-5,-2,1,4): cv.line(x+i,y-13,x+i+(i>0),y+1,C('white',2))
    cv.blob(x,y-29,4,5,'white',2,4); cv.rect(x-5,y-34,9,3,C('stone',4));
    cv.line(x-6,y-22,x-11,y-12,C('white',4),3); cv.line(x-11,y-12,x-13,y-3,C('white',3),2)
    cv.line(x+5,y-22,x+10,y-12,C('white',3),3); cv.rect(x+9,y-15,6,14,C('stone',4)); cv.blob(x+12,y-18,3,3,'stone',3,5); cv.v_(x+16,y-42,44,C('gold',2)); [cv.rect(x+17+i*4,y-41+i%2,4,10,C(*c)) for i,c in enumerate((('leaf',2),('white',4),('red',2)))]      # the one who fights
    cv.line(x-13,y+2,x-4,y-3,C('stone',4),4); cv.blob(x-13,y+1,3,3,'stone',3,5)
    cv.outline(); return cv
def leon():
    """A bronze lion at the gate. Everybody has a picture on it, nobody has permission."""
    cv=Cv(56,64,28,48); cv.box(-9,-9,0,18,18,13,'white',(4,3,2)); B='wood'; y=-13
    cv.blob(6,y-7,8,8,B,1,4); cv.rect(-7,y-14,8,14,C(B,3)); cv.rect(-7,y-14,2,14,C(B,4)); cv.rect(-2,y-9,3,9,C(B,2)); cv.rect(-8,y-2,5,3,C(B,4)); cv.rect(-2,y-1,5,3,C(B,3)); cv.rect(5,y,7,2,C(B,3))
    cv.blob(-4,y-19,10,10,B,0,1); [cv.blob(-4+cos(i*pi/5)*9,y-19+sin(i*pi/5)*9,3,3,B,0,2) for i in range(10)]; cv.blob(-10,y-26,2,2,B,2,4); cv.blob(1,y-26,2,2,B,2,3); cv.blob(-5,y-19,6,6,B,2,4); cv.rect(-9,y-21,2,2,INK); cv.rect(-4,y-21,2,2,INK); cv.rect(-8,y-18,5,4,C(B,4)); cv.rect(-7,y-18,3,2,INK); cv.h_(-7,y-14,3,C(B,0)); cv.line(12,y-3,15,y-9,C(B,2),2); cv.blob(15,y-11,2,2,B,0,2); cv.outline(); return cv
def estela():
    """The Stele of Light: panels of quartz as tall as an office. It was finished sixteen months after the party."""
    cv=Cv(56,170,28,152); H=136; cv.box(-11,-11,0,22,22,3,'walk',(4,3,2)); cv.box(-7,-4,3,14,8,H,'white',(4,3,1))
    for z in range(5,H,5):
        for i in range(1,13):
            if i!=6: x,y=P(-7+i,4,z+3); [cv.px(x,y-j,C('lamp',1 if (i+z)%7 else 0)) for j in range(4)]
        for i in range(1,7): x,y=P(7,4-i,z+3); [cv.px(x,y-j,C('lamp',0)) for j in range(4)]
    cv.outline(); return cv
def torre(k):
    """The towers of Reforma. From the 50th floor the traffic looks beautiful."""
    H=[150,128][k]; cv,a,b=base(H+30); m=5; w=W-2*m
    def paint(f,side):
        for y in range(H):
            for x in range(w):
                c=f.c('glow',1+(rnd(x//3,y//5,k)>.45)+(rnd(x//3,y//5,k)>.9)) if y%5 and x%3 else f.c('blue' if k==0 else 'teal',2)
                f.px(x,y,c)
        if k==0:
            for q in range(0,H,34): f.line(0,q,w-1,q+33,f.c('white',3),2); f.line(w-1,q,0,q+33,f.c('white',3),2)
        else:
            for q in range(-w,H,11): f.line(0,q,w-1,q+w,f.c('jaca',4)); f.line(w-1,q,0,q+w,f.c('jaca',4))
        f.rect(0,H-10,w,10,f.c('stone',4)); [f.rect(q,H-8,5,8,f.c('ink',1)) for q in range(3,w-4,8)]; f.h_(0,0,w,f.c('white',4))
    cv.box(a,b,0,W,W,3,'walk',(4,3,2)); sides(cv,H,paint,a+m,b+m,w,3); cv.top(a+m,b+m,w,w,H+3,rooft('road',2)); cv.box(a+m+7,b+m+7,H+3,20,20,10,'white',(3,2,1)); antenna(cv,a+m+24,b+m+10,H+13); return cv
def museo(k):
    """0: the Museum of Modern Art, round and made of dark glass. 1: the Tamayo, concrete steps that grew out of the lawn."""
    cv,a,b=base(60)
    if k==0:
        cv.top(a,b,W,W,0,C('walk',4)); drum(cv,0,-22,30,17,lambda u,z:C('white',light(u)) if z<2 or z>14 or int((np.arcsin(max(-1,min(1,u)))+2)*6)%2 and z%16 in(2,3) else C('white',light(u)-1) if abs((np.arcsin(max(-1,min(1,u)))*7)%1)<.14 else C('glow',1 if u<.3 else 0),C('white',4))
        cv.ell(0,-39,26,12,C('walk',4)); cv.ell(0,-39,14,7,C('walk',2)); cv.blob(0,-42,12,10,'glass',1,3); [cv.line(q,-51+abs(q)//2,q*2,-37,C('white',3)) for q in(-5,0,5)]
    else:
        cv.top(a,b,W,W,0,lambda i,j:C('leaf',3 if rnd(i,j)<.7 else 4))
        for x0,y0,w_,d_,h in((2,2,24,24,34),(22,4,18,20,24),(4,22,20,18,22),(20,20,18,18,14),(30,30,12,12,7)):
            cv.box(a+x0,b+y0,0,w_,d_,h,'walk',(5,4,2)); X,Y=P(a+x0,b+y0+d_,h)
            for z in range(4,h,5):
                for i in range(w_): x,y=P(a+x0+i,b+y0+d_,z); cv.px(x,y,C('walk',3))
                for i in range(d_): x,y=P(a+x0+w_,b+y0+i,z); cv.px(x-1,y,C('walk',1))
        x,y=P(a+42,b+38,0); cv.rect(x-3,y-9,5,8,C('glow',2)); x,y=P(a+14,b+40,14); cv.rect(x-4,y-5,9,5,C('glow',1))
    cv.outline(); return cv
def lancha(k):
    """Rowing on the lake. Thirty minutes a boat; somebody always wants to stand up."""
    cv=Cv(56,44,28,30); r=['red','gold','teal'][k]; cv.ell(1,2,18,6,C('wave',0)); cv.poly([(-18,-6),(16,-6),(11,3),(-12,3)],C(r,1)); cv.poly([(-18,-7),(17,-7),(13,-3),(-14,-3)],C(r,2)); cv.h_(-17,-7,34,C(r,3)); cv.poly([(-13,-6),(12,-6),(10,-4),(-11,-4)],C('wood',1))
    for x,s,h in((-6,'pink','ink'),(5,'blue','wood')): cv.rect(x-3,-13,6,8,C(s,2)); cv.rect(x-3,-13,2,8,C(s,3)); cv.blob(x,-17,4,4,'skin',2,4); cv.rect(x-4,-21,8,3,C(h,1)); cv.px(x-2,-17,INK); cv.px(x+1,-17,INK)
    cv.line(2,-9,20,1,C('wood',3)); cv.rect(18,0,4,2,C('wood',4)); cv.line(-2,-9,-20,1,C('wood',3)); cv.rect(-22,0,4,2,C('wood',4)); cv.outline(); return cv
def ahuehuete():
    """The old tree of the woods: five hundred years, a trunk like a house, a beard."""
    cv=Cv(84,100,42,84); cv.ell(2,1,20,8,C('leaf',1)); cv.poly([(-10,2),(10,2),(6,-26),(-6,-26)],C('wood',1)); [cv.line(q,1,q*.6,-26,C('wood',2 if q<2 else 0),2) for q in(-7,-3,1,5)]
    for x,y,r in((12,-34,17),(-14,-36,17),(0,-28,15),(3,-54,18),(-9,-52,14),(10,-46,14)): cv.blob(x,y,r,r*.72,'leaf',1,4)
    for i,x in enumerate(range(-28,29,4)): y=-28+int(abs(x)*-.12)+int(rnd(x,3)*6); cv.v_(x,y,4+int(rnd(x,7)*8),C('leaf',2 if i%2 else 3)); cv.v_(x+1,y-2,4,C('leaf',4 if x<0 else 3))
    for i in range(60): x,y=int((rnd(i,1)-.5)*54),-34-int(rnd(i,2)*28); cv.get(x,y) and cv.px(x,y,C('leaf',4 if x<4 else 2))
    cv.outline(); return cv
def catalogue_castle():
    f,n=castillo(); o={'prop_castillo':(f,n,0,'pieces')}
    for n,c in dict(patria=patria(),torre_0=torre(0),torre_1=torre(1),museo_0=museo(0),museo_1=museo(1)).items(): o['prop_'+n]=([c],None,W)
    for n,c,s in(('columna',columna(),12),('leon',leon(),14),('estela',estela(),14),('ahuehuete',ahuehuete(),18),*[('lancha_%d'%k,lancha(k),0) for k in range(3)]): o['prop_'+n]=([c],None,s)
    return o
if __name__=='__main__':
    import sys
    c=catalogue_castle(); big=Cv(1300,560,290,330)
    f,n=c['prop_castillo'][:2]
    for q,w_ in sorted(zip(f,n),key=lambda t:sum(map(int,t[1].split('_')))): x,y=map(int,w_.split('_')); big.blit(q,(x-y)*24,(x+y)*12)
    for i,k in enumerate(('patria','museo_0','museo_1','torre_0','torre_1')): big.blit(c['prop_'+k][0][0],360+i*125,-60)
    for i,k in enumerate(('columna','leon','estela','ahuehuete','lancha_0','lancha_1')): big.blit(c['prop_'+k][0][0],340+i*90,140)
    save(big,sys.argv[1],2,bg=(98,155,60))
