"""Everything a match draws that isn't a person: one pixel twin for each Maqueta id (px_<id>).
python juego.py ../../game writes the art and its part of pixel-pack.json; python juego.py --ver X.png a sheet to look at.
A building stands on 2x2 tiles (48 world units a side, drawn 44) with its front corner on the pivot."""
import sys,json,os,hashlib
from vida import *
from extra import pigeon,laundry
from math import sin,cos,pi
W=44
T=None                                   # the beat of a building that moves, 0 to 5; None is the still picture
BUSY=False                               # somebody is being trained, a paper is being stamped, a delivery is coming in
BEATS=6
LOOK=None                                # whose building: a club's own paint, walls, sign and what it keeps on the roof (clubes.py)
def K(ramp,l):
    r_,d=(LOOK or {}).get('paint',{}).get(ramp,(ramp,0)); return r_,l+d
def own(what,on,*a):
    if not LOOK: return
    bare=on.p==0; LOOK[what](on,*a)
    if what=='skin': on.p[bare]=0                                  # a wall's pattern stops where the wall does
turn=lambda o=0:2*pi*((T or 0)/BEATS)+o
def base(H): return Cv(W*2+44,H+W+70,W+22,H+W+52),-W,-W
def hang(cv,f,g,H): cv.left(f,-W,0,H); cv.right(g,0,0,H)
def parapet(cv,H,ramp,l,trim='white',k=4):
    for i in range(W):
        x,y=P(-W+i,-W,H); [cv.px(x,y+q,C(ramp,l)) for q in range(k)]; cv.px(x,y,C(trim,3))
        x,y=P(-W,-W+i,H); [cv.px(x,y+q,C(ramp,l-1)) for q in range(k)]; cv.px(x,y,C(trim,3))
