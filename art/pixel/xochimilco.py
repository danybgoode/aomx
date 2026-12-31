"""Xochimilco: willows, moored boats, bridges and beds of flowers. python xochimilco.py X.png shows them."""
from vida import *
from castillo import C,Cv,INK,rnd
from juego import tile,over
import trajinera as T
from px import NAMES
def ahuejote(k=0):
    """The willow that holds the chinampas together: planted at the water's edge, thin as a candle, roots in the mud."""
    cv=Cv(44,104,22,92); cv.ell(1,1,11,5,C('leaf',1)); cv.poly([(-3,2),(3,2),(1,-30),(-1,-30)],C('wood',2)); cv.v_(-2,-24,25,C('wood',3)); [cv.line(0,0,q,4,C('wood',1)) for q in(-7,-4,5,8)]
    for i in range(9): y=-20-i*7; r=[6,8,9,10,10,9,8,6,4][i]; cv.blob([0,2,-2,2,-1,1,-1,1,0][i]+(k and (i%2)*2-1),y,r,7,'leaf',1,4)
    for i in range(70):
        y=-18-int(rnd(i,1,k)*62); x=int((rnd(i,2,k)-.5)*19)
        if cv.get(x,y): cv.v_(x,y,3+int(rnd(i,4)*3),C('leaf',4 if x<1 else 2))
    cv.outline(INK); return cv
def moored(k):
    """Off duty: no speakers, no wheels, the awning in the colour of whoever owns it. Its bow points down to the left."""
    cv=T.boat('SE',wheels=0,armed=False); p=cv.p[:,::-1].copy(); hue=dict(tela=['teal','gold','jaca'][k],red=['blue','teal','red'][k])
    for i,n in enumerate(NAMES):
        if n and n[0] in hue:
            for q in range(n[1],-1,-1):
                try: p[p==i]=C(hue[n[0]],q); break
                except Exception: pass
    out=Cv(cv.w,cv.h,cv.w-1-cv.ox,cv.oy); out.p=p; return out
def puente(v):
    """Planks across the short way: 0 for walking along x, 1 along y."""
    def f(a,b,*_):
        q,r=(a,b) if v==0 else (b,a)
        return C('wood',1) if q%5==0 else C('wood',3 if rnd(q//5,v,3)>.35 else 4) if r%23 else C('gold',2)
    return tile(f)
def baranda(s):
    """A rope along one edge of a bridge. s as in curb: 0 +x, 1 +y, 2 -x, 3 -y."""
    cv=Cv(60,44,30,32); from juego import P
    e=11; a,b=[((e,-12),(e,12)),((-12,e),(12,e)),((-12,-12),(-12,12)),((-12,-12),(12,-12))][s]
    for t in(0,.5,1):
        x,y=P(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t,0); cv.rect(round(x)-1,round(y)-8,2,9,C('wood',2)); cv.px(round(x)-1,round(y)-8,C('gold',4))
    x0,y0=P(*a,6); x1,y1=P(*b,6); cv.line(round(x0),round(y0),round(x1),round(y1),C(['pink','teal','teal','pink'][s],3)); return cv
def cama(v):
    """A chinampa: dark mud from the canal, and cempasúchil or poinsettias in rows."""
    hue=[('gold',3),('gold',4),('red',2),('pink',3)][v]
    def f(a,b,*_):
        r=b%8
        if r<2: return C('wood',0 if rnd(a,b)>.4 else 1)
        d=(a+(b//8)*3)%6; return C(*hue) if d in(1,2) and r in(3,4) else C(hue[0],max(1,hue[1]-1)) if d in(1,2,3) and r in(3,4,5) else C('leaf',1 if (a+b)%3==0 else 2)
    return tile(f)
def lirio(k):
    """Water lilies. They arrived as a gift, and now nobody can get a boat through."""
    cv=Cv(50,30,25,15)
    for i in range(11):
        t=i*2.4+k; r=(i/11)**.5; x,y=round(cos(t)*17*r),round(sin(t)*7*r); cv.ell(x,y,4.4,2.6,C('leaf',1)); cv.ell(x,y-1,4,2.2,C('leaf',3 if i%3 else 2)); cv.h_(x-1,y-2,3,C('leaf',4)); cv.px(x+2,y,C('leaf',1))
        if (i+k)%3==0: cv.rect(x-1,y-5,3,3,C('jaca',3)); cv.px(x,y-6,C('jaca',4)); cv.px(x,y-4,C('gold',4))
    return cv
def estela(k):
    """What a hull leaves on the water."""
    cv=Cv(84,44,42,22)
    for i,(rx,ry) in enumerate(((30+k*2,14+k),(36+k*2,17+k))):
        for q in range(150):
            a=q/150*2*pi
            if (q//(9 if i==0 else 6)+k)%3: cv.px(round(cos(a)*rx),round(sin(a)*ry),C('white',4) if i==0 else C('wave',4))
    return cv
def catalogue_canals():
    o={'prop_ahuejote':([ahuejote()],None,9)}
    for k in range(3): o['prop_trajinera_%d'%k]=([moored(k)],None,0)
    for v in range(4): o['terrain_chinampa_%d'%v]=([cama(v)],None,0); o['terrain_rail_%d'%v]=([baranda(v)],None,0)
    for v in range(2): o['prop_lirio_%d'%v]=([lirio(v)],None,0); o['terrain_bridge_%d'%v]=([puente(v)],None,0); o['prop_wake_%d'%v]=([estela(v)],None,0)
    return o
if __name__=='__main__':
    import sys
    c=catalogue_canals(); big=Cv(760,260,60,110)
    for i,n in enumerate(c): big.blit(c[n][0][0],(i%8)*90,(i//8)*70+(0 if i<8 else 20))
    save(big,sys.argv[1],2,bg=(98,155,60))
