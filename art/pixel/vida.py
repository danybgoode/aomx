"""The street's own soundtrack: gas, scrap and garbage trucks, two food stands, an empty lot, yellow dogs."""
from street import *
from math import sin,cos,pi
def gasbottle(cv,x,y):
    cv.rect(x-3,y-9,7,9,C('white',2)); cv.h_(x-2,y-10,5,C('white',4)); cv.v_(x-3,y-8,8,C('white',3)); cv.v_(x-2,y-9,9,C('white',4)); cv.v_(x-1,y-9,9,C('white',3)); cv.v_(x+3,y-8,8,C('white',0)); cv.v_(x+2,y-9,9,C('white',1)); cv.h_(x-3,y-5,7,C('white',1)); cv.h_(x-2,y,5,C('white',0))
    cv.h_(x-1,y-13,3,C('road',4)); cv.px(x-2,y-12,C('road',3)); cv.px(x+2,y-12,C('road',3)); cv.px(x-2,y-11,C('road',2)); cv.px(x+2,y-11,C('road',2)); cv.px(x,y-12,C('gold',3)); cv.px(x,y-11,C('gold',1))
def horn(cv,x,y,d=1):
    """The loudspeaker: older than the truck, louder than the law."""
    cv.rect(x-3 if d>0 else x+1,y-3,3,4,C('road',2)); 
    for i in range(5): X=x+i*d; cv.v_(X,y-1-i,2+i*2-1,C('white',4 if i<4 else 2))
    cv.v_(x+5*d,y-5,8,C('white',1))