def line_of_clothes(cv,a0,b0,a1,b1,z,k=0):
    x0,y0=P(a0,b0,z); x1,y1=P(a1,b1,z); n=max(1,abs(x1-x0)); L=[('red',2),('white',4),('blue',2),('gold',3),('pink',3),('white',3)]
    for i in range(n+1):
        t=i/n; x=x0+(x1-x0)*t; y=y0+(y1-y0)*t+2.5*sin(pi*t); cv.px(x,y,C('white',1)); q=i%7
        if q<5 and 2<i<n-2: c,l=L[(i//7+k)%6]; [cv.px(x+(0 if T is None else round(1.3*sin(turn(i//7*1.1))*j/6)),y+1+j,C(c,l-(q==4))) for j in range(6 if (i//7)%2 else 8)]
def vecindad_():
    """Home: pink walls, the big doorway, and the whole building's washing on the roof."""
    G,F=26,20; H=G+F*2+6; cv,a,b=base(H+20); cv.top(a,b,W,W,H-4,rooft(*K('brick',2))); parapet(cv,H,*K('pink',3))
    cv.box(a+5,b+5,H-4,17,15,15,'white',(4,3,2)); x,y=P(a+11,b+20,H-4); cv.rect(x-2,y-10,5,11,C('teal',2)); tinaco(cv,a+13,b+12,H+11,11,5); tinaco(cv,a+32,b+9,H-4,11,5)
    line_of_clothes(cv,a+6,b+36,a+38,b+20,H+12); 
    for q in((a+6,b+36),(a+38,b+20)): x,y=P(*q,H-4); cv.v_(x,y-16,17,C('wood',1))
    fs=[]
    for side in'lr':
        f=Face(W,H,side); wall(f,*K('pink',3),seed=4,rough=.8); own('skin',f); cornice(f,0,*K('white',3)); under(f,5,2)
        for fl in range(2):
            for k in range(2): window(f,8+k*20,11+F*fl,8,12,'white',4,'leaf',False)
        f.rect(0,H-G+2,W,G-2,f.c(*K('jaca',1))); f.h_(0,H-G+1,W,f.c('white',4)); f.h_(0,H-G+2,W,f.c('white',1)); f.rect(0,H-3,W,3,f.c('road',2))
        if side=='l':
            f.rect(14,H-23,17,23,f.c(*K('stone',5))); f.rect(16,H-21,13,21,INK); f.rect(18,H-22,9,2,INK); f.rect(17,H-13,11,13,f.c('ink',1)); f.rect(19,H-8,7,8,f.c('leaf',1)); f.rect(17,H-3,11,3,f.c('brick',2)); f.rect(22,H-19,2,3,C('lamp',1))
            if BUSY: f.rect(16,H-16,13,13,C('lamp',0)); f.rect(16,H-16,13,1,C('lamp',1)); q=15+T*2; [f.rect(u,H-v,w_,h_,INK) for u,v,w_,h_ in((q,12,4,6),(q+1,15,3,3),(q+(T%2),6,1,3),(q+3-(T%2),6,1,3)) if 16<=u and u+w_<=29]
            f.rect(3,H-16,8,6,f.c('gold',3)); f.rect(4,H-15,6,4,f.c('white',4)); window(f,35,H-17,6,9,'white',4,'leaf',False)
        else: shutter(f,5,H-19,17,18,'white',3,'teal'); door(f,29,H-20,9,20,'leaf')
        fs.append(f)
    hang(cv,*fs,H)
    for side in'lr':
        for k in range(2): balcony(cv,side,a if side=='l' else 0,0,5+k*20,14,H-24,4,6,K('gold',0)[0] if k else K('pink',0)[0] if not LOOK else LOOK.get('flower','pink'),k+3)
    vines(cv,P(a,0,H)[0]+1,P(a,0,H)[1]+2,10,26,3,'jaca'); own('dress',cv,H)
    for l in range(4): cv.p[cv.p==C('glass',l)]=C('glow',l)      # home: somebody is always in
    return cv
def cantina():
    """Swing doors, one neon sign, and every plan this city ever made."""
    H=60; cv,a,b=base(H+24); cv.top(a,b,W,W,H-4,rooft(*K('road',2))); parapet(cv,H,*K('teal',3))
    ac(cv,a+8,b+8,H-4); dish(cv,a+34,b+10,H-4); fs=[]
    for side in'lr':
        f=Face(W,H,side); wall(f,*K('teal',3),seed=9,rough=.6); own('skin',f); cornice(f,0,*K('gold',3)); under(f,5,2)
        for k in range(2): window(f,8+k*20,11,8,13,*K('gold',3),'wood',False)
        f.rect(0,32,W,H-32,f.c(*K('wood',2))); [f.v_(q,34,H-36,f.c(*K('wood',1))) for q in range(3,W,5)]; f.h_(0,32,W,f.c(*K('gold',3))); f.h_(0,33,W,f.c(*K('gold',1))); f.rect(0,H-3,W,3,f.c('road',2))
        if side=='l':
            f.rect(14,H-23,16,23,INK); f.rect(15,H-22,14,8,C('glow',1)); f.rect(15,H-6,14,6,f.c('ink',1))
            if BUSY: f.rect(15,H-22,14,20,C('lamp',0)); f.rect(17+T,H-19,4,15,f.c('wood',1)); f.rect(18+T,H-20,2,2,f.c('wood',1))
            for q in(15,23):
                n=6 if not BUSY else 6-abs((T+(q>20)*3)%6-3); u=q if q<20 else q+6-n                    # they swing one after the other
                f.rect(u,H-16,n,10,f.c('gold',2)); [f.h_(u,H-15+j,n,f.c('gold',1)) for j in(0,3,6)]; f.h_(u,H-16,n,f.c('gold',4))
        else:
            glass(f,5,H-22,15,12,1); f.h_(4,H-10,17,f.c('gold',3)); [f.rect(7+q*4,H-15,2,5,C(['leaf','gold','red'][q],3)) for q in range(3)]; door(f,28,H-21,10,21,'red')
        fs.append(f)
    hang(cv,*fs,H); s=Face(38,10,'l'); s.rect(0,0,38,10,C('ink',0)); s.h_(0,0,38,C('neon',1)); s.h_(0,9,38,C('neon',0)); s.v_(0,0,10,C('neon',1)); s.v_(37,0,10,C('neon',0)); cv.left(s,a+3,3,36); NAME=(LOOK or {}).get('name','CANTINA'); IN=(39-tw(NAME))//2 if LOOK else 5; itext(cv,'l',a+3,3,IN,33,NAME,C('neon',1))
    if T is not None:                                             # the second N has been about to go since 1994
        if T in(2,4): n=len(NAME)-2; itext(cv,'l',a+3,3,IN+tw(NAME[:n])+1,33,NAME[n],C('ink',1))
        x,y=P(a+15,b+15,H+3); cv.px(x+T%3-3,y-1,C('white',3))
    x,y=P(3,-8,48); cv.rect(x-1,y-6,9,15,INK); cv.poly([(x,y-4),(x+7,y-4),(x+4,y+1)],C('neon',1)); cv.v_(x+3,y,5,C('neon',1)); cv.h_(x+1,y+5,5,C('neon',0))
    if T is not None: cv.poly([(x+1,y-3),(x+6,y-3),(x+4,y)],C('ink',0)); n=T%3; cv.rect(x+2,y-1-n,4 if n else 3,1,C('gold',3)); cv.px(x+3+T%2,y-3-n,C('white',4))
    own('dress',cv,H); return cv
def bodega():
    """A tin roof, two shutters and somebody's boxes."""
    H=36; cv,a,b=base(H+20)
    for i in range(W+4):
        z=H+round(9*(1-abs(i-(W+4)/2)/((W+4)/2)))
        for j in range(W+3):
            x,y=P(a-2+i,b+j-1,z); l=3 if i%4==0 else 2 if i%4<3 else 1; l+=(i<(W+4)/2)
            if (i*5+j//9*7)%31==0: c=C('brick',2)
            else: c=C(*K('white',l))
            cv.px(x,y,c); cv.px(x,y+1,c)
    fs=[]
    for side in'lr':
        f=Face(W,H+10 if side=='l' else H,side); h=f.h
        if side=='l':
            for i in range(W): t=round(9*(1-abs(i-W/2)/(W/2))); f.v_(i,10-t,t+H,f.c(*K('gold',2))); f.px(i,10-t,f.c('white',1))
        else: wall(f,*K('gold',2),seed=3)
        for q in range(9): f.h_((q*17)%30,h-30+q*3,5,f.c(*K('gold',1 if q%2 else 3)))
        own('skin',f)
        f.rect(0,h-3,W,3,f.c('road',2))
        if side=='l': shutter(f,4,h-24,16,23,'white',2,'teal'); shutter(f,24,h-24,16,23,'white',2); o_=10 if not BUSY else 23; f.rect(24,h-o_,16,o_,INK); BUSY and (f.rect(25,h-22,14,21,C('lamp',0)),f.rect(25+T,h-15,6,14,f.c('blue',1)),f.rect(26+T,h-19,4,4,f.c('skin',2)),f.rect(29+T,h-13,7 if T<4 else 4,6,f.c('gold',2)),f.rect(24,h-3,16,3,f.c('road',2))); f.rect(27,h-8,7,7,f.c('wood',3)); f.h_(27,h-8,7,f.c('wood',4))
        else: glass(f,8,9,11,7); glass(f,25,9,11,7); f.h_(7,16,13,f.c('white',3)); f.h_(24,16,13,f.c('white',3))
        fs.append(f)
    cv.left(fs[0],a,0,H+10); cv.right(fs[1],0,0,H); itext(cv,'l',a,0,8,H+1,'BODEGA',C(*(LOOK or {}).get('ink',('red',1))))
    for q,z,s in((-9,0,9),(-1,0,8),(-7,9,7)) if not LOOK else ((-9,0,9),): cv.box(q,3,z,s,s,s,'wood',(4,3,2)); x,y=P(q+s//2,3+s,z+s); cv.v_(x,y+0,s-1,C('gold',3))
    if T is not None and not LOOK: cat(cv,*P(-3,7,16))
    own('dress',cv,H); return cv
def cat(cv,x,y):
    """Asleep on the merchandise. The tail is awake."""
    o=Cv(26,20,13,16); up=T in(2,3); G=lambda l:C('gold',l)
    o.ell(1,-3+(-.5 if up else 0),4.5,3.2,G(2)); o.h_(-1,-6 if up else -5,4,G(3))                  # a loaf
    o.rect(-7,-6,5,5,G(2)); o.h_(-7,-6,5,G(3)); o.px(-7,-7,G(2)); o.px(-3,-7,G(2)); o.px(-6,-4,INK); o.px(-4,-4,INK); o.px(-5,-3,C('pink',3))
    for q in(0,2,4): o.v_(q,-5,2,G(1))
    for a_,b_ in [(5,-1),(6,-1),(7,-2)]+[(8,[-2,-3,-4,-5,-4,-3][T]),(8,[-3,-4,-5,-6,-5,-4][T])]: o.px(a_,b_,G(1))
    o.outline(); cv.blit(o,x,y)
def azotea():
    """One room on a roof, forty water tanks, one view."""
    G=24; H=G+22; cv,a,b=base(H+34); cv.top(a,b,W,W,H-3,rooft(*K('brick',2))); parapet(cv,H,*K('gold',3),'white',3)
    fs=[]
    for side in'lr':
        f=Face(W,H,side); wall(f,*K('gold',3),seed=12,rough=.8); own('skin',f); cornice(f,0,'white',3,0); under(f,4,2)
        for k in range(2): window(f,8+k*20,10,8,11,'white',4,'teal',False)
        f.rect(0,H-G+3,W,G-3,f.c(*K('gold',2))); f.h_(0,H-G+2,W,f.c('white',4)); f.rect(0,H-3,W,3,f.c('road',2))
        if side=='l': door(f,6,H-19,9,19,'blue'); shutter(f,21,H-17,18,16,'white',3,'pink')
        else: window(f,8,H-16,8,8,'white',4,'teal',False); window(f,28,H-16,8,8,'white',4,'teal',False)
        fs.append(f)
    hang(cv,*fs,H); tinaco(cv,a+8,b+8,H-3,13,6); tinaco(cv,a+22,b+7,H-3,13,6)
    cv.box(a+17,b+17,H-3,22,19,19,K('blue',0)[0],(4,3,2)); f=Face(22,19,'l'); door(f,4,5,6,14,'white'); glass(f,14,6,5,6,1); cv.left(f,a+17,b+36,H+16); g=Face(19,19,'r'); glass(g,6,6,7,6,1); g.h_(5,12,9,g.c('white',4)); cv.right(g,a+39,b+36,H+16)
    cv.top(a+16,b+16,24,21,H+16,lambda q,w:C('white',3 if int(q)%3 else 2)); antenna(cv,a+22,b+22,H+16)
    if T is not None: x,y=P(a+39,b+22,H+7); [cv.px(x-q,y+(q//2)-j,C('lamp',1 if T in(0,3,4) else 0) if T!=2 else C('glow',2)) for q in range(5) for j in range(3)]   # whoever lives up here is watching the match
    x,y=P(a+7,b+38,H-3); pot(cv,x,y,'pink',3,.8); x,y=P(a+13,b+41,H-3); pot(cv,x,y,None,5,.7); line_of_clothes(cv,a+38,b+4,a+42,b+40,H+13,2); own('dress',cv,H); return cv
def notaria():
    """Three copies, two witnesses, four columns, one window. It closes at two."""
    H=52; cv,a,b=base(H+34); cv.top(a,b,W,W,H,lambda q,w:C(*K('stone',4 if (int(q)//11+int(w)//11)%2 else 5))); fs=[]
    for side in'lr':
        f=Face(W,H,side); wall(f,*K('stone',4),seed=6,rough=.4); cornice(f,0,*K('stone',5)); f.rect(0,5,W,6,f.c(*K('stone',4))); f.h_(0,11,W,f.c(*K('stone',2))); under(f,12,2)
        for q in range(16,H,6): f.h_(0,q,W,f.c(*K('stone',3)))
        own('skin',f)
        if side=='r':
            for k in range(2): window(f,8+k*20,17,8,14,'white',4,'teal',True); window(f,8+k*20,H-15,8,8,'white',3,'teal',False)
            if BUSY:
                for k in range(2):
                    f.rect(8+k*20,17,8,14,C('lamp',0)); q=(T+k*3)%6; q<4 and f.rect(8+k*20+q*2,17,2,14,C('white',4)); f.v_(12+k*20,17,14,f.c('teal',2)); f.h_(8+k*20,21,8,f.c('teal',2))
        f.rect(0,H-4,W,4,f.c('stone',2)); fs.append(f)
    hang(cv,*fs,H)
    # the portico: steps, columns, a pediment
    cv.box(a,0,0,W,10,3,'stone',(5,4,2)); cv.box(a+2,0,3,W-4,7,2,'stone',(5,4,2)); f=Face(12,24,'l'); door(f,2,3,8,21,'leaf'); cv.left(f,a+16,1,29)
    for q in(5,14,29,38):
        x,y=P(a+q,5,5); cv.rect(x-2,y-30,5,31,C('white',3)); cv.v_(x-2,y-30,31,C('white',4)); cv.v_(x,y-29,29,C('white',4)); cv.v_(x+2,y-30,31,C('white',1)); cv.h_(x-3,y-31,7,C('white',4)); cv.h_(x-3,y,7,C('white',2))
    cv.box(a+1,-1,34,W-2,8,8,'white',(4,3,2)); itext(cv,'l',a+1,7,6,40,'NOTARIA',C('red',1))
    for i in range(W-2):
        t=round(9*(1-abs(i-(W-2)/2)/((W-2)/2))); x,y=P(a+1+i,7,42)
        for j in range(t+1): cv.px(x,y-j,C('white',4 if j==t else 3 if 4<i<W-7 else 2))
    cv.box(a+15,b+15,H,15,15,9,'stone',(5,4,2)); x,y=P(a+22,b+22,H+9); cv.blob(x,y-3,10,10,K('teal',0)[0],1,4); cv.rect(x-11,y+1,22,1,C('stone',5)); cv.v_(x,y-19,7,C('gold',3)); cv.px(x,y-20,C('gold',4)); x,y=P(a+22,b+30,H+5); cv.ell(x+.5,y+.5,3.5,3.5,C('white',4))
    if T is None: cv.v_(x,y-2,3,INK); cv.h_(x,y,3,INK)
    else:
        cv.line(x,y,x+round(2*sin(turn())),y-round(2*cos(turn())),INK); cv.px(x+1,y,C('red',2))
    own('dress',cv,H); return cv
def muro():
    """Load-bearing and dishwasher safe."""
    H=30; cv,a,b=base(H+24); fs=[]
    for side in'lr':
        f=Face(W,H,side); talavera(f,0,0,W,H); f.rect(0,0,W,3,f.c('blue',2)); f.h_(0,0,W,f.c('blue',4)); f.h_(0,3,W,f.c('blue',0)); f.rect(0,H-4,W,4,f.c('stone',3)); f.h_(0,H-4,W,f.c('stone',5))
        for q in(0,W//2-3,W-6): f.rect(q,0,6,H,f.c('blue',2)); f.v_(q,0,H,f.c('blue',3)); f.v_(q+5,0,H,f.c('blue',1)); [f.rect(q+2,6+j*8,2,3,f.c('gold',3)) for j in range(3)]
        fs.append(f)
    def star_(q,w):
        d=abs(q-W/2)+abs(w-W/2); r=max(abs(q-W/2),abs(w-W/2))
        return C('blue',2) if r>19 else C('blue',4) if r>18 else C('gold',3) if d<5 else C('blue',2) if d<11 else C('white',4) if d<16 else C('blue',3) if d<18 else C('white',4) if (int(q)+int(w))%6 else C('blue',3)
    cv.top(a,b,W,W,H,star_); hang(cv,*fs,H)
    if T is not None:
        for side,x0 in((-1,-W),(1,0)):
            for j in range(4,H-5):
                x=x0+T*8+(j//3); y=(x if side<0 else -x)//2-H+j+(W if side<0 else 0)//1*0; y=-abs(x)//2-H+j
                if x0<=x<x0+W-2 and j%2 and cv.get(x,y): cv.px(x,y,C('white',4))
    for q,w,c in((a+4,b+4,'pink'),(a+40,b+4,'gold'),(a+4,b+40,'red'),(a+40,b+40,'pink')): x,y=P(q,w,H); pot(cv,x,y,c,q+w,.8)
    return cv
def bocinas():
    """The neighbours complained. We turned it up."""
    cv,a,b=base(96); cv.box(a,b,0,W,W,7,'wood',(3,2,1)); cv.box(a+4,b+4,7,36,32,46,'ink',(1,1,0),False)
    def cone(f,x,y,r):
        if T is not None and r>5: r=[7.6,7,6.5,7.3,6.7,6.2][T]
        f.ell(x,y,r,r,C('road',4 if T in(0,3) else 3)); f.ell(x,y,r-1,r-1,C('ink',0)); f.ell(x,y,r-2.4,r-2.4,C('road',1)); f.ell(x,y,r*.35,r*.35,C('road',4)); f.px(x-1,y-1,C('white',3))
    f=Face(36,46,'l'); f.rect(0,0,36,46,C('ink',1)); f.rect(0,0,36,1,C('road',4))
    for i in range(2):
        for j in range(2): f.rect(1+i*18,15+j*15,16,14,C('road',0)); cone(f,9+i*18,22+j*15,6.5)
        f.rect(1+i*18,3,16,10,C('road',0)); cone(f,5+i*18,8,3.5); cone(f,12+i*18,8,3.5)
    cv.left(f,a+4,b+36,53); g=Face(32,46,'r'); g.rect(0,0,32,46,C('ink',0)); g.rect(3,5,26,18,C('pink',2)); g.rect(4,6,24,16,C('pink',3)); 
    for k in range(6): h=[5,9,13,7,11,4][k] if T is None else 3+round(5.5*(1+sin(turn(k*1.9)*(1+k%2)))); g.rect(5+k*4,20-h,3,h,C('gold',3))
    g.rect(3,27,26,16,C('ink',1)); [g.h_(4,28+j*3,24,C('road',1)) for j in range(5)]; cv.right(g,a+40,b+36,53)
    cv.box(a+11,b+10,53,22,16,5,'gold',(3,2,1)); s=Face(34,10,'l'); s.rect(0,0,34,10,C('ink',0)); s.h_(0,0,34,C('neon',1)); s.h_(0,9,34,C('neon',1)); cv.left(s,a+5,b+37,66); itext(cv,'l',a+5,b+37,4,64,'SONIDO',C('neon',1))
    for q,c in((8,'pink'),(20,'teal'),(33,'gold')): x,y=P(a+q,b+6,53); on=T is not None and (T//2)%3==(q>10)+(q>30); cv.v_(x,y-22,22,C('road',2)); cv.blob(x,y-24,5 if on else 4,5 if on else 4,c,2 if on else 1,4); cv.px(x-1,y-26,C('white',4))
    x,y=P(a+6,b+41,7); cv.box(a+3,b+38,7,9,5,11,'ink',(1,1,0)); return cv
def monumento():
    """The Wonder: a column, a gold figure on top, and everybody's photo of it."""
    cv,a,b=base(120)
    for k,(z,c) in enumerate(((0,3),(4,4),(8,5))): cv.box(a+k*6,b+k*6,z,W-k*12,W-k*12,4,'stone',(5,4,2))
    cv.box(-30,-30,12,16,16,14,'stone',(5,4,2)); x,y=P(-22,-22,26); y0=y
    for q in(-1,1): X=x+q*9; cv.blob(X,y+4,3.5,5,'gold',0,3); cv.rect(X-1,y-4,3,4,C('gold',2)); cv.px(X-1,y-4,C('gold',4))
    cyl(cv,x,y0,6,3,'stone',1,5); cyl(cv,x,y0-3,4,52,'stone',1,5)
    for j in range(0,50,10): cv.h_(x-4,y0-8-j,9,C('gold',2)); cv.h_(x-4,y0-8-j,3,C('gold',3))
    cyl(cv,x,y0-54,6,4,'stone',1,5,C('stone',5)); t=y0-58; g=lambda l:C('gold',l)
    o=Cv(60,60,30,50); o.poly([(-3,0),(4,0),(2,-12),(-1,-12)],g(2)); o.v_(-1,-11,11,g(3)); o.v_(2,-10,10,g(1)); o.rect(-1,-15,3,4,g(3)); o.rect(-1,-18,3,3,g(4)); o.poly([(-2,-13),(-13,-21),(-11,-12),(-3,-8)],g(3)); o.poly([(3,-13),(14,-21),(12,-12),(4,-8)],g(2)); [o.line(-4-k*3,-11-k,-5-k*3,-14-k*2,g(1)) for k in range(3)]; o.line(2,-14,6,-23,g(3)); o.ell(7,-25,2.5,2,g(4)); o.px(6,-26,C('white',4)); o.outline(); cv.blit(o,x,t)
    if T is not None:
        for q,w,at_ in((-38,-6,0),(-8,-14,2),(-20,-3,3),(-4,-34,5)):
            if T==at_: X,Y=P(q,w,8); [cv.h_(X-n,Y+m,2*n+1,C('lamp',1)) for n,m in((0,-3),(0,-2),(1,-1),(3,0),(1,1),(0,2),(0,3))]
        y=t-46+T*0; X=x+[-14,-8,-2,4,10,16][T]; o.p.any() and [cv.px(X+q,t-14+m,C('white',4)) for q,m in((0,0),(1,0),(0,1),(0,-1),(-1,0)) if cv.get(X+q,t-14+m)]
    return cv
def damage(cv,k):
    """1: cracks and broken panes. 2: more of it, plus scaffolding and the blue tarp every repair starts with."""
    o=Cv(cv.w,cv.h,cv.ox,cv.oy); o.p=cv.p.copy(); r=R(5); tall=lambda X:next((Y for Y in range(-cv.oy,40) if cv.get(X,Y) and Y>-10**9),0)
    for n in range(4 if k==1 else 7):
        x=r.choice([-1,1])*r.randrange(6,38); g=-abs(x)//2; y=g-r.randrange(24,46)
        for j in range(r.randrange(12,22)):
            if cv.get(x,y): o.px(x,y,INK); r.random()<.5 and o.px(x+1,y,SHADE[cv.get(x+1,y)] if cv.get(x+1,y) else None)
            y+=1; x+=r.choice([-1,0,0,1])
    for n in range(5 if k==1 else 8):                    # fallen plaster shows the brick
        x=r.choice([-1,1])*r.randrange(4,40); y=-abs(x)//2-r.randrange(6,40)
        if cv.get(x,y) and cv.get(x+5,y+2): o.rect(x,y,5,3,C('brick',2)); o.h_(x+1,y+1,2,C('brick',3)); o.h_(x-1,y+3,5,C('brick',1))
    for x,y in((-20,-5),(12,-1),(26,-8)): o.rect(x,y,4,2,C('stone',3)); o.h_(x,y,2,C('stone',5))
    if k==2:
        top=min(60,-int(np.nonzero(cv.p[:,cv.ox-20])[0][0]-cv.oy)-14)
        for i in range(0,W+1,11): x,y=P(-W+i,4); o.v_(x,y-top,top,C('wood',3)); o.v_(x+1,y-top,top,C('wood',1))
        for z in range(14,top,16):
            for i in range(-2,W+3): x,y=P(-W+i,4,z); o.px(x,y,C('wood',4)); o.px(x,y+1,C('wood',3)); o.px(x,y+2,C('wood',1))
        for i in range(24):                                # tarp
            x,y=P(-W+13+i,3,top-3); h=26+round(2*sin(i*.6+(0 if T is None else turn())))
            for j in range(h): o.px(x,y+j,C('blue',3 if (i+j//6)%7==0 else 2 if i%9 else 1))
            o.px(x,y,C('blue',4))
    return o
def obra_(k):
    """A building on its way: bare lot, half a wall, then block, scaffolding and the tarp."""
    H=[0,20,40][k]; cv,a,b=base(H+30); r=R(6); cv.top(a,b,W,W,0,lambda q,w:C('stone',2 if (int(q)*3+int(w)*7+int(q*w)//7)%5 else 3))
    if H:
        fs=[]
        for side in'lr':
            f=Face(W,H,side); f.rect(0,0,W,H,f.c('road',4))
            for y in range(H-5,-6,-5):
                f.h_(0,y,W,f.c('road',3)); [f.v_(q,y,5,f.c('road',3)) for q in range((y//5)%2*4,W,8)]
            for q in(0,W//2-2,W-4): f.rect(q,0,4,H,f.c('white',2)); f.v_(q,0,H,f.c('white',3))
            for q in(8,28): f.rect(q,max(6,H-32),9,12 if H>30 else H-6,INK); H>30 and f.rect(q,H-14,9,14 if side=='l' and q==8 else 0,INK)
            fs.append(f)
        cv.top(a,b,W,W,H-8,C('ink',0)); 
        for i in range(W):
            for w in((a+i,b),(a,b+i)): x,y=P(*w,H); cv.rect(x,y,1,7,C('road',2)); cv.px(x,y,C('white',2))
        hang(cv,*fs,H)
    for q,w in((a+2,b+2),(-2,b+2),(a+2,-2),(-2,-2),(a+22,-2),(-2,b+22)): x,y=P(q,w,H); cv.v_(x,y-9,10,C('brick',1)); cv.v_(x+1,y-9,10,C('brick',3))
    if k==0:
        for i in range(W+1):
            for w in((a+i,0),(0,a+i),(a+i,b),(a,b+i)): x,y=P(*w,0); cv.px(x,y,C('white',3)); 
        for q in range(3): cv.box(-30+q*7,-24,0,6,9,5,'brick',(4,3,1))
        cv.box(-26,-24,5,6,9,5,'brick',(4,3,1)); x,y=P(-12,-10); cv.blob(x,y-3,11,5,'stone',2,5); cv.line(x+6,y-4,x+10,y-15,C('wood',3),2)
    c=cv
    if k==2:
        for i in range(0,W+1,11): x,y=P(a+i,4); c.v_(x,y-44,45,C('wood',3)); c.v_(x+1,y-44,45,C('wood',1))
        for z in(14,30,44):
            for i in range(-2,W+3): x,y=P(a+i,4,z); c.px(x,y,C('wood',4)); c.px(x,y+1,C('wood',3)); c.px(x,y+2,C('wood',1))
        for i in range(24):
            x,y=P(a+13+i,3,41)
            for j in range(24+round(2*sin(i*.6+(0 if T is None else turn())))): c.px(x,y+j,C('blue',3 if (i+j//6)%7==0 else 2 if i%9 else 1))
            c.px(x,y,C('blue',4))
    return cv
def fall(cv,k):
    """It goes column by column, each straight down into its own bit of ground, 0 to 5."""
    o=Cv(cv.w,cv.h,cv.ox,cv.oy); r=R(11); tall=cv.oy-int(np.nonzero(cv.p.any(1))[0][0]); gone=tall*(k/5.2)**1.6; jag=[r.random() for _ in range(80)]
    for x in range(-cv.ox,cv.w-cv.ox):
        col=np.nonzero(cv.p[:,x+cv.ox])[0]
        if not len(col): continue
        foot=min(int(col[-1])-cv.oy,1-abs(x)//2+(3 if abs(x)<4 else 0)); top=int(col[0])-cv.oy; n=max(0,foot-top); drop=min(n,int(gone*(.92+.16*jag[(x+cv.ox)//11])+jag[(x+cv.ox)//11]*7*(k>0)))
        for y in range(top,foot-drop+1):
            c=cv.get(x,y)
            if c: o.px(x,y+drop,c)
        if drop<n and k>0: [o.px(x,top+drop+j,INK if j==0 else C('brick',1+(x+j)%3)) for j in range(3) if top+drop+j<=foot]
    for _ in range(5+k*4):
        x=r.randrange(-44,45); y=-abs(x)//2+r.randrange(-1,4); q=r.choice([('brick',2),('stone',3),('white',3),('stone',4)]); o.rect(x,y-2,r.choice([3,4,5]),3,C(q[0],q[1]-1)); o.h_(x,y-2,3,C(*q))
    return o
def smoke(k):
    """One puff after another, rising: each beat they are where the next one was."""
    cv=Cv(40,64,20,60)
    for i in range(9,-1,-1):
        t=(i+k/8)/10; y=-4-t*48; x=round(4*sin(t*5+i%2)+t*7); q=(2.5+5.5*t)*(1 if t<.7 else (1-t)*3.3)
        q>.8 and cv.blob(x,round(y),max(1.2,q),max(1.2,q*.85),'road',1,4)
    return cv
def dust(k):
    """What a building becomes when it has nothing else to say."""
    cv=Cv(160,96,80,70); r=R(21); g=(k+.8)/8
    for i in range(26):
        a_=r.random()*2*pi; d=(.35+.65*r.random())*(20+46*g**.6); x=cos(a_)*d; y=sin(a_)*d*.42-22-18*g*r.random(); q=(6+9*r.random())*(min(1,g*2.4) if g<.5 else (1-g)*2)
        q>1 and cv.blob(round(x),round(y),q,q*.8,'walk',2,5)
    return cv
def puff(k):
    cv=Cv(32,28,16,20)
    for i,(dx,dy) in enumerate(((-6,0),(0,-3),(6,0),(2,2))): q=[2.4,3.6,3.2,2,1][k]; cv.blob(round(dx*(1+k*.28)),round(dy-k*1.3),q,q*.8,'walk',2,5)
    return cv
def copy_(k):
    """Three copies of everything, leaving by the window."""
    cv=Cv(48,48,24,44)
    for i in range(3): t=(i+k/6)/3; x=round(-10+t*22+3*sin(t*9)); y=round(-6-t*30); w=3+(i+k)%2; cv.rect(x,y,w,4,C('white',4)); cv.h_(x,y+3,w,C('white',2)); cv.px(x+1,y+1,C('blue',2))
    return cv
# --- resources and street things ----------------------------------------------------------------
def tacos():
    cv=Cv(80,90,40,66); s=puesto(); 
    cv.box(-13,-8,0,26,14,13,'red',(3,2,1)); f=Face(26,13,'l'); f.rect(0,0,26,13,f.c('red',2)); f.rect(0,0,26,2,f.c('white',4)); talavera(f,0,8,26,5); cv.left(f,-13,6,13); cv.top(-13,-8,26,14,13,C('white',3)); cv.top(-6,-5,14,8,14,C('road',1))
    for q,w in((-4,-3),(1,0),(4,-4)): x,y=P(q,w,15); cv.rect(x,y,3,2,C('gold',3)); cv.px(x+1,y,C('brick',2))
    from extra import trompo; cv.blit(trompo(0),P(-9,-2,12)[0],P(-9,-2,12)[1])
    x,y=P(0,0,13); cv.v_(x,y-26,27,C('white',2)); 
    for i in range(-20,21): 
        e=round(9*(1-(i/20.5)**2)**.5); t=round(10*(1-abs(i)/21))
        for q in range(-t-2,e//2+2): cv.px(x+i,y-26+q,C('gold' if ((i+20)//6)%2 else 'white',(3 if i<4 else 2) if ((i+20)//6)%2 else (4 if i<4 else 3)))
        cv.px(x+i,y-26+e//2+2,C('red',2))
    for q,c in((-15,'blue'),(14,'pink')): x,y=P(q,12); cv.rect(x-3,y-6,6,2,C(c,3)); cv.rect(x-2,y-4,4,4,C(c,1))
    return cv
def ladrillos():
    cv=Cv(80,64,40,42)
    for z in range(3):
        for i in range(3-z//2):
            for j in range(2): cv.box(-15+z*2+i*8,-12+j*8,z*6,7,7,5,'brick',(4,3,1))
    cv.box(6,3,0,10,8,5,'white',(4,3,2)); cv.box(5,2,5,10,8,5,'white',(4,3,2)); x,y=P(-8,10); cv.blob(x,y-2,9,4,'stone',2,5); cv.line(x+5,y-3,x+9,y-12,C('wood',3),2); return cv
def cajero():
    """An ATM that works. Rare."""
    cv=Cv(60,70,30,52); cv.box(-9,-7,0,18,14,34,'blue',(3,2,1)); f=Face(18,34,'l'); f.rect(0,0,18,34,f.c('blue',2)); f.rect(1,2,16,8,f.c('gold',3)); text(f,4,4,'$ $',f.c('leaf',1)); f.rect(3,12,12,9,INK); f.rect(4,13,10,7,C('glow',3)); f.rect(3,23,8,4,C('white',2)); [f.px(4+i*2,24+j*2,INK) for i in range(3) for j in range(2)]; f.rect(12,24,3,1,INK); f.rect(12,25,3,2,f.c('leaf',3)); cv.left(f,-9,7,34); g=Face(14,34,'r'); g.rect(3,4,8,24,g.c('white',4)); text(g,5,8,'$',g.c('leaf',2)); cv.right(g,9,7,34); cv.box(-11,-9,34,22,18,3,'white',(4,3,2)); return cv
def terreno():
    """A corner of dirt with a price."""
    cv=Cv(90,64,45,42); cv.top(-15,-12,30,24,0,lambda q,w:C('wood',3 if (int(q)*7+int(w)*5+int(q*w)//9)%6 else 2)); r=R(2)
    for i in range(14): x,y=P(r.randrange(-12,12),r.randrange(-9,9)); cv.line(x,y,x+r.choice([-1,1]),y-r.randrange(3,7),C('leaf',r.choice([2,3,4])))
    for q,w in((-15,-12),(0,-12),(15,-12),(15,0),(15,12),(-15,12),(-15,0)): x,y=P(q,w); cv.v_(x,y-7,8,C('wood',3)); cv.v_(x+1,y-7,8,C('wood',1))
    for i in range(-15,16): 
        for w in((i,-12),(15,i*12//15)): x,y=P(*w,5); cv.px(x,y,C('white',3))
    x,y=P(-6,8); cv.v_(x-7,y-16,17,C('wood',1)); cv.v_(x+8,y-16,17,C('wood',1)); cv.rect(x-13,y-25,28,13,C('red',1)); cv.rect(x-12,y-24,26,11,C('gold',3)); text(cv,x-(tw('LOTE')//2),y-21,'LOTE',C('red',1)); return cv
def milpa():
    cv=Cv(80,60,40,40); cv.top(-14,-14,28,28,0,lambda q,w:C('wood',1 if int(w)%7<2 else 2)); r=R(8)
    for w in(-11,-4,3,10):
        for q in range(-11,13,6):
            x,y=P(q,w); h=11+r.randrange(4); cv.v_(x,y-h,h,C('leaf',2)); 
            for k,d in((4,-1),(6,1),(8,-1),(10,1)): cv.line(x,y-k,x+d*3,y-k-2,C('leaf',3 if d<0 else 2)); cv.px(x+d*4,y-k-1,C('leaf',4))
            cv.rect(x+1,y-h+2,2,4,C('gold',3)); cv.px(x+1,y-h+2,C('gold',4)); cv.px(x,y-h-1,C('gold',2))
    return cv
def lote_():
    """An empty building with its banner up."""
    H=66; cv,a,b=base(H+16); cv.top(a,b,W,W,H-4,rooft('white',1)); parapet(cv,H,'walk',4); tinaco(cv,a+12,b+12,H-4); fs=[]
    for side in'lr':
        f=Face(W,H,side); wall(f,'walk',4,seed=14,rough=1.6); cornice(f,0,'walk',4,0); under(f,4,2)
        for fl in range(2):
            for k in range(2):
                x,y=8+k*20,10+fl*19; f.rect(x-1,y-1,10,13,f.c('walk',5)); f.rect(x,y,8,11,f.c('road',1)); f.h_(x,y,8,INK)
                if (k+fl)%2==0: f.line(x,y+1,x+7,y+9,f.c('wood',3),2); f.line(x+7,y+1,x,y+9,f.c('wood',2),2)
        shutter(f,5,H-19,16,18,'white',1,'jaca' if side=='l' else 'pink'); door(f,28,H-19,9,19,'wood'); f.rect(0,H-3,W,3,f.c('road',2)); fs.append(f)
    hang(cv,*fs,H); s=Face(40,19,'l'); s.rect(0,0,40,19,C('gold',3)); s.h_(0,0,40,C('gold',4)); s.h_(0,18,40,C('gold',1)); s.v_(39,0,19,C('gold',2)); cv.left(s,a+2,2,46); itext(cv,'l',a+2,2,4,43,'SE RENTA',C('red',1)); itext(cv,'l',a+2,2,1,34,'LO QUE SEA',INK); return cv
def cascajo():
    cv=Cv(110,80,55,50); r=R(3); cv.top(-20,-20,40,40,0,lambda q,w:C('stone',2 if (int(q)*3+int(w)*7+int(q*w)//7)%5 else 3))
    for i in range(34): q,w=r.randrange(-17,15),r.randrange(-17,15); k=r.choice([3,4,5,6]); cv.box(q,w,0,k,k,r.randrange(2,7),r.choice(['brick','stone','white','pink']),(4,3,1),False)
    for q in(-20,-7,6,19): 
        for w in((q,20),(20,q)): x,y=P(*w); cv.v_(x,y-13,14,C('white',2))
    for i in range(-20,21):
        for w in((i,20),(20,i)):
            for z in range(12): (i+z)%4==0 and cv.px(*P(*w,z),C('white',1))
    x,y=P(-8,20); cv.rect(x-17,y-23,37,16,C('red',1)); cv.rect(x-16,y-22,35,14,C('gold',3)); text(cv,x-13,y-18,'SE VENDE',C('red',1)); return cv
def barrera():
    cv=Cv(56,44,28,30)
    for q in(-10,9): x,y=P(q,0); cv.line(x-3,y+1,x,y-10,C('road',1)); cv.line(x+3,y+1,x,y-10,C('road',0))
    f=Face(26,7,'l'); [f.v_(i,j,1,C('white',4) if ((i+j)//4)%2 else C('brick',3)) for i in range(26) for j in range(7)]; f.h_(0,6,26,C('brick',1)); cv.left(f,-13,2,15); x,y=P(-12,2,15); cv.rect(x,y-3,3,3,C('lamp',1)); cv.outline(); return cv
def flores(): return jardinera(3,'pink',16,10)
def medallon():
    """The plaza's little fountain, where nobody agrees to meet."""
    cv=Cv(90,70,45,44); cyl(cv,0,0,26,3,'walk',1,5,C('walk',4)); cyl(cv,0,-3,21,5,'stone',1,5,C('stone',5)); cv.ell(.5,-8,18.5,9,lambda x,y:C('wave',int(((x*x+(2*(y+8))**2)**.5)/2.6+sin(x*.8)*.5)%6)); cyl(cv,0,-8,5,9,'stone',1,5,C('stone',5)); cv.ell(.5,-18,9,4,C('stone',4)); cv.ell(.5,-19,7.5,3,C('wave',4)); cv.v_(0,-25,6,C('blue',4)); [cv.px(q,-24+abs(q),C('blue',4)) for q in(-3,-2,2,3)]; return cv
def cibeles_():
    """Cibeles at the size of a corner the clubs fight over: the goddess whole, her basin trimmed."""
    cv=Cv(130,130,65,96); cyl(cv,0,2,46,4,'walk',1,5,C('walk',4)); cyl(cv,0,-2,41,7,'stone',1,5,C('stone',5)); cv.ell(.5,-9,38,19,lambda x,y:C('wave',int(((x*x+(2*(y+9))**2)**.5)/3+sin(np.arctan2(2*(y+9),x)*7)*.6)%6)); cyl(cv,0,-8,27,7,'stone',0,4,C('stone',4)); cv.blit(cibeles(),-2,-16); return cv
def cono():
    cv=Cv(40,30,20,20)
    for x,y in((-8,2),(6,-3)): cv.rect(x-4,y-1,9,2,C('brick',2)); cv.poly([(x-3,y),(x+4,y),(x+1,y-11),(x,y-11)],C('brick',3)); cv.v_(x+2,y-5,5,C('brick',2)); cv.h_(x-1,y-6,4,C('white',4)); cv.h_(x-2,y-3,5,C('white',4))
    cv.outline(); return cv
def mini(cv,x,y,shirt,skin,hair,up=False):
    cv.rect(x-2,y-4,5,4,C('road',0)); cv.rect(x-3,y-10,7,6,C(*shirt)); cv.v_(x+3,y-10,6,C(shirt[0],shirt[1]-1)); cv.rect(x-2,y-16,6,6,C('skin',skin)); cv.rect(x-3,y-18,7,4,C(*hair)); cv.v_(x-3,y-16,4,C(*hair)); cv.px(x+1,y-13,INK); cv.px(x+3,y-13,INK)
    if up: cv.v_(x-4,y-17,8,C('skin',skin))
def marcha(v):
    """A tile of march. Small on purpose: the crowd is scenery, your crew isn't."""
    cv=Cv(64,64,32,46); T=[('NO','red'),('YA','blue'),('$','gold'),('!','pink')][v]; sh=[('red',2),('white',3),('blue',2),('gold',2),('pink',2),('teal',2)]
    x,y=(3,-5); cv.v_(x-5,y-30,20,C('wood',3)); w=tw(T[0])+6; cv.rect(x-5-w//2,y-34,w,9,C('white',4)); cv.h_(x-5-w//2,y-26,w,C('white',2)); text(cv,x-5-w//2+3,y-32,T[0],C(T[1],2))
    for i,(x,y) in enumerate([(3,-4),(-10,1),(8,5)][:2+(v%2) or 2]): mini(cv,x,y,sh[(v*2+i)%6],[3,2,3][(i+v)%3],[('ink',1),('wood',1),('wood',2)][(i+v)%3],i==0)
    cv.outline(); return cv
def puesto_():
    """What the Taquero puts in the middle of the avenue."""
    cv=Cv(110,120,55,90); cv.blit(puesto(),0,0); from extra import trompo; cv.blit(trompo(1),*P(-14,-3,16)); cv.blit(tarp('red','white',44,28),*P(0,-2,41)); return cv
def mesa(v):
    """Plastic table, plastic stools, no permit."""
    cv=Cv(60,50,30,34); c=['red','blue','gold','pink'][v]
    for q,w in((-9,-5),(9,5),(-7,8)): x,y=P(q,w); cv.rect(x-3,y-7,7,2,C(['blue','red','teal','gold'][v],3)); cv.rect(x-2,y-5,5,5,C(['blue','red','teal','gold'][v],1)); cv.v_(x-2,y-5,5,C(['blue','red','teal','gold'][v],2))
    for q,w in((-5,-5),(4,-5),(4,4),(-5,4)): x,y=P(q,w); cv.v_(x,y-9,10,C(c,1))
    cv.box(-6,-6,9,12,12,2,c,(3,2,1)); x,y=P(0,0,12); plate_(cv,x-4,y); cv.rect(x+4,y-6,3,6,C('red' if v!=0 else 'leaf',2)); cv.px(x+5,y-7,C('white',4)); return cv
def plate_(cv,x,y): cv.h_(x-4,y,9,C('white',4)); cv.h_(x-3,y+1,7,C('white',2)); cv.rect(x-3,y-2,5,2,C('gold',3)); cv.h_(x-2,y-3,3,C('brick',3))
def tlacuache(k):
    cv=Cv(40,24,20,18); d=[0,1,-1][k]
    for x,q in((-6,1),(5,-1)): cv.rect(x+d*q,-4,2,4,C('ink',1)); cv.rect(x+2-d*q,-4,2,4,C('road',1))
    cv.blob(-1,-8,8.5,5,'white',0,3); cv.blob(8,-8,5,4,'white',2,4); cv.rect(12,-7,2,2,C('pink',3)); cv.px(10,-9,INK); cv.rect(5,-13,3,3,C('ink',1)); cv.rect(9,-13,2,2,C('ink',1)); cv.line(-9,-7,-14,-11+d,C('pink',3),2); cv.line(-14,-11+d,-16,-9+d,C('pink',2)); cv.outline(); return cv
def palomas(k):
    cv=Cv(56,34,28,22)
    for i,(x,y) in enumerate(((-12,-3),(2,-6),(11,3),(-3,5))): cv.blit(pigeon((i+k)%3 if k==0 else [3,4,(i%2)+3][k] if k and i%2 else (i+k)%3),x,y)
    return cv
def firulais(k): return dog(0 if k==0 else k,k>0) if k<3 else dogsleep(k-3) if k<9 else dogscratch(k-9)
from extra import dog
# --- ground: tiles that meet pixel for pixel ------------------------------------------------------
def tile(fn):
    cv=Cv(54,28,27,14)                                  # one pixel wider all round, so no seam shows at any zoom
    for y in range(-14,14):
        for x in range(-27,27):
            A=(y+.5)+(x+.5)/2+12; B=(y+.5)-(x+.5)/2+12
            if -1<=A<25 and -1<=B<25: cv.px(x,y,fn(min(23,max(0,int(A))),min(23,max(0,int(B))),x,y))
    return cv
def grass(v):
    cv=tile(lambda a,b,x,y:C('leaf',2)); r=R(v*7+1)
    inside=lambda x,y,m=3:abs(x)/2+abs(y)<12-m
    for i in range(20):
        x,y=r.randrange(-22,20),r.randrange(-11,10)
        if inside(x,y) and inside(x+3,y): l=r.choice([3,3,1]); cv.h_(x,y,r.choice([2,3]),C('leaf',l)); l==3 and cv.px(x,y-1,C('leaf',3))
    for i in range([0,3,5,2][v]):
        x,y=r.randrange(-17,16),r.randrange(-8,8)
        if inside(x,y,4):
            c=['','gold','jaca','pink'][v]; cv.px(x,y,C(c,4 if c=='jaca' else 3)); cv.px(x+1,y,C(c,3)); c!='jaca' and cv.px(x,y+1,C('leaf',1))
    return cv
def acera(v):
    def f(a,b,x,y):
        if a==0 or (b==0 and a<12) or (b==12 and a>=12) or a==12: return C('walk',2)
        if (a in(1,13)): return C('walk',4)
        return C('walk',3)
    cv=tile(f); r=R(v+40)
    if v==1: [cv.px(x,y,C('walk',2)) for x,y in((-4,2),(-3,2),(-2,3),(-1,3),(0,4))]
    if v==2: [cv.px(r.randrange(-12,12),r.randrange(-5,6),C('jaca',4)) for _ in range(6)]
    if v==3: cv.ell(4,1,3.5,1.8,C('walk',2)); cv.ell(4,.6,2.5,1.2,C('walk',4))
    return cv
def calle(v):
    cv=tile(lambda a,b,x,y:C('road',2)); r=R(v+60)
    for i in range(3): x,y=r.randrange(-12,9),r.randrange(-5,6); cv.h_(x,y,r.choice([3,4]),C('road',3)); v and cv.h_(x+2,y+1,3,C('road',1))
    if v==1: cv.line(-10,1,-3,3,C('road',1)); cv.line(-3,3,3,1,C('road',1))
    if v==2: cv.ell(2,0,5,2.5,C('road',0)); cv.ell(2,-.5,4,1.8,C('road',3)); cv.h_(0,-1,5,C('road',1))
    if v==3: cv.poly([(-9,0),(-1,-4),(7,0),(-1,4)],C('road',1))
    return cv
def plaza(v):
    def f(a,b,x,y):
        t=(a//12+b//12)%2; c=C('walk',4) if t else C('stone',3)
        if a%12==0 or b%12==0: c=C('walk',2)
        elif a%12==1: c=C('walk',5) if t else C('stone',4)
        return c
    cv=tile(f)
    if v==2: cv.h_(-4,3,3,C('stone',2)); cv.h_(5,-3,2,C('walk',2))
    if v==3: [cv.px(x,y,C('jaca',4)) for x,y in((-6,1),(3,-4),(8,2),(-1,5))]
    return cv
def over(fn):
    cv=Cv(48,24,24,12)
    for y in range(-12,12):
        for x in range(-24,24):
            A=(y+.5)+(x+.5)/2+12; B=(y+.5)-(x+.5)/2+12
            if 0<=A<24 and 0<=B<24: cv.px(x,y,fn(A,B) or None)
    return cv
def curb(s):
    """s = the side where the road is: 0 +x, 1 +y, 2 -x, 3 -y."""
    def f(a,b): d=[24-a,24-b,a,b][s]; return C('walk',5) if d<1.7 else C('walk',1) if d<2.6 else C('walk',2) if d<3.4 else 0
    return over(f)
def gutter(s):
    def f(a,b): d=[24-a,24-b,a,b][s]; return C('road',0) if d<1.4 else C('road',1) if d<2.6 else 0
    return over(f)
def lane(ax): return over(lambda a,b:C('gold',2) if 11<=(b if ax==0 else a)<12.4 and 5<(a if ax==0 else b)<18 else 0)
def cebra(ax): return over(lambda a,b:C('white',3) if 4<(a if ax==0 else b)<20 and int((b if ax==0 else a)+1)%6<3 else 0)
def block(k):
    f=[lambda:fachada(5,62,58,'blue',3,2),lambda:fachada(12,60,60,'pink',3,2),lambda:deco(2,56,56),lambda:fachada(6,62,58,'gold',2,3),lambda:casona(7,60,60,'stone',4,'white','cafe','jaca'),lambda:obra(3,60,56),lambda:fachada(8,62,58,'leaf',3,3),lambda:fachada(9,62,58,'jaca',3,3),lambda:casona(1,64,60)][k]
    return f()
# --- the Insurgentes map ---------------------------------------------------------------------------
def casa(k):
    """Somebody else's house: shut, one or two floors, never in a club's colours."""
    base_,l,trim,fl=[('stone',4,'white',1),('gold',2,'white',0),('leaf',4,'white',0),('walk',4,'brick',1)][k]
    G,F=25,19; H=G+F*fl+5; cv,a,b=base(H+26); cv.top(a,b,W,W,H-4,rooft('brick' if k%2 else 'road',2)); parapet(cv,H,base_,l,trim)
    tinaco(cv,a+12,b+12,H-4,10,5); (gas if k%2 else antenna)(cv,a+31,b+10,H-4); fs=[]
    if k==2: line_of_clothes(cv,a+8,b+36,a+36,b+20,H+9,2)
    for side in'lr':
        f=Face(W,H,side); wall(f,base_,l,seed=k+20,rough=1); cornice(f,0,trim,3); under(f,5,2)
        if fl: [window(f,8+q*20,10,8,11,trim if trim!='brick' else 'white',3,['teal','wood'][k%2],False) for q in range(2)]
        f.rect(0,H-6,W,6,f.c(base_,l-2)); f.h_(0,H-7,W,f.c(base_,l-1))
        if side=='l': shutter(f,5,H-19,18,18,'white',2,['jaca','pink','teal','jaca'][k]); door(f,30,H-19,9,19,['teal','leaf','brick','wood'][k])
        else: window(f,9,H-19,8,11,'white',3,'wood',False); window(f,28,H-19,8,11,'white',3,'wood',False)
        fs.append(f)
    hang(cv,*fs,H)
    if fl:
        for q in(0,1): balcony(cv,'l',a,0,5+q*20,14,H-23,4,6,'pink' if q else 'gold',k+q)
    if k in(1,2): vines(cv,P(0,b,H)[0]-12,P(0,b,H)[1]+8,11,16,k+3,'jaca' if k==1 else 'pink')
    return cv
def brujas():
    """La Casa de las Brujas: red brick, and a pointed tower with a face. The windows really do look like eyes."""
    F=17; H=F*3+20; cv,a,b=base(H+44); cv.top(a,b,W,W,H-4,rooft('road',1)); parapet(cv,H,'brick',2,'stone'); fs=[]
    for side in'lr':
        f=Face(W,H,side); wall(f,'brick',2,seed=31,rough=.5); cornice(f,0,'stone',3); under(f,5,2)
        for y in range(8,H,4): f.h_(0,y,W,f.c('brick',1)) if y%8==0 else 0
        for fl in range(3):
            for q in((6,21) if side=='l' else (15,30)): window(f,q,10+F*fl,7,10,'stone',4,'wood',False)
        f.rect(0,H-17,W,17,f.c('stone',2)); f.h_(0,H-18,W,f.c('stone',4)); [f.h_(0,q,W,f.c('stone',1)) for q in range(H-13,H,4)]
        door(f,12,H-15,9,15,'wood',True,'stone') if side=='l' else [window(f,q,H-13,7,8,'stone',3,'wood',False) for q in(15,30)]
        fs.append(f)
    hang(cv,*fs,H)
    # steep gables on the roof
    for q in(8,24):
        for side in'lr':
            for i in range(13):
                t=13-abs(i-6)*2; x,y=P(a+q+i-4,0,H) if side=='l' else P(0,b+q+i-4+4,H)
                for j in range(max(0,t)): cv.px(x,y-j,C('brick',(3 if side=='l' else 2)-(j%4==3)))
                if t>0: cv.px(x,y-t,C('stone',4 if side=='l' else 3))
    # the corner tower
    x,y=P(-2,-2,0); cyl(cv,x,y-2,10,H+24,'brick',1,3)
    for j in range(12,H,8): [cv.px(x+q,y-j+round(4*(1-(q/10.5)**2)**.5),C('brick',1)) for q in range(-9,10)]
    for j in(16,F+16,F*2+16,F*3+16):
        for q,w in((-6,4),(1,4)): cv.rect(x+q-1,y-j-7,w+2,9,C('stone',4)); cv.rect(x+q,y-j-6,w,7,C('glow',1)); cv.h_(x+q,y-j-6,w,C('glow',0)); cv.v_(x+q+w//2,y-j-6,7,C('wood',1))
    top=y-H-26; cv.ell(x+.5,top,12.5,5.5,C('stone',3)); cv.ell(x+.5,top-1,11.5,4.8,C('road',1))
    for j in range(27):
        w=11*(1-j/27); [cv.px(x+q,top-j,C('teal',3 if q<-w*.45 else 2 if q<w*.1 else 1 if q<w*.6 else 0)) for q in range(-int(w),int(w)+1)]
        if j%5==4: [cv.px(x+q,top-j,C('teal',0 if q>0 else 1)) for q in range(-int(w),int(w)+1)]
    # the face: two dormers for eyes, a dark mouth
    for q in(-5,3): cv.rect(x+q-1,top-11,5,6,C('stone',4)); cv.rect(x+q,top-10,3,5,C('glow',1)); cv.px(x+q+1,top-13,C('stone',4)); cv.h_(x+q,top-12,3,C('stone',3))
    cv.rect(x-2,top-3,5,3,INK); cv.v_(x,top-33,7,C('gold',2)); cv.px(x,top-34,C('gold',4)); return cv
def estacion():
    """Metro Insurgentes: a low round drum of carved stone in the middle of its own sunken plaza."""
    cv=Cv(150,130,75,96); cyl(cv,0,0,46,4,'walk',1,5,C('walk',4)); cyl(cv,0,-4,42,20,'stone',1,4)
    e=lambda q,r=42:round(r/2*(1-(q/(r+.4))**2)**.5)
    rows=['....##....','.########.','.#..##..#.','.#.####.#.','.#..##..#.','.########.','..#....#..','.###..###.']; alt=['#......#..','##....##..','.######...','..#..#....','.######...','##.##.##..','#..##..#..','...##.....']
    for q in range(-40,41):                                          # carved panels, two patterns by turns
        u=int(np.arcsin(max(-1,min(1,q/42)))/pi*92)+46; col=u%11; pat=rows if (u//11)%2 else alt; l=4 if q<-15 else 3 if q<14 else 2
        for j in range(8):
            if col<10 and pat[j][col]=='#': cv.px(q,-22+e(q)+j+5,C('stone',l+1));
        cv.px(q,-24+e(q)+5,C('stone',l-1)); cv.px(q,-24+e(q)+15,C('stone',l-1)); cv.px(q,-24+e(q)+1,C('gold',2)); cv.px(q,-24+e(q)+2,C('gold',1))
    for q0,q1 in((-9,9),(-33,-25),(25,33)):                           # ways in
        for q in range(q0,q1+1): [cv.px(q,-4+e(q)-j,INK if j>1 else C('ink',1)) for j in range(11)]; cv.px(q,-4+e(q)-11,C('stone',5))
    cv.ell(.5,-24,42.5,21.5,C('stone',3)); cv.ell(.5,-25,41,20.5,C('stone',5)); cv.ell(.5,-25,36,18,C('stone',4)); cv.ell(.5,-25,35,17.4,C('walk',4))
    for k in range(16): t=k/16*2*pi; cv.line(np.cos(t)*18,-25+np.sin(t)*9,np.cos(t)*34,-25+np.sin(t)*17,C('walk',3))
    cyl(cv,0,-25,17,7,'stone',1,5,C('stone',5)); cv.ell(.5,-32,14.5,7,C('glass',1)); cv.ell(.5,-33,13,6,C('glow',1)); [cv.line(np.cos(t)*0,-33,np.cos(t)*13,-33+np.sin(t)*6,C('white',3)) for t in np.arange(0,2*pi,pi/4)]
    # its name in orange, and the big M
    cv.rect(-1,-76,3,44,C('road',1)); cv.v_(-1,-76,44,C('road',3)); cv.rect(-9,-94,19,20,C('gold',2)); cv.h_(-9,-94,19,C('gold',3)); cv.v_(9,-94,20,C('gold',1)); cv.h_(-9,-75,19,C('gold',0))
    M=["#.....#","##...##","###.###","#.###.#","#..#..#","#.....#","#.....#","#.....#"]; [cv.rect(-6+i*2-(i>3)*1+0,-90+j,2,1,C('lamp',1)) for j,r_ in enumerate(M) for i,c in enumerate(r_) if c=='#']
    n='INSURGENTES'; w=tw(n); cv.rect(-w//2-4,-73,w+9,11,C('gold',1)); cv.rect(-w//2-3,-72,w+7,9,C('gold',2)); text(cv,-w//2+1,-70,n,C('lamp',1)); return cv
def estatua():
    """The square's statue on its round pool. The real one is a David; ours keeps a coat on, it gets cold at night."""
    cv=Cv(70,90,35,72); cyl(cv,0,0,21,5,'stone',1,5,C('stone',5)); cv.ell(.5,-5,18.5,9,lambda x,y:C('wave',int(((x*x+(2*(y+5))**2)**.5)/2.6)%6)); cyl(cv,0,-4,7,15,'stone',1,5,C('stone',5))
    w=lambda l:C('white',l); y=-20
    cv.rect(-4,y-13,3,13,w(3)); cv.v_(-4,y-13,13,w(4)); cv.rect(1,y-13,3,13,w(2)); cv.rect(-5,y-1,4,2,w(4)); cv.rect(1,y-1,5,2,w(3))
    cv.poly([(-6,y-25),(5,y-25),(5,y-8),(-7,y-8)],w(3)); cv.v_(-6,y-24,15,w(4)); cv.v_(-3,y-24,15,w(4)); cv.v_(4,y-24,16,w(1)); cv.v_(1,y-22,14,w(2)); cv.h_(-7,y-8,12,w(1))
    cv.line(5,y-24,8,y-17,w(2),2); cv.line(8,y-17,6,y-12,w(2),2); cv.line(-6,y-24,-9,y-18,w(4),2); cv.line(-9,y-18,-5,y-25,w(3),2)
    cv.blob(0,y-30,4.6,5,'white',1,4); cv.ell(0,y-33,5,3.4,w(2)); [cv.px(q,y-34+(q%2),w(4)) for q in range(-4,4)]; cv.px(1,y-29,w(1)); cv.px(-2,y-29,w(1)); cv.outline(); return cv
def media(s):
    """Half a tile of road, for avenues that cut across the grid. s = the corner where the road is: 0 +x+y, 1 +y-x, 2 -x-y, 3 -y+x."""
    cv=Cv(54,28,27,14)                                  # as wide as a whole tile, so it covers the sidewalk's own rim
    for y in range(-14,14):
        for x in range(-27,27):
            a=(y+.5)+(x+.5)/2+12; b=(y+.5)-(x+.5)/2+12; d=[a+b-24,b-a,24-a-b,a-b][s]/1.414; inside=0<=a<24 and 0<=b<24
            if d>=0 and -1.5<=a<25.5 and -1.5<=b<25.5: cv.px(x,y,C('road',0 if d<1.2 else 1 if d<2.2 else 2))
            elif inside and d>-2.4: cv.px(x,y,C('walk',5 if d>-1.6 else 1))
    return cv
# --- who passes by ---------------------------------------------------------------------------------
def with_seller(stand,who,over=None):
    """The stand with its person behind it, one drawing per frame of what they do."""
    import cast
    o=[]
    for person,_ in cast.anims(who)['act' if who=='marchanta' else 'idle']:
        cv=Cv(150,140,75,100); x,y=P(0,-20); cv.blit(person,x,y); cv.blit(stand,0,0)
        if over: cv.blit(over,0,-41); cv.v_(6,-38,6,INK); cv.rect(4,-32,4,4,C('lamp',0)); cv.rect(5,-31,2,2,C('lamp',1))    # one bare bulb
        o.append(cv)
    return o
def bellman():
    import cast
    a=cast.anims('campanero'); o=[]; names=[]
    for n in('walk','back','act'):
        for i,(c,_) in enumerate(a[n]): o.append(c); names.append('%s_%d'%(n,i))
    return o,names
TRUCK={'se':('a',1),'nw':('a',-1),'sw':('b',1),'ne':('b',-1)}
# --- the list -------------------------------------------------------------------------------------
B=dict(roma_command_post=vecindad_,barracks=cantina,depot=bodega,housing=azotea,registry=notaria,talavera=muro,bocina=bocinas)
WORKS=('roma_command_post','barracks','depot','registry')
def moved(fn,c,k):
    global T
    T=k; out=fn(c,k); T=None; return out
def beats(f,works):
    """The still picture and every beat of it, with the same lights on. [(picture, beat)]"""
    global T,BUSY
    lit=HOME.getstate(); o=[(f(),None)]; after=HOME.getstate()
    for busy in(False,True)[:1+works]:
        for k in range(BEATS): HOME.setstate(lit); T,BUSY=k,busy; o.append((f(),k))
    T,BUSY=None,False; HOME.setstate(after); return o
def catalogue():
    """id -> (frames, frame names, ground shadow: half width of its diamond, 0 for none)"""
    o={}
    for n,f in B.items():
        cs=beats(f,n in WORKS); names=['idle']+['calm_%d'%k for k in range(BEATS)]+['busy_%d'%k for k in range(BEATS if n in WORKS else 0)]
        for tail,fn in(('',lambda c,k:c),('_d1',lambda c,k:damage(c,1)),('_d2',lambda c,k:damage(c,2))): o['building_%s%s'%(n,tail)]=([moved(fn,c,k) for c,k in cs],names,W)
        o['building_%s_fall'%n]=([fall(damage(cs[0][0],1),k) for k in range(6)],['f%d'%k for k in range(6)],0)
    for k in range(3): o['building_site_%d'%k]=([c for c,_ in beats(lambda:obra_(k),False)],['idle']+['calm_%d'%q for q in range(BEATS)],W) if k==2 else ([obra_(k)],None,W)
    m=beats(monumento,False); o['building_wonder']=([c for c,_ in m],['idle']+['calm_%d'%k for k in range(BEATS)],W); o['building_wonder_fall']=([fall(m[0][0],k) for k in range(6)],['f%d'%k for k in range(6)],0)
    for n,f,k_ in(('smoke',smoke,8),('dust',dust,7),('puff',puff,5),('copies',copy_,6)): o['fx_'+n]=([f(k) for k in range(k_)],['f%d'%k for k in range(k_)],0)
    o['prop_lot']=([lote_()],None,W); o['prop_rubble']=([cascajo()],None,0); o['prop_cibeles']=([cibeles_()],None,0); o['prop_plaza_medallion']=([medallon()],None,0)
    for n,f in dict(site_comida=tacos,site_materiales=ladrillos,site_varos=cajero,site_terrenos=terreno,food_field=milpa,owned_flowers=flores,barricade=barrera,metro=metro,cone=cono,stand=puesto_,lamp=lamp).items(): o['prop_'+n]=([f()],None,{'site_comida':16,'site_materiales':17,'site_varos':12,'metro':22,'owned_flowers':9,'stand':20,'lamp':4}.get(n,0))
    o['prop_jacaranda']=(tree('jaca',3,.8,1),None,13); o['prop_tree']=(tree('leaf',5,.75,1),None,13)
    for v in range(4): o['prop_march_%d'%v]=([marcha(v)],None,0); o['prop_table_%d'%v]=([mesa(v)],None,8)
    for k in range(9): o['prop_block_%d'%k]=([block(k)],None,0)
    for k in('taxi','pesero','vocho','auto'):
        for ax in'ab': o['car_%s_%s'%(k,ax)]=([car(ax,1,k)],None,0)
    for n,f in dict(tlacuache=tlacuache,palomas=palomas).items(): o['critter_'+n]=([f(k) for k in range(3)],['idle','walk_a','walk_b'],0)
    o['critter_firulais']=([firulais(k) for k in range(11)],['idle','walk_a','walk_b']+['sleep_%d'%k for k in range(6)]+['scratch_0','scratch_1'],0)
    for k in('gas','fierro','basura'):
        for way,(ax,d) in TRUCK.items(): o['prop_truck_%s_%s'%(k,way)]=([truck(ax,d,k)],None,0)
        for way,d in(('e',1),('w',-1)): o['prop_truck_%s_%s'%(k,way)]=([truckside(k,d)],None,0)
        for way,d in(('s',1),('n',-1)): o['prop_truck_%s_%s'%(k,way)]=([truckfront(k,d)],None,0)
    for n,c in dict(tortas=with_seller(tortas(),'tortero'),quesas=with_seller(quesas(),'marchanta',tarp('blue','teal',44,26))).items(): o['prop_stand_'+n]=(c,['f%d'%i for i in range(len(c))],26)
    c,names=bellman(); o['prop_bellman']=(c,names,0)
    for n,f in dict(grass=grass,sidewalk=acera,asphalt=calle,plaza=plaza).items():
        for v in range(4): o['terrain_%s_%d'%(n,v)]=([f(v)],None,0)
    for s in range(4): o['terrain_curb_%d'%s]=([curb(s)],None,0); o['terrain_gutter_%d'%s]=([gutter(s)],None,0)
    for s in range(4): o['terrain_half_%d'%s]=([media(s)],None,0); o['prop_house_%d'%s]=([casa(s)],None,W)
    o['prop_brujas']=([brujas()],None,W); o['prop_station']=([estacion()],None,0); o['prop_statue']=([estatua()],None,0)
    for ax in(0,1): o['terrain_lane_%d'%ax]=([lane(ax)],None,0); o['terrain_zebra_%d'%ax]=([cebra(ax)],None,0)
    return o
LUT=np.array(PAL,np.uint8)
def rgba(cs,sh):
    """All frames on one canvas around the pivot; the shadow is the only see-through thing in the game's art. Alpha also says what glows (px.tag)."""
    x0=max(c.ox-np.nonzero(c.p.any(0))[0][0] for c in cs); x1=max(np.nonzero(c.p.any(0))[0][-1]+1-c.ox for c in cs); y0=max(c.oy-np.nonzero(c.p.any(1))[0][0] for c in cs); y1=max(np.nonzero(c.p.any(1))[0][-1]+1-c.oy for c in cs)
    if sh: x0,x1,y1=max(x0,sh+4),max(x1,sh+14),max(y1,6 if sh<W else 5)
    x0,y0,x1,y1=[max(int(v),1) for v in(x0,y0,x1,y1)]; out=[]
    for c in cs:
        im=np.zeros((y0+y1,x0+x1,4),np.uint8)
        if sh:
            for y in range(y0+y1):
                for x in range(x0+x1):
                    X,Y=x-x0+.5,y-y0+.5
                    if sh==W: hit=abs(X-5)/2+abs(Y+W/2-1)<W/2+3
                    else: hit=((X-3)/(sh+2))**2+((Y+0)/((sh+2)/2))**2<1
                    if hit: im[y,x]=(27,16,40,88)
        ys,xs=np.nonzero(c.p); im[ys-c.oy+y0,xs-c.ox+x0,:3]=LUT[c.p[ys,xs]]; im[ys-c.oy+y0,xs-c.ox+x0,3]=tag(c.p)[ys,xs]; out.append(im)
    return np.concatenate(out,1),(x0+x1,y0+y1),(x0,y0)
def write(game):
    from PIL import Image
    G=game+'/assets/'; os.makedirs(G+'render/pixel',exist_ok=True); A=[]
    from relieve import catalogue_cu
    from castillo import catalogue_castle
    from xochimilco import catalogue_canals
    from campana import catalogue_campaign
    from fiestas import catalogue_events
    from intro import catalogue_intro
    flat=catalogue_campaign(); solid={**catalogue(),**catalogue_cu(),**catalogue_castle(),**catalogue_events(),**catalogue_canals()}
    flat.update(catalogue_intro())                               # last: which windows are lit at night follows the order they are drawn in
    from clubes import catalogue_clubs
    from lluvia import catalogue_rain
    solid.update(catalogue_rain())
    from ajolote import catalogue_axolotl
    solid.update(catalogue_axolotl())
    clubs=catalogue_clubs(sys.modules[__name__])                 # and these after it, for the same reason
    for n,(cs,names,sh,*kind) in {**solid,**flat,**clubs}.items():
        if n in flat: im=np.concatenate([np.dstack([LUT[c.p],np.where(c.p>0,254,0).astype(np.uint8)]) for c in cs],1); size,piv=(cs[0].w,cs[0].h),(0,0)
        else: im,size,piv=rgba(cs,sh)
        if kind:                                                     # many pieces: rows of twenty, so no phone meets a picture too wide for it
            w,h=size; n_=len(cs); im=np.concatenate([np.pad(im[:,r*20*w:(r+1)*20*w],((0,0),(0,max(0,20*w-im[:,r*20*w:(r+1)*20*w].shape[1])),(0,0))) for r in range((n_+19)//20)])
        p='render/pixel/px_%s.png'%n; Image.fromarray(im,'RGBA').save(G+p,optimize=True)
        A.append(dict(id='px_'+n,category=n.split('_')[0],path='res://assets/'+p,canvas=list(size),pivot=[int(v) for v in piv],rights='project-original-procedural',runtime_use='match',export_sha256=hashlib.sha256(open(G+p,'rb').read()).hexdigest(),export_recipe='art/pixel/juego.py',**({'frames':names} if names else {}),**({'pieces':True} if kind else {}),**({'on_demand':True} if n in clubs else {})))
    d=json.load(open(G+'pixel-pack.json')); d['assets']=[a for a in d['assets'] if a['export_recipe']!='art/pixel/juego.py']+A; json.dump(d,open(G+'pixel-pack.json','w'),separators=(',',':')); print(len(A),'sprites',sum(os.path.getsize(G+a['path'][13:]) for a in A)//1024,'KB')
def see(path):
    from PIL import Image
    im=Image.new('RGBA',(1000,1500),(120,150,96,255)); x=y=h=0
    for n,(cs,names,sh) in catalogue().items():
        a,_,_=rgba(cs,sh); p=Image.fromarray(a,'RGBA')
        if x+p.width>1000: x=0; y+=h+3; h=0
        im.paste(p,(x,y),p); x+=p.width+3; h=max(h,p.height)
    im=im.crop((0,0,1000,y+h)); im.resize((2000,(y+h)*2),0).save(path)
if __name__=='__main__': see(sys.argv[2]) if sys.argv[1]=='--ver' else write(sys.argv[1])
