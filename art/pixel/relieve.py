"""Big things you can walk around, or into: a height for every point of the ground, cut into one drawing per tile so
people pass in front, behind and inside. Also the buildings of Ciudad Universitaria (1952): the library, the rectory."""
from juego import *
from math import hypot
def relief(tiles,height,top,wall,tall,anchor=(0,0)):
    """tiles: [(x,y)]. height(x,y) in pixels, x and y in tiles. top(x,y,h) and wall(x,y,z) give colours. Frames are named by tile, counted from anchor (the tile the map names)."""
    out=[]; names=[]
    for x,y in tiles:
        cv=Cv(48,24+tall,24,12+tall)
        for X in range(-24,24):
            d=(X+.5)/24; n=int((2-2*abs(d))*24); cur=None
            for i in range(n,-1,-1):                                  # from the front edge to the back one
                t=abs(d)+i/24; u,v=(t+d)/2,(t-d)/2; h=height(x+u,y+v); yb=t*12-12
                if cur is None: cur=int(np.floor(yb))+1
                if h<.5: cur=min(cur,int(np.floor(yb))+1); continue
                yt=int(np.floor(yb-h))
                if yt>=cur: continue
                cv.px(X,yt,top(x+u,y+v,h))
                for q in range(yt+1,cur): cv.px(X,q,wall(x+u,y+v,yb-q) if q>yt+1 or cur-yt>3 else top(x+u,y+v,h))
                cur=yt
        out.append(cv); names.append("%d_%d"%(x-anchor[0],y-anchor[1]))
    return out,names
def rnd(a,b,s=0):
    n=(int(a)*374761393+int(b)*668265263+s*974711)&0xffffffff; n=((n^(n>>13))*1274126177)&0xffffffff; return ((n^(n>>16))&1023)/1023
def lava(a,b,l=2):
    """The rock the south of the city stands on: a volcano put it there, everybody built walls with it."""
    r=rnd(a*9,b*9); return C('road',l-1) if r<.2 else C('leaf',2) if r>.95 else C('road',l+(r>.72))
# --- the stadium -----------------------------------------------------------------------------------------------
IN,OUT_=(4.9,4.4),(8.4,8.2)
MURAL=["..........YY............","....RR...YggY.....BB....","...RrrR..YggY....BbbB...","....SS....YY......SS....","..WWSSWW.G..G..WWWSSWW..","..W.WW.WWGGGGWWW.WWW....","....WW...GggG....WWW....","...W..W..GggG...WW.WW...","..WW..WW.G..G..WW...WW.."]
MCOL=dict(Y=('gold',3),g=('gold',2),R=('red',2),r=('brick',1),B=('blue',3),b=('blue',2),S=('skin',2),W=('white',4),G=('leaf',3))
def estadio():
    """Estadio Olímpico Universitario: a crater with seats. Low at the ends, high at the sides, one stone picture outside."""
    ring=[(x,y) for y in range(-9,9) for x in range(-9,9) if ((x+.5)/OUT_[0])**2+((y+.5)/OUT_[1])**2<1 and ((x+.5)/IN[0])**2+((y+.5)/IN[1])**2>=1 and y not in(-1,0) and not(x in(-1,0) and y>0)]
    def where(x,y):
        i=hypot(x/IN[0],y/IN[1])-1; o=1-hypot(x/OUT_[0],y/OUT_[1]); return i/(i+o) if i>0 and o>0 else 0 if i<=0 else 1
    rim=lambda x,y:24+30*(y*y/(x*x+y*y+.01))
    def height(x,y):
        t=where(x,y); H=rim(x,y)
        if t<=0 or t>=1: return 0
        return 3+(H-3)*int(t/.74*13)/13 if t<.74 else H if t<.80 else H+3 if t<.84 else (H+3)*(1-(t-.84)/.16)**.8
    ang=lambda x,y:np.arctan2(y,x)*24/np.pi
    def top(x,y,h):
        t=where(x,y); k=int(t/.74*13); a=ang(x,y)
        if t>=.84:
            if h>rim(x,y): return C('stone',4)
            return berm(x,y,h)
        if t>=.80: return C('white',4) if int(a*8)%7 else C('lamp',1)
        if t>=.74: return C('walk',4)
        if t<.05: return C('white',4)
        if abs(a-round(a))<.09: return C('walk',5)                    # steps between the blocks of seats
        dark=x<0 and abs(x)>abs(y); r=rnd(a*26,k)
        if r<.27: return C(*[('gold',3),('blue',2),('gold',2),('white',4),('skin',3),('wood',1),('gold',3)][int(r*2600)%7])
        return C('stone',(4 if k%2 else 3)-dark)
    def berm(x,y,z):
        if y>0 and 1.15<abs(x)<4.4 and 6<z<34:                        # the stone picture, on both sides of the way in
            c=int((abs(x)-1.15)/3.25*24); r=8-int((z-6)/28*9); q=MURAL[max(0,min(8,r))][min(23,c)]
            return C(*MCOL[q]) if q!='.' else C('stone',3-(rnd(c,r)>.7))
        return lava(x*3,y*3+z*.13,3 if y>abs(x)*.6 else 2)
    def wall(x,y,z):
        t=where(x,y)
        if t<.80: return C('stone',2)
        if min(abs(y+1),abs(y-1))<.12 or y>0 and min(abs(x+1),abs(x-1))<.12: return C('stone',3 if z>4 else 2)   # the sides of the tunnels
        return berm(x,y,z)
    return relief(ring,height,top,wall,62,(-6,-4))
