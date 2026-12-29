"""Five o'clock rain: what it leaves on the street and what everybody puts over their head."""
from vida import *
from math import sin,cos,pi
def puddle(shape,size,beat):
    """The sky, lying on the asphalt. size 0 to 2; a drop lands in it every other beat."""
    cv=Cv(48,28,24,14); k=(.45,.72,1)[size]
    L=[[(0,0,17,7),(9,3,9,4),(-10,-2,8,4)],[(-3,1,14,5.5),(8,-3,11,4.5)],[(2,0,12,6),(-10,3,8,3.6),(12,-3,7,3)]][shape]
    ins=lambda x,y,g=0:any(((x+.5-a*k)/(max(1,rx*k+g)))**2+((y+.5-b*k)/(max(1,ry*k+g/2)))**2<=1 for a,b,rx,ry in L)
    for y in range(-14,14):
        for x in range(-24,24):
            if not ins(x,y): continue
            rim=not ins(x,y-1); cv.px(x,y,C('road',0) if rim else C('glass',1) if (x+2*y)%13>3 or y<-1 else C('glass',2))
    for q,(x,y,n) in enumerate(((-7,-1,5),(4,2,6),(9,-2,3))[:size+1]): cv.h_(round(x*k),round(y*k),round(n*k)+1,C('glass',3) if q==0 else C('glass',2))
    if beat is not None:
        for q,(x,y) in enumerate(((-4,1),(7,-1),(1,3))[:size+1]):
            r=[0,2,4,6][(beat+q*2)%4]; x=round(x*k); y=round(y*k)
            if r==0: cv.px(x,y,C('white',4)); cv.px(x,y-2,C('white',4)); continue
            for i in range(24): u=x+r*cos(i*pi/12); v=y+r*.45*sin(i*pi/12); ins(round(u),round(v)) and cv.px(round(u),round(v),C('glass',3) if r<4 else C('glass',2))
    return cv
def splash(k):
    cv=Cv(12,10,6,7); c=C('white',4); d=C('blue',4)
    if k==0: cv.px(0,-1,c); cv.px(0,-2,d)
    elif k==1: [cv.px(x,y,c) for x,y in((-2,-2),(2,-2),(0,-3))]; cv.h_(-1,0,3,d)
    else: cv.px(-3,-1,d); cv.px(3,-1,d); cv.h_(-2,1,5,C('blue',3))
    return cv
def umbrella(ramp,k):
    """Held by whoever is under it: the pivot is the hand. 0 closed, 1 half way, 2 and 3 open, the wind moving it a little."""
    cv=Cv(34,44,17,36); c=lambda l:C(ramp,l); cv.v_(0,-21,22,C('wood',1)); cv.px(-1,0,C('wood',3)); cv.px(-1,1,C('wood',2))
    if k==0: [cv.h_(-n,-22+j,2*n+1,c(2 if n else 3)) for j,n in enumerate((0,1,1,1,2,2,1,1))]; cv.outline(); return cv
    R_,h=((6,9),(12,8),(12,8))[k-1]; lean=1 if k==3 else 0
    for x in range(-R_,R_+1):
        top=round(h*(1-(x/(R_+.6))**2)**.5); rib=(abs(x)*3//(R_+1)+(x<0))%2
        for y in range(top+1): cv.px(x+lean*(y>h//2),-15-y,c((3 if x<-R_*.2 else 2 if x<R_*.55 else 1)-rib*(x>=-R_*.2)*0-(rib and y<top-1)))
        if (x+R_)%4==0: cv.px(x,-14,c(1))
    cv.v_(lean,-15-h-2,2,C('white',4)); cv.outline(); return cv
def lona(k,ramp='blue'):
    """A tarp on two sticks and two knots, up before the third drop. 0 and 1 going up, 2 to 5 up and filling with water."""
    cv=Cv(80,80,40,62); up=(8,24,38,38,38,38)[k]; w,d=40,22; sag=(0,1,0,1,2,1)[k]
    pole=[(-w//2,-d//2),(w//2-1,-d//2),(-w//2,d//2),(w//2-1,d//2)]
    for a,b in pole[:2]: x,y=P(a,b); cv.v_(x,y-up,up+1,C('wood',2)); cv.v_(x+1,y-up,up+1,C('wood',1))
    for a in range(w):
        for t in range(d*2):
            b=t/2; z=up-round((2.2+sag)*sin(pi*a/w)*sin(pi*b/d))+(3 if b<1 else 0)*0; x,y=P(a-w//2,int(b)-d//2,z); l=2+(a<w*.4)-(a>w*.8)-(a%10==0); cv.px(x,y,C(ramp,l)); cv.px(x,y+1,C(ramp,l))
    for a in range(w): x,y=P(a-w//2,d//2-1,up); [cv.px(x,y+1+q,C(ramp,1 if a%5 else 0)) for q in range(3 if (a//3)%2 else 4)]
    for b in range(d): x,y=P(w//2-1,b-d//2,up); [cv.px(x+1,y+1+q,C(ramp,0)) for q in range(3)]
    for a,b in pole[2:]: x,y=P(a,b); cv.v_(x,y-up+4,up-3,C('wood',3)); cv.v_(x+1,y-up+4,up-3,C('wood',1))
    if k>1: x,y=P(w//2-1,d//2-1); q=(k-2)*6; cv.v_(x+3,y-up+5+q,3,C('blue',4)); cv.rect(x+2,y+1,4,1,C('blue',3) if k%2 else C('white',4))
    cv.outline(); return cv
def catalogue_rain():
    o={}
    for s in range(3): o['fx_puddle_%d'%s]=([puddle(s,z,b) for z in range(3) for b in(None,0,1,2,3)],['s%d_%s'%(z,'dry' if b is None else b) for z in range(3) for b in(None,0,1,2,3)],0)
    o['fx_splash']=([splash(k) for k in range(3)],['f%d'%k for k in range(3)],0)
    for n,r in dict(blue='blue',red='red',pink='pink',gold='gold').items(): o['fx_umbrella_'+n]=([umbrella(r,k) for k in range(4)],['f%d'%k for k in range(4)],0)
    o['fx_lona']=([lona(k) for k in range(6)],['f%d'%k for k in range(6)],0); return o
if __name__=='__main__':
    import sys
    from PIL import Image
    im=Image.new('RGBA',(700,330),(72,72,104,255)); x=y=0; h=0
    import juego
    for n,(cs,names,_) in catalogue_rain().items():
        a,(w,hh),_=juego.rgba(cs,0); p=Image.fromarray(a,'RGBA')
        if x+p.width>700: x=0; y+=h+4; h=0
        im.paste(p,(x,y),p); x+=p.width+6; h=max(h,p.height)
    im.resize((1400,660),0).save(sys.argv[1])