def truck(axis='a',dr=1,kind='gas'):
    cv=Cv(130,110,65,74); L,W=62,24; hl,hw=L//2,W//2; A=axis=='a'
    cab,cl={'gas':('white',(4,3,2)),'fierro':('blue',(3,2,1)),'basura':('gold',(3,2,1))}[kind]
    def at(l,w,z): return P(l*dr,w,z) if A else P(w,l*dr,z)
    def bx(l,w,z,dl,dw,h,ramp,lv):
        l0=l if dr>0 else -l-dl
        if A: cv.box(l0,w,z,dl,dw,h,ramp,lv)
        else: cv.box(w,l0,z,dw,dl,h,ramp,lv)
    def side(l,dl,h,z,fn):
        f=Face(dl,h,'l' if A else 'r'); fn(f); l0=l if dr>0 else -l-dl
        if A: cv.left(f,l0,hw,z)
        else: cv.right(f,hw,l0+dl,z)
    def end(l,h,z,fn,w=W):
        f=Face(w,h,'r' if A else 'l'); fn(f)
        if A: cv.right(f,l,w//2,z)
        else: cv.left(f,-(w//2),l,z)
    def words(l,dl,u,z,t,c,sh=None):
        l0=l if dr>0 else -l-dl
        if A: itext(cv,'l',l0,hw,u,z,t,c,sh)
        else: itext(cv,'r',hw,l0+dl,u,z,t,c,sh)
    def cabin():
        bx(hl-20,-hw,4,20,W,12,cab,cl); bx(hl-18,-hw+1,16,14,W-2,11,cab,cl)
        side(hl-20,20,12,16,lambda f:(f.rect(0,0,20,12,f.c(cab,cl[1])),f.h_(0,0,20,f.c(cab,cl[0])),f.v_(4,0,11,f.c(cab,max(0,cl[1]-1))),f.v_(16,0,11,f.c(cab,max(0,cl[1]-1))),f.h_(0,11,20,INK),f.h_(7,3,3,INK)))
        side(hl-18,14,11,27,lambda f:(f.rect(0,0,14,11,f.c(cab,cl[1])),glass(f,2,2,10,7)))
        if dr>0:
            end(hl-4,11,27,lambda f:(f.rect(0,0,W-2,11,f.c(cab,cl[1])),glass(f,2,2,W-6,8)),W-2)
            end(hl,12,16,lambda f:(f.rect(0,0,W,12,f.c(cab,cl[1])),f.h_(0,0,W,f.c(cab,cl[0])),f.rect(2,3,4,4,C('lamp',1)),f.rect(W-6,3,4,4,C('lamp',1)),f.rect(8,3,W-16,5,INK),f.h_(8,5,W-16,f.c('white',2)),f.rect(0,9,W,2,f.c('white',2)),f.h_(0,11,W,INK)))
            if kind=='basura': x,y=at(hl+1,0,9); cv.ell(x,y,4,4,C('wood',3)); cv.ell(x+.5,y-5,3,2.8,C('wood',3)); cv.px(x-2,y-8,C('wood',2)); cv.px(x+2,y-8,C('wood',2)); cv.px(x-1,y-5,INK); cv.px(x+1,y-5,INK)
        if kind=='fierro': x,y=at(hl-11,0,28); horn(cv,x,y-3,1 if (A and dr>0) or (not A and dr<0) else -1)
    def bed():
        if kind=='basura':
            bx(-hl,-hw,4,40,W,30,'white',(4,3,2))
            side(-hl,40,30,34,lambda f:(f.rect(0,0,40,30,f.c('white',3)),f.rect(0,0,40,3,f.c('white',4)),f.rect(0,17,40,9,f.c('leaf',2)),f.h_(0,16,40,f.c('gold',3)),[f.v_(x,3,13,f.c('white',2)) for x in(9,19,29)],f.h_(0,29,40,INK)))
            words(-hl,40,5,27,'BASURA',C('leaf',1 if A else 0))
            for i,(l,c) in enumerate(((-24,'ink'),(-14,'jaca'),(-2,'ink'))): x,y=at(l,hw,12); cv.blob(x,y+2,4,5,'road' if c=='ink' else 'blue',0,3); cv.px(x,y-3,C('red',2))
            if dr<0: end(hl,30,34,lambda f:(f.rect(0,0,W,30,f.c('white',2)),f.rect(3,6,W-6,17,INK),f.rect(5,14,6,8,f.c('road',2)),f.rect(11,16,7,6,f.c('blue',2)),f.rect(6,11,5,4,f.c('gold',2)),[f.rect(x,24,3,3,C('red',2)) for x in(1,W-4)],f.h_(0,29,W,INK)))
            else: pass
            x,y=at(-16,-2,34); cv.blob(x,y-1,7,3,'wood',1,3); cv.rect(x+5,y-9,2,8,C('wood',2)); cv.rect(x-8,y-5,6,4,C('pink',2))      # a chair leg, a box: today's finds
        else:
            bx(-hl,-hw,4,42,W,8,cab if kind=='fierro' else 'red',cl if kind=='fierro' else (2,2,1))
            it=[(l,w) for l in(-26,-18,-10,-2,6) for w in(-7,0,7)]
            if kind=='gas':
                for l,w in sorted(it,key=lambda q:(q[0]*dr+q[1])): gasbottle(cv,*at(l,w,11))
                for l in range(-hl,hl-20,2): x,y=at(l,hw-1,19); cv.px(x,y,C('red',3)); cv.px(x+1,y,C('red',2))
                side(-hl,42,8,12,lambda f:(f.rect(0,0,42,8,f.c('red',2)),f.h_(0,0,42,f.c('red',3)),f.h_(0,7,42,INK)))
                words(-hl,42,15,11,'GAS',C('white',4))
            else:
                P1=[(lambda:bx(-hl+2,-9,12,12,14,22,'white',(4,3,2)),-hl+8),(lambda:bx(-hl+17,-8,12,11,11,12,'white',(3,2,1)),-hl+22),(lambda:bx(-hl+30,-10,12,5,20,24,'pink',(4,4,3)),-hl+32),(lambda:bx(-hl+36,-10,12,4,20,19,'blue',(4,4,3)),-hl+38)]
                for f,_ in (P1 if dr>0 else P1[::-1]): f()
                x,y=at(-hl+22,-3,25); cv.line(x-5,y,x+5,y-5,C('road',4)); cv.ell(x+3,y-3,4,4,C('road',1)); cv.ell(x+3,y-3,2.4,2.4,C('white',2))      # bicycle, retired
                l0=-hl+30; 
                for k in range(3): x,y=at(l0+2,hw-3,17+k*7); cv.h_(x-1,y,3,C('jaca',3))
                side(-hl,42,8,12,lambda f:(f.rect(0,0,42,8,f.c('blue',2)),f.h_(0,0,42,f.c('blue',3)),f.rect(6,2,9,4,f.c('brick',2)),f.rect(29,3,7,3,f.c('brick',3)),f.h_(0,7,42,INK)))
            if dr<0: end(hl,8,12,lambda f:(f.rect(0,0,W,8,f.c('red' if kind=='gas' else 'blue',2)),f.rect(1,3,3,3,C('red',3)),f.rect(W-4,3,3,3,C('red',3)),f.rect(8,2,8,4,f.c('white',4)),f.h_(0,7,W,INK)))
    if dr>0: bed(); cabin()
    else: cabin(); bed()
    for l in(-hl+10,hl-11):
        x,y=at(l,hw,0); y-=2; cv.ell(x+.5,y,4.2,5,INK); cv.ell(x+.5,y,2.1,2.6,C('white',2)); cv.px(x,y,C('white',4))
    cv.outline(); return cv
def truckside(kind,dr=1):
    cv=Cv(120,84,60,70); L=80; h=40; cab,m={'gas':('white',4),'fierro':('blue',3),'basura':('gold',3)}[kind]
    if kind=='basura':
        cv.rect(-h,-46,54,8,C('white',4)); cv.rect(-h,-38,54,33,C('white',3)); [cv.v_(x,-37,16,C('white',2)) for x in(-27,-14,-1)]; cv.rect(-h,-18,54,10,C('leaf',2)); cv.h_(-h,-19,54,C('gold',3)); o=Cv(60,20); text(o,2,2,'BASURA',C('leaf',1)); cv.blit(o if dr>0 else flip0(o),-26,-31)
        for x in(-34,-20): cv.blob(x,-9,4,5,'road',0,3)
    elif kind=='gas':
        for w in(0,1):
            for x in range(-h+5,12,9): gasbottle(cv,x+w*3,-15+w*3)
        cv.h_(-h,-22,54,C('red',3)); cv.rect(-h,-14,54,9,C('red',2)); cv.h_(-h,-14,54,C('red',3)); o=Cv(30,12); text(o,2,2,'GAS',C('white',4)); cv.blit(o if dr>0 else flip0(o),-22,-14)
    else:
        cv.rect(-h+3,-38,13,26,C('white',4)); cv.v_(-h+15,-38,26,C('white',2)); cv.h_(-h+3,-28,13,C('white',2)); cv.v_(-h+13,-35,5,C('road',2)); cv.rect(-h+19,-27,13,14,C('white',3)); cv.ell(-h+25.5,-20,4,4,C('glass',1)); cv.rect(-h+35,-40,7,28,C('pink',4)); cv.rect(-h+43,-34,6,22,C('blue',4)); [cv.h_(-h+35,y,7,C('jaca',3)) for y in(-36,-30,-24,-18)]; cv.ell(-h+26,-31,5,5,C('road',1)); cv.ell(-h+26,-31,3.4,3.4,C('white',2))
        cv.rect(-h,-14,54,9,C('blue',2)); cv.h_(-h,-14,54,C('blue',3)); cv.rect(-h+8,-12,10,4,C('brick',2)); horn(cv,26,-34)
    cv.rect(15,-30,18,16,C(cab,m)); cv.rect(15,-16,25,11,C(cab,m-1)); cv.h_(15,-16,25,C(cab,m)); f=Face(13,9,'l'); glass(f,0,0,13,9); cv.blit(f,18,-27); cv.v_(17,-14,8,C(cab,m-2)); cv.rect(38,-13,3,4,C('lamp',1)); cv.h_(-h,-5,L,INK); cv.rect(-h,-12,2,4,C('red',2))
    for x in(-h+13,h-13): cv.ell(x+.5,-5,5.6,5.6,INK); cv.ell(x+.5,-5,3,3,C('white',2)); cv.px(x,-6,C('white',4))
    cv.outline(); return cv if dr>0 else flipcv(cv)
def flipcv(c): o=Cv(c.w,c.h,c.w-1-c.ox,c.oy); o.p=c.p[:,::-1].copy(); return o
def flip0(c): o=Cv(c.w,c.h); o.p=c.p[:,::-1].copy(); return o
def truckfront(kind,to=1):
    cv=Cv(70,96,35,78); h=16; W=32; cab,m={'gas':('white',4),'fierro':('blue',3),'basura':('gold',3)}[kind]
    for x in(-h+1,h-7): cv.rect(x,-5,6,7,INK)
    if kind=='basura': cv.rect(-h,-62,W,34,C('white',4)); cv.rect(-h,-44,W,40,C('white',3)); cv.blob(-4,-62,8,4,'wood',1,3)
    elif kind=='gas':
        for j in range(3):
            for i in range(4): gasbottle(cv,-11+i*7,-34+j*7)
        cv.rect(-h,-20,W,16,C('red',2))
    else: cv.rect(-h+2,-58,12,30,C('white',4)); cv.rect(-1,-56,15,24,C('pink',4)); [cv.h_(-1,y,15,C('jaca',3)) for y in(-52,-46,-40)]; cv.rect(-h,-30,W,26,C('blue',2)); 
    if to>0:
        cv.rect(-h+2,-36,W-4,18,C(cab,m)); f=Face(W-8,9,'l'); glass(f,0,0,W-8,9); cv.blit(f,-h+4,-32); cv.rect(-h,-20,W,16,C(cab,m-1)); cv.h_(-h,-20,W,C(cab,m)); cv.rect(-h+9,-15,W-18,5,INK)
        for x in(-h+3,h-7): cv.rect(x,-15,4,4,C('lamp',1))
        if kind=='fierro': horn(cv,-2,-40)
        if kind=='basura': cv.ell(.5,-12,4,4.4,C('wood',3)); cv.ell(.5,-17,3,3,C('wood',3)); cv.px(-1,-17,INK); cv.px(1,-17,INK); cv.px(-2,-20,C('wood',2)); cv.px(2,-20,C('wood',2))
    else:
        if kind=='basura': cv.rect(-h+4,-38,W-8,24,INK); cv.rect(-h+7,-24,8,10,C('road',2)); cv.rect(0,-20,9,6,C('blue',2)); cv.rect(-h+9,-29,6,5,C('gold',2)); cv.rect(-h,-12,W,8,C('leaf',2))
        for x in(-h+2,h-5): cv.rect(x,-11,3,4,C('red',3))
        cv.rect(-5,-10,10,4,C('white',4))
    cv.h_(-h,-6,W,C('white',2)); cv.h_(-h,-5,W,INK); cv.outline(); return cv
def quesas():
    """Quesadilla stand: a griddle on a steel drum, blue tarp, and the city's oldest argument in writing."""
    cv=Cv(110,110,54,78)
    for a,b in((-20,-11),(20,-11)): x,y=P(a,b); cv.v_(x,y-44,45,C('white',2))
    cv.box(-20,-8,0,40,15,16,'pink',(3,2,1)); f=Face(40,16,'l'); f.rect(0,0,40,16,f.c('white',4))
    for j in range(16):
        for i in range(40):
            if (i//3+j//3)%2: f.px(i,j,f.c('pink',2 if j<11 else 1))
    cv.left(f,-20,7,16)
    cv.top(-20,-8,40,15,16,C('white',3)); x,y=P(4,-1,17); cv.ell(x,y,15,7.4,C('road',0)); cv.ell(x,y-1,14,6.6,C('road',2)); cv.ell(x,y-1,14,6.6,lambda X,Y:C('road',2 if (X-x)+(Y-y)*2>-9 else 3))
    for dx,dy,r in((-7,-2,'gold'),(1,-4,'gold'),(8,-1,'blue'),(-1,1,'blue')): cv.ell(x+dx,y+dy,4,2.3,C(r,2 if r=='gold' else 1)); cv.h_(x+dx-2,y+dy-2,4,C(r,3)); cv.h_(x+dx-2,y+dy+1,5,C('gold',4))
    x,y=P(-14,-1,17); cv.ell(x,y-2,7,4,C('wood',2)); cv.ell(x,y-4,6,3,C('white',4)); cv.ell(x,y-4,4,2,C('stone',5)); 
    for i,(c) in enumerate(('red','leaf')): x,y=P(16,4-i*5,17); cv.rect(x-2,y-4,5,4,C(c,2)); cv.h_(x-2,y-5,5,C(c,3)); cv.px(x+1,y-6,C('white',4))
    x,y=P(-20,8,0); cv.rect(x-4,y-14,39,16,C('wood',4)); cv.h_(x-4,y+1,39,C('wood',2)); cv.h_(x-4,y-14,39,C('stone',5)); text(cv,x-2,y-12,'CON QUESO',C('red',1)); text(cv,x+5,y-5,'5 MAS',C('red',1))
    cv.outline(); return cv
def tortas():
    """RICAS TORTAS. That is the whole brand book."""
    cv=Cv(130,130,64,92)
    cv.box(-26,-9,0,52,19,20,'white',(4,3,2)); f=Face(52,20,'l'); f.rect(0,0,52,20,f.c('white',3)); f.rect(0,0,52,2,f.c('white',4)); f.rect(3,4,46,12,f.c('red',2)); f.rect(4,5,44,10,f.c('gold',3)); 
    for x,c in((9,'wood'),(23,'wood'),(37,'wood')): f.rect(x-4,8,11,2,f.c('wood',3)); f.h_(x-3,7,9,f.c('wood',4)); f.h_(x-4,10,11,f.c('leaf',3)); f.h_(x-4,11,11,f.c('red',2)); f.rect(x-4,12,11,2,f.c('wood',2))
    cv.left(f,-26,10,20); cv.top(-26,-9,52,19,20,C('white',3))
    for a,b in((-26,-9),(25,-9),(25,9),(-26,9)): x,y=P(a,b,20); cv.v_(x,y-24,25,C('white',2 if b<0 else 4))
    for i in range(9):
        a=-20+(i%5)*6+(i//5)*3; x,y=P(a,-3,21+(i//5)*3); cv.blob(x,y-1,4,2.6,'wood',2,4); cv.h_(x-1,y-2,3,C('wood',2))
    x,y=P(16,-1,21); cv.ell(x,y,9,4.4,C('road',1)); cv.ell(x,y-1,8,3.6,C('road',2)); cv.rect(x-4,y-3,7,2,C('brick',3)); cv.rect(x+1,y-1,4,2,C('gold',4))
    cv.box(-28,-11,43,56,23,13,'gold',(4,3,2)); itext(cv,'l',-28,12,4,52,'RICAS TORTAS',C('red',1)); itext(cv,'r',28,12,3,52,'TODO',C('red',1))
    awning(cv,'l',-28,12,0,56,43,8,5,'red','gold',4); cv.outline(); return cv
def lote():
    """The empty lot: the ghost of a house on the neighbour's wall, weeds, and a sentence in red paint."""
    cv=Cv(200,190,100,120); W,D=84,68; r=R(7)
    f=Face(W,64,'l'); wall(f,'brick',2,seed=5,rough=1.4)
    f.poly([(8,64),(8,20),(26,8),(44,20),(44,64)],f.c('teal',3)); f.rect(8,40,36,2,f.c('stone',1)); f.rect(12,24,9,12,f.c('pink',3)); 
    for k in range(6): f.rect(46+k*5,58-k*6,5,6+k*6,f.c('brick',3 if k%2 else 2)); f.h_(46+k*5,58-k*6,5,f.c('stone',4))
    talavera(f,26,42,16,12)
    cv.left(f,-W//2,-D//2,64); g=Face(D,52,'r'); wall(g,'stone',3,seed=8,rough=1.2); g.rect(8,14,28,20,g.c('gold',3)); g.rect(9,15,26,18,g.c('gold',2)); text(g,12,19,'SE',g.c('white',4)); text(g,12,26,'RENTA',g.c('white',4)); 
    for i in range(D): 
        col=g.p[:,i]; a,b=-W//2,D//2-i; x=a-b; y0=(a+b)//2-52
        for j in np.nonzero(col)[0]: cv.px(x,y0+j,SHADE[col[j]])
    cv.top(-W//2,-D//2,W,D,0,lambda a,b:C('wood',2 if (int(a)*7+int(b)*5+int(a*b)//11)%6 else 3))
    for i in range(46): a,b=r.randrange(-W//2+3,W//2-3),r.randrange(-D//2+3,D//2-6); x,y=P(a,b); h=r.randrange(3,10); [cv.line(x+q,y,x+q*2,y-h+abs(q),C('leaf',r.choice([2,3,4]))) for q in(-1,0,1)]; r.random()<.25 and cv.px(x,y-h-1,C(r.choice(['gold','jaca','white']),4))
    x,y=P(20,-12); cv.ell(x,y-3,8,5,INK); cv.ell(x,y-4,7,4,C('road',2)); cv.ell(x,y-4,3.6,2,INK)
    x,y=P(-22,-14); cv.box(-34,-22,0,22,9,5,'white',(4,3,2)); cv.h_(x-6,y-6,8,C('jaca',3))
    cl=[(x+dx,y+dy,9,8) for dx,dy in((0,-18),(9,-22),(-7,-24),(3,-31))]; x,y=P(26,16); cv.line(x,y,x+2,y-20,C('wood',1),3); leaves(cv,[(x+dx,y+dy,9,8) for dx,dy in((-6,-22),(6,-24),(0,-31),(10,-31))],'leaf',5,hi=4)
    # front wall, with the sentence every heir paints
    f=Face(W-16,21,'l'); f.rect(0,0,W-16,21,f.c('white',4)); f.h_(0,0,W-16,f.c('white',3)); 
    for i in range(26): X=r.randrange(0,60); Y=r.randrange(2,18); f.h_(X,Y,r.randrange(2,6),f.c('white',3))
    f.rect(0,18,W-16,3,f.c('white',2)); cv.box(-W//2,D//2-3,0,W-16,3,21,'white',(4,3,2)); cv.left(f,-W//2,D//2,21)
    itext(cv,'l',-W//2,D//2,4,18,'ESTE PREDIO',C('red',2)); itext(cv,'l',-W//2,D//2,4,10,'NO SE VENDE',C('red',2))
    for i in range(-D//2,D//2-2):                                      # chain link along the other street
        for z in range(18):
            if (i+z)%5==0 or (i-z)%5==0: x,y=P(W//2,i,z); cv.px(x,y,C('white',2))
        x,y=P(W//2,i,18); cv.px(x,y,C('white',4))
    for i in range(-D//2,D//2,16): x,y=P(W//2,i); cv.v_(x,y-20,21,C('white',3))
    return cv
def dogsleep(k):
    cv=Cv(30,20,15,16); b=k%2; cv.blob(0,-4-b*.5,9,4.6+b*.4,'gold',0,2); cv.blob(5,-3,4,3,'gold',1,3); cv.h_(6,-4,2,INK); cv.px(9,-3,INK); cv.rect(2,-7,2,3,C('gold',0)); cv.line(-8,-3,-2,0,C('gold',1),2); cv.outline()
    if k>1: cv.art(8,-14+(k-2)*-1,['ww','.w','ww'],{'w':C('white',4)})
    return cv
def dogscratch(k):
    cv=Cv(34,28,15,24); c='gold'; cv.blob(-2,-7,6,6,c,0,2); cv.rect(2,-7,2,7,C(c,2)); cv.rect(4,-6,2,6,C(c,0)); t=k%2; cv.rect(1,-17+t,7,6,C(c,2)); cv.rect(7,-15+t,3,3,C(c,3)); cv.px(9,-15+t,INK); cv.h_(4,-15+t,2,INK); cv.rect(1,-19+t,2,3,C(c,0)); cv.rect(5,-19+t,2,2,C(c,1)); cv.line(-4,-3,-1+t,-14+t*2,C(c,3),2); cv.h_(-9,-1,6,C(c,1)); cv.h_(1,-11+t,5,C('red',2)); cv.outline(); return cv
def sprites():
    o=[]
    for k in('gas','fierro','basura'):
        for ax in'ab':
            for d in(1,-1): o.append(('%s_%s%d'%(k,ax,d),[truck(ax,d,k)],None))
        for d in(1,-1): o+=[('%s_x%d'%(k,d),[truckside(k,d)],None),('%s_y%d'%(k,d),[truckfront(k,d)],None)]
    return o+[('quesas',[quesas()],None),('tarp3',[tarp('blue','teal',44,26)],None),('tortas',[tortas()],None),('lote',[lote()],None),('dogsleep',[dogsleep(k) for k in(0,1,0,1,2,3)],[500]*6),('dogscratch',[dogscratch(k) for k in range(2)],[80]*2)]
