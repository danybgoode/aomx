"""What each club makes of the same five buildings. The shape says what a building is; the walls, the sign and the roof say whose.
Regios: concrete, steel and a grill. Poblanos: brick and painted tile. Oaxaquenos: purple walls, stone frets, paper banners.
Veracruzanos: lime wash, sea green, palms. The flag still says which side it is on."""
from vida import *
from math import sin,cos,pi
W=44
J=None                                                              # juego.py, for the beat a building is on
t_=lambda:J.T
wave=lambda o=0:sin(2*pi*((t_() or 0)/6)+o)
# --- walls ---------------------------------------------------------------------------------------
def concrete(f):
    for y in range(8,f.h,13): f.h_(0,y,f.w,f.c('white',1))
    for x in range(14,f.w,15): f.v_(x,0,f.h,f.c('white',1))
    for y in range(4,f.h,13):
        for x in(3,11,18,26,33,41): f.px(x,y,f.c('white',0)); f.px(x,y+5,f.c('white',0))
def bricks(f):
    for y in range(0,f.h,3):
        f.h_(0,y,f.w,f.c('brick',2)); [f.v_(x,y,3,f.c('brick',2)) for x in range((y//3)%2*3,f.w,6)]
    for y in range(4,f.h-6,14):                                     # one painted tile here and there, set on its corner
        for x in range(4 if y%28<14 else 14,f.w-3,20): tile_(f,x,y)
def tile_(f,x,y):
    for j in range(-3,4):
        for i in range(-3+abs(j),4-abs(j)): f.px(x+i,y+j,f.c('gold',3) if not(i or j) else f.c('white',4) if abs(i)+abs(j)<3 else f.c('blue',2))
def frets(f):
    """The stepped spiral of Mitla, as a band."""
    M=['######..','#.......','#.####..','#.#..#..','#.##.#..','#....#..','######.#']
    for y in(f.h//2-3,):
        f.rect(0,y-1,f.w,9,f.c('stone',4)); f.h_(0,y-2,f.w,f.c('stone',5)); f.h_(0,y+8,f.w,f.c('stone',2))
        for x in range(f.w):
            for j,row in enumerate(M):
                if row[x%8]=='#': f.px(x,y+j,f.c('stone',1))
def quoins(f):
    """Cut stone up both corners, long and short."""
    for y in range(4,f.h,6):
        n=9 if (y//6)%2 else 5
        for x,w in((0,n),(f.w-n,n)): f.rect(x,y,w,5,f.c('stone',4)); f.h_(x,y,w,f.c('stone',5)); f.h_(x,y+5,w,f.c('stone',2))
def lime(f):
    for x in(0,1,f.w-2,f.w-1): f.v_(x,0,f.h,f.c('teal',3 if x in(0,f.w-2) else 2))
    f.rect(0,f.h//2-1,f.w,3,f.c('teal',2)); f.h_(0,f.h//2-1,f.w,f.c('teal',3))
# --- things --------------------------------------------------------------------------------------
def grill(cv,a,b,z):
    """Lit since Friday."""
    x,y=P(a,b,z); [cv.v_(x+q,y-7,8,C('ink',1)) for q in(-6,5)]
    for i in range(-8,9): e=round((1-(i/8.5)**2)**.5*4); cv.v_(x+i,y-11-e//2,5+e,C('road',1 if i>2 else 2 if i>-4 else 3))
    cv.ell(x,y-12,8,3.4,C('ink',0)); 
    for k,(i,j) in enumerate(((-5,-12),(-1,-13),(3,-12),(0,-11),(6,-12))): cv.rect(x+i-1,y+j,3,2,C('brick',2 if k%2 else 3)); cv.px(x+i-1,y+j,C('red',2))
    if t_() is not None:
        for k in range(3): cv.px(x-4+k*4,y-11,C('lamp',(t_()+k)%2))
        for k in range(5): q=(k+t_()/6)/5; r=1.2+2.6*q; cv.blob(x+round(2*sin(q*6+k%2)+4*q),y-16-round(q*20),r,r*.8,'white',1,3) if q<.92 else None
def coil(cv,a,b,z):
    x,y=P(a,b,z); cv.ell(x+3,y-6,6,6.5,C('road',2)); cv.ell(x,y-6,6,6.5,C('road',4)); cv.ell(x,y-6,4.6,5,C('white',2)); cv.ell(x,y-6,3.2,3.6,C('road',3)); cv.ell(x,y-6,1.8,2.2,INK); cv.px(x-3,y-10,C('white',4))
def dome(cv,a,b,z,r=9):
    x,y=P(a,b,z); cv.box(a-r+2,b-r+2,z,2*r-4,2*r-4,5,'white',(4,4,2)); y-=5
    for j in range(-r,3):
        n=r if j>=0 else round((1-((j+.5)/r)**2)**.5*r)
        for i in range(-n,n+1):
            q=int((i/(n+.5)*3)+3)+(j+r)//3; c=('white',4) if q%2 else ('blue',2); cv.px(x+i,y+j,C(c[0],c[1]-(i>n*.45)-(i>n*.8)))
    cv.h_(x-r,y+3,2*r+1,C('gold',2)); cv.v_(x,y-r-5,6,C('gold',3)); cv.rect(x-1,y-r-4,3,1,C('gold',4))
def vase(cv,a,b,z,k=0):
    x,y=P(a,b,z); cv.ell(x+.5,y-5,5,5.4,C('white',4)); cv.v_(x+4,y-8,6,C('white',2)); cv.rect(x-2,y-13,5,4,C('white',3)); cv.h_(x-3,y-13,7,C('blue',2)); cv.h_(x-3,y-9,7,C('blue',2)); cv.h_(x-4,y-5,9,C('blue',2)); [cv.px(x+q,y-6+(q%2)*2,C('gold',3)) for q in(-3,-1,1,3)]; cv.h_(x-2,y,5,C('blue',1))
def banners(cv,a0,b0,a1,b1,z,k=0):
    """Cut paper on a string."""
    x0,y0=P(a0,b0,z); x1,y1=P(a1,b1,z); n=abs(x1-x0); L=[('pink',2),('gold',3),('teal',2),('red',2),('white',4)]
    for i in range(n+1):
        t=i/n; x=x0+(x1-x0)*t; y=y0+(y1-y0)*t+3*sin(pi*t); cv.px(x,y,C('white',2)); q=i%8
        if q<7:
            c,l=L[(i//8+k)%5]; d=0 if t_() is None else wave(i//8*1.3)
            for j in range(7+(q%2==0)):
                if (q,j) in((3,2),(2,3),(4,3),(3,4),(1,5),(5,5)): continue
                cv.px(x+round(d*j/7),y+1+j,C(c,l-(q>4)))
def still(cv,a,b,z):
    """Copper, a clay belly and a drip."""
    x,y=P(a,b,z); cv.rect(x-6,y-6,13,7,C('brick',1)); cv.rect(x-6,y-6,8,7,C('brick',2)); cv.rect(x-3,y-4,5,5,INK); cv.rect(x-2,y-2,3,3,C('lamp',0) if t_() is None or t_()%2 else C('gold',2))
    cv.blob(x,y-12,8,7,'gold',0,3); cv.rect(x-2,y-22,5,6,C('gold',1)); cv.v_(x-2,y-22,6,C('gold',3)); cv.line(x+2,y-22,x+12,y-14,C('gold',2),2); cv.rect(x+11,y-13,3,6,C('gold',1)); cv.rect(x+9,y-5,7,6,C('white',3)); cv.h_(x+9,y-5,7,C('white',4))
    if t_() is not None: cv.px(x+12,y-7+t_()%3,C('blue',4))
def agave(cv,a,b,z,s=1):
    x,y=P(a,b,z)
    for i,(dx,h) in enumerate(((-9,6),(9,6),(-7,11),(7,11),(-3,14),(3,14),(0,15))):
        for q in range(h+1): t=q/h; cv.rect(x+dx*t*s-(1 if t<.6 else 0),y-q*s,3 if t<.6 else 1,1,C('teal',2 if dx<=0 else 1)); cv.px(x+dx*t*s-1,y-q*s,C('teal',3))
def rug(cv,a0,a1,b,z,pal,h=17):
    for i in range(a1-a0):
        for j in range(h):
            x,y=P(a0+i,b,z); d=0 if t_() is None else round(wave(i*.15)*j/14)
            u=abs(i-(a1-a0)//2); v=abs(j-h//2); k=pal[((u+v)//2)%len(pal)] if 1<i<a1-a0-2 else pal[0]
            cv.px(x+d,y+j,C(*k)) if j<h-1 or i%2 else None
def palma(cv,a,b,z,h=24):
    p=palm(3,h)[(t_() or 0)%6]; x,y=P(a,b,z); cv.blit(p,x,y)
def hammock(cv,a0,b0,a1,b1,z):
    x0,y0=P(a0,b0,z); x1,y1=P(a1,b1,z)
    for x,y in((x0,y0),(x1,y1)): cv.v_(x,y-14,15,C('wood',1)); cv.v_(x-1,y-14,15,C('wood',3))
    n=x1-x0; d=0 if t_() is None else round(wave()*1.4)
    for i in range(n+1):
        t=i/n; s=sin(pi*t); x=x0+i; y=y0-13+(y1-y0)*t+8*s
        for j in range(round(5*s)+1): cv.px(x+round(d*s),y-j+1,C(['gold','white'][i//4%2],3-(j>3)))
    m=(x0+x1)//2+d; y=(y0+y1)//2; cv.ell(m-6,y-10,2.4,2.4,C('skin',2)); cv.rect(m-4,y-9,9,3,C('white',4)); cv.h_(m-8,y-12,5,C('gold',4))
def sack(cv,a,b,z):
    x,y=P(a,b,z); cv.blob(x,y-5,6,6,'wood',2,4); cv.rect(x-2,y-13,4,3,C('wood',3)); cv.h_(x-3,y-10,6,C('red',2)); cv.h_(x-3,y-5,6,C('wood',1)); cv.h_(x-2,y-3,4,C('wood',1))
def bulbs(cv,a0,b0,a1,b1,z):
    x0,y0=P(a0,b0,z); x1,y1=P(a1,b1,z); n=abs(x1-x0)
    for i in range(n+1):
        t=i/n; x=x0+(x1-x0)*t; y=y0+(y1-y0)*t+4*sin(pi*t); cv.px(x,y,INK)
        if i%5==2: cv.rect(x,y+1,2,2,C('lamp',1 if t_() is None or (i//5+t_())%3 else 0))
# --- who keeps what where ------------------------------------------------------------------------
a=b=-W
def on(kind):
    def f(fn): DRESS[kind]=fn; return fn
    return f
DRESS={}
@on(('regios','home'))
def _(cv,H): cv.box(a+30,b+26,H-4,6,6,20,'brick',(3,2,1)); x,y=P(a+33,b+29,H+16); cv.ell(x,y,3,1.6,INK); dish(cv,a+8,b+30,H-4); J.T is not None and [cv.blob(x+round(3*q),y-3-round(16*q),1+2.4*q,1+2*q,'white',1,3) for q in((k+J.T/6)/3 for k in range(3)) if q<.9]
@on(('regios','barracks'))
def _(cv,H): grill(cv,a+24,b+26,H-4)
@on(('regios','depot'))
def _(cv,H): coil(cv,8,4,0); coil(cv,-2,9,0)
@on(('regios','housing'))
def _(cv,H): ac(cv,a+5,b+30,H-3); ac(cv,a+28,b+20,H+16)
@on(('regios','registry'))
def _(cv,H):
    for q in(8,16): x,y=P(a+36,b+q-2,H); cv.v_(x,y-24,25,C('road',3)); cv.v_(x+1,y-24,25,C('road',1)); d=round(wave(q)) if J.T is not None else 0; cv.rect(x+2,y-24,10,6,C('white',4)); cv.rect(x+2,y-22+d,10,2,C('gold',3))
@on(('poblanos','home'))
def _(cv,H): dome(cv,a+13,b+12,H+11,9); vase(cv,a+36,b+36,H-4)
@on(('poblanos','barracks'))
def _(cv,H): dome(cv,a+24,b+26,H-4,10)
@on(('poblanos','depot'))
def _(cv,H): vase(cv,7,4,0); vase(cv,-1,9,0); vase(cv,-4,4,9)
@on(('poblanos','housing'))
def _(cv,H): dome(cv,a+28,b+26,H+16,7)
@on(('poblanos','registry'))
def _(cv,H): dome(cv,a+22,b+22,H+7,10); vase(cv,a+38,b+38,H)
@on(('oaxaquenos','home'))
def _(cv,H): banners(cv,a+2,b+42,a+42,b+2,H+16); agave(cv,a+36,b+36,H-4)
@on(('oaxaquenos','barracks'))
def _(cv,H): still(cv,a+26,b+26,H-4)
@on(('oaxaquenos','depot'))
def _(cv,H):
    for q,w,z in((9,3,0),(0,8,0),(-3,4,8)):
        x,y=P(q,w,z); cv.blob(x,y-5,6,5.4,'leaf',3,5)
        for j in range(-9,0,3): [cv.px(x+i+(j//3)%2,y+j,C('leaf',2)) for i in range(-4,5,3)]
        [cv.v_(x+i,y-12+abs(i),3,C('teal',2)) for i in(-2,0,2)]
@on(('oaxaquenos','housing'))
def _(cv,H): rug(cv,a+3,a+16,1,H+2,(('red',2),('gold',3),('ink',1),('white',4)),19); rug(cv,a+25,a+38,1,H+2,(('teal',1),('white',4),('red',2)),15); agave(cv,a+8,b+34,H-3,.8)
@on(('oaxaquenos','registry'))
def _(cv,H): banners(cv,a+1,1,-1,1,H+6,2)
@on(('veracruzanos','home'))
def _(cv,H): palma(cv,a+35,b+34,H-4,22)
@on(('veracruzanos','barracks'))
def _(cv,H): bulbs(cv,a+2,b+42,a+42,b+2,H+12); palma(cv,a+12,b+30,H-4,18); [cv.v_(P(*q,H)[0],P(*q,H)[1]-12,13,C('wood',2)) for q in((a+2,b+42),(a+42,b+2))]
@on(('veracruzanos','depot'))
def _(cv,H): sack(cv,9,3,0); sack(cv,0,9,0); sack(cv,-2,4,8)
@on(('veracruzanos','housing'))
def _(cv,H): hammock(cv,a+3,b+42,a+41,b+42,H-3)
@on(('veracruzanos','registry'))
def _(cv,H): palma(cv,a+39,b+6,H,17)
SKIN=dict(regios=concrete,poblanos=bricks,oaxaquenos=frets,veracruzanos=lime)
NAMES_=dict(regios='ASADOR',poblanos='PULQUERIA',oaxaquenos='MEZCAL',veracruzanos='DANZON')
FLOWER=dict(regios='gold',poblanos='red',oaxaquenos='gold',veracruzanos='pink')
PAINT={'regios':dict(home=dict(pink=('white',-1),jaca=('road',1),stone=('brick',-3),brick=('road',0)),barracks=dict(teal=('white',-1),gold=('brick',-1),wood=('road',0)),
         depot=dict(gold=('white',0),white=('road',1)),housing=dict(gold=('white',-1),blue=('brick',0),brick=('road',0)),registry=dict(stone=('white',-2),teal=('road',0))),
       'poblanos':dict(home=dict(pink=('brick',0),jaca=('blue',0),brick=('stone',1)),barracks=dict(teal=('brick',0),gold=('white',0),wood=('blue',0),road=('stone',1)),
         depot=dict(gold=('brick',1),white=('stone',0)),housing=dict(gold=('brick',0),blue=('white',0),brick=('stone',1)),registry=dict(stone=('brick',-1),teal=('blue',0))),
       'oaxaquenos':dict(home=dict(pink=('jaca',0),jaca=('stone',1),brick=('stone',1)),barracks=dict(teal=('jaca',0),gold=('stone',1),wood=('brick',-1),road=('stone',0)),
         depot=dict(gold=('jaca',1)),housing=dict(gold=('jaca',0),blue=('gold',-1),brick=('stone',1)),registry=dict(stone=('stone',0),teal=('jaca',0))),
       'veracruzanos':dict(home=dict(pink=('white',1),jaca=('teal',1),brick=('teal',0),white=('teal',0)),barracks=dict(teal=('white',1),gold=('teal',0),wood=('teal',-1),road=('teal',-1)),
         depot=dict(gold=('white',1),white=('teal',0)),housing=dict(gold=('white',1),blue=('teal',0),brick=('teal',0)),registry=dict(stone=('white',0),teal=('teal',0)))}
KINDS=dict(home='roma_command_post',barracks='barracks',depot='depot',housing='housing',registry='registry')
CLUBS=('regios','poblanos','oaxaquenos','veracruzanos')
def look(club,kind):
    o=dict(paint=PAINT[club][kind],name=NAMES_[club],flower=FLOWER[club],skin=SKIN[club],dress=DRESS[club,kind],ink=('gold',4) if club in('oaxaquenos','poblanos') else ('red',1) if club=='regios' else ('teal',0))
    if kind=='registry' and club=='oaxaquenos': o['skin']=lambda f:None if f.side=='l' else frets(f)
    if kind in('home','housing') and club=='oaxaquenos': o['skin']=quoins
    return o
def catalogue_clubs(juego):
    """The same frames as the building it stands for, under px_building_<id>_<club>."""
    global J
    J=juego; o={}
    for club in CLUBS:
        for kind,n in KINDS.items():
            J.LOOK=look(club,kind); cs=J.beats(J.B[n],n in J.WORKS); names=['idle']+['calm_%d'%k for k in range(6)]+['busy_%d'%k for k in range(6 if n in J.WORKS else 0)]
            for tail,k_ in(('',0),('_d1',1),('_d2',2)): o['building_%s_%s%s'%(n,club,tail)]=([J.moved(lambda c,_:J.damage(c,k_),c,k) if k_ else c for c,k in cs],names,W)
            o['building_%s_%s_fall'%(n,club)]=([J.fall(J.damage(cs[0][0],1),k) for k in range(6)],['f%d'%k for k in range(6)],0)
    J.LOOK=None; return o
if __name__=='__main__':
    import sys,juego as J_
    from PIL import Image
    J=J_; im=Image.new('RGBA',(5*128,5*158),(120,150,96,255))
    for r,club in enumerate((None,)+CLUBS):
        for c,(kind,n) in enumerate(KINDS.items()):
            J.LOOK=look(club,kind) if club else None; J.T=3 if len(sys.argv)>2 else None; q=J.B[n](); J.T=None; p,_,piv=J.rgba([q],W); p=Image.fromarray(p,'RGBA'); im.alpha_composite(p,(c*128+58-piv[0],r*158+150-piv[1])) if piv[0]<=58 else im.alpha_composite(p,(c*128,r*158+150-piv[1]))
    im.resize((im.width*2,im.height*2),0).save(sys.argv[1])