# --- the campus ------------------------------------------------------------------------------------------------
def sides(cv,H,paint,a=-W,b=-W,w=W,z=0):
    """Two walls of height H on a box whose near corner is (a+w, b+w)."""
    fs=[]
    for side in'lr': f=Face(w,H,side); paint(f,side); fs.append(f)
    cv.left(fs[0],a,b+w,z+H); cv.right(fs[1],a+w,b+w,z+H)
def biblioteca():
    """The Central Library: ten floors with no windows and four walls of coloured stone, about everything."""
    B_,T_=20,66; cv,a,b=base(B_+T_+16)
    def low(f,side):
        for y in range(B_):
            for x in range(W): f.px(x,y,f.c('road',2+(rnd(x//3,y//2,5)>.6)-(rnd(x//3,y//2,9)>.8)))
        f.h_(0,0,W,f.c('stone',5)); f.h_(0,1,W,f.c('stone',3))
        for q in range(4,W-8,10): f.rect(q,6,8,9,f.c('glass',1)); f.h_(q,6,8,f.c('glass',3)); f.v_(q+4,6,9,f.c('white',3))
    cv.top(a,b,W,W,B_,lambda i,j:C('walk',4) if (int(i)+int(j))%6 else C('walk',3)); sides(cv,B_,low)
    m=5; w=W-2*m
    def mosaic(f,side):
        s=1 if side=='r' else 0; c=(w-1)/2
        for y in range(T_):
            for x in range(w):
                r=rnd(x//2,y//2,3+s); col=('stone',4) if r<.5 else ('stone',3) if r<.78 else ('brick',3) if r<.9 else ('leaf',3)
                for cy,R in((17,8),(47,7)):                           # two great wheels on each side of an axis
                    for cx in(8.5,w-9.5):
                        d=hypot(x-cx,y-cy)
                        if d<R: col=[('gold',3),('red',2),('teal',3),('white',4),('teal',1)][min(4,int(d/R*5))] if (cy<30)!=bool(s) else [('red',2),('gold',3),('gold',2),('brick',1),('blue',3)][min(4,int(d/R*5))]
                if abs(x-c)<4: col=[('brick',2),('gold',3),('teal',2),('white',4),('leaf',2),('gold',2)][(y//5+int(abs(x-c)))%6]
                if 30<y<36: col=('blue',2) if (x+y)%5 else ('white',4)       # water runs across the middle
                if y in(0,1) or x in(0,w-1) or y==T_-1: col=('stone',5) if y<2 else ('stone',2)
                f.px(x,y,f.c(*col))
        for y in range(5,T_-2,6): f.px(w-3,y,f.c('ink',1))
    sides(cv,T_,mosaic,a+m,b+m,w,B_); cv.top(a+m,b+m,w,w,B_+T_,rooft('road',2)); cv.box(a+m+10,b+m+10,B_+T_,16,16,9,'brick',(3,2,1)); return cv
def rectoria():
    """The rectory: a tower of glass bands, and a mural that comes out of the wall to hand you the pencil."""
    B_,T_=26,70; cv,a,b=base(B_+T_+14)
    def low(f,side):
        for y in range(B_):
            for x in range(W): f.px(x,y,f.c('glass',2 if (x//5+y//6)%3 else 3) if 5<y<B_-3 else f.c('white',3))
        [f.v_(q,5,B_-7,f.c('white',2)) for q in range(0,W,7)]
        if side=='l':
            f.rect(4,2,W-9,18,f.c('stone',3))
            for q,(r,l) in enumerate([('red',2),('gold',3),('blue',2),('brick',2)]): f.line(6+q*3,18,18+q*6,6+q%2*3,f.c(r,l),3); f.rect(17+q*6,4+q%2*3,4,3,f.c('skin',2))
            f.rect(W-12,6,5,6,f.c('white',4)); f.h_(4,2,W-9,f.c('stone',5)); f.h_(4,19,W-9,f.c('ink',1))
    cv.top(a,b,W,W,B_,rooft('walk',4)); sides(cv,B_,low)
    m=6; w=W-2*m
    def tower(f,side):
        for y in range(T_):
            for x in range(w): f.px(x,y,f.c('white',3) if y%7 in(0,1) else f.c('glow',1+((x//4*7+y//7*5)%3)) if x%4 else f.c('white',1))
        s=9 if side=='l' else 0; f.rect(s,0,9,T_,f.c('gold',2)); [f.h_(s,y,9,f.c('gold',1)) for y in range(3,T_,4)]; f.h_(0,0,w,f.c('white',4))
    sides(cv,T_,tower,a+m,b+m,w,B_); cv.top(a+m,b+m,w,w,B_+T_,rooft('road',2)); cv.box(a+m+6,b+m+8,B_+T_,20,14,8,'white',(4,3,2)); antenna(cv,a+m+24,b+m+8,B_+T_); return cv
def facultad(k):
    """A faculty: a floor of columns to hide from the rain, two of windows, and somebody late for class."""
    H=[38,46][k]; cv,a,b=base(H+22); cv.top(a,b,W,W,H,rooft('walk',3)); parapet(cv,H+4,'white',3,'white')
    def paint(f,side):
        f.rect(0,0,W,H+4,f.c('white',3)); f.h_(0,0,W,f.c('white',4)); n=(H-16)//11
        for j in range(n):
            y=6+j*11; f.rect(0,y,W,7,f.c('glow',1)); [f.v_(q,y,7,f.c('white',2 if q%8 else 3)) for q in range(0,W,4)]; f.h_(0,y+7,W,f.c('white',2)); f.h_(0,y,W,f.c('glow',0))
        y=6+n*11; f.rect(0,y,W,H+4-y,INK); f.rect(0,y,W,2,f.c('white',2)); f.rect(3,y+3,W-6,H-y,f.c('ink',1))
        for q in range(2,W,9): f.rect(q,y,3,H+4-y,f.c('white',3)); f.v_(q+2,y,H+4-y,f.c('white',1))
        if (side=='l')==(k==0):                                       # a blind end wall, of rock or of coloured stone
            for yy in range(2,H+4):
                for x in range(W-13,W): f.px(x,yy,f.c('road',2+(rnd(x//3,yy//2,k)>.55)) if k==0 else f.c(*[('teal',2),('gold',3),('brick',2),('stone',4),('teal',3)][int(rnd(x//3,yy//4,2)*4.9)]))
    sides(cv,H+4,paint); (dish if k else tinaco)(cv,a+13,b+13,*((H,) if k else (H,8,5)))
    if k: vines(cv,P(0,b,H)[0]-14,P(0,b,H)[1]+6,12,14,k+5,'pink')
    return cv
def roca():
    """A lump of lava with an agave on top. It was here first."""
    cv=Cv(56,60,28,44); cv.blob(-5,-4,9,6,'road',0,3); cv.blob(6,-3,8,5,'road',0,3); cv.blob(1,-9,7,6,'road',1,4)
    for i,(dx,h) in enumerate(((-9,7),(-6,12),(-2,15),(2,15),(6,11),(9,6))): cv.line(1,-13,1+dx,-13-h,C('leaf',[2,3,4,4,3,2][i]),2); cv.px(1+dx,-14-h,C('gold',2))
    cv.outline(); return cv
def cancha(v):
    """A playing field, mowed in stripes. The lines are drawn by the board, where the field ends."""
    return tile(lambda a,b,*_:C('leaf',3) if (int(a//12))%2 else C('leaf',4) if rnd(a,b,v)<.06 else C('leaf',3) if rnd(a,b,v)<.5 else C('leaf',4))
def agua(v): return tile(lambda a,b,*_:C('wave',4) if rnd(a//3,b,v)>.93 else C('wave',int(rnd(a//5,b//2,v+7)*3.9)))
def linea(s):
    """A white line along one edge of a field tile. s as in curb: 0 +x, 1 +y, 2 -x, 3 -y."""
    return over(lambda a,b,*_:C('white',4) if [a>=20 and a<21.6,b>=20 and b<21.6,a>=2 and a<3.6,b>=2 and b<3.6][s] else 0)
def orilla(s):
    """The stone edge of a pool."""
    return over(lambda a,b,*_:(C('stone',5) if [a>=22.4,b>=22.4,a<1.6,b<1.6][s] else C('stone',3)) if [a>=20.6,b>=20.6,a<3.4,b<3.4][s] else 0)
def pista(v): return tile(lambda a,b,*_:C('brick',3) if b%6 else C('brick',4) if a%3 else C('brick',3))
def pitch():
    """What is painted on the stadium's grass: 8 by 6 tiles, a halfway line, a circle, two boxes, two goals."""
    A,B=192,144; cv=Cv(340,196,170,104); w=C('white',4)
    def dot(a,b): x,y=P(a-A/2,b-B/2,0); cv.px(round(x),round(y),w); cv.px(round(x)+1,round(y),w)
    def line(a0,b0,a1,b1): n=int(max(abs(a1-a0),abs(b1-b0))*2)+1; [dot(a0+(a1-a0)*i/n,b0+(b1-b0)*i/n) for i in range(n+1)]
    line(A/2,3,A/2,B-3); [dot(A/2+cos(k*pi/120)*24,B/2+sin(k*pi/120)*24) for k in range(240)]; [dot(A/2+i,B/2+j) for i in(0,1) for j in(0,1)]
    for e,s in((3,1),(A-3,-1)):
        for d,h in((34,42),(14,22)): line(e,B/2-h,e+s*d,B/2-h); line(e+s*d,B/2-h,e+s*d,B/2+h); line(e,B/2+h,e+s*d,B/2+h)
        for q in(-10,10): x,y=P(e-A/2,q,0); cv.v_(round(x),round(y)-13,14,w); cv.v_(round(x)+1,round(y)-13,14,C('white',2))
        x0,y0=P(e-A/2,-10,13); x1,y1=P(e-A/2,10,13); cv.line(round(x0),round(y0),round(x1),round(y1),w,2)
    return cv
def catalogue_cu():
    o={}; f,n=estadio(); o['prop_stadium']=(f,n,0,'pieces')
    for n,c in dict(biblioteca=biblioteca(),rectoria=rectoria(),facultad_0=facultad(0),facultad_1=facultad(1)).items(): o['prop_'+n]=([c],None,W)
    o['prop_roca']=([roca()],None,14)
    for v in range(4): o['terrain_field_%d'%v]=([cancha(v)],None,0); o['terrain_track_%d'%v]=([pista(v)],None,0); o['terrain_water_%d'%v]=([agua(v)],None,0); o['terrain_line_%d'%v]=([linea(v)],None,0); o['terrain_shore_%d'%v]=([orilla(v)],None,0)
    o['terrain_pitch']=([pitch()],None,0)
    return o
if __name__=='__main__':
    import sys
    from PIL import Image
    c=catalogue_cu(); big=Cv(1100,520,300,250)
    f,n=c['prop_stadium'][:2]
    for q,w_ in sorted(zip(f,n),key=lambda t:sum(map(int,t[1].split('_')))): x,y=map(int,w_.split('_')); big.blit(q,(x-y)*24,(x+y)*12)
    for i,k in enumerate(('biblioteca','rectoria','facultad_0','facultad_1','roca')): big.blit(c['prop_'+k][0][0],330+i*110,40)
    for i,k in enumerate(('field','water','line','shore')):
        for v in range(4): big.blit(c['terrain_%s_%d'%(k,v)][0][0],320+i*110+(v%2)*48,120+(v//2)*24)
    save(big,sys.argv[1],2,bg=(98,155,60))
