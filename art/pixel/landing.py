"""The landing page's "coming soon" scenes and its side-view traffic, drawn with the game's engine. 320x120, six drawings each.
Usage: python landing.py [names] writes PNGs here; the page serves them as lossless WebP (`cwebp -lossless -exact`) in landing/assets/calle/."""
import sys
from campana import *
import campana, elenco
from concurrent.futures import ProcessPoolExecutor
G=elenco.WHO
def d_apron(b,cv,x,y,s):
    if s in('N','NE'): return
    c=x+dict(S=0,SE=2,E=3)[s]; cv.rect(c-3,y-7,7,9,WH); cv.h_(c-3,y-3,7,C('red',2)); cv.px(c-1,y-6,C('pink',2)); cv.px(c+1,y-6,C('leaf',3))
def d_charro(b,cv,x,y,s):
    if s in('N','NE'): return
    c=x+dict(S=0,SE=2,E=3)[s]; cv.rect(c-1,y-9,3,8,WH); cv.rect(c-2,y-9,5,2,C('red',2)); [cv.px(c-4,y-7+i*3,C('gold',3)) for i in range(3)]; [cv.px(c+4,y-7+i*3,C('gold',3)) for i in range(3)]
G.update(cocinera=dict(hair='dark',top=PARTED,knot=1,shirt=sh('pink',3,2,1,0),arm='pink',al=2,long=0,leg=('jaca',1),shoe=('wood',2),dress=d_apron,tone=0),
 charro=dict(hair='ink',top=SLICK,shirt=sh('road',2,1,1,0),arm='road',al=1,long=1,leg=('ink',1),shoe=('wood',1),dress=d_charro,tone=0))
def hat(cv,x,y,k=0):
    cv.ell(x,y,12,3,C('ink',1)); cv.h_(x-11,y-1,23,C('gold',3)); cv.rect(x-4,y-7,9,6,C('ink',1)); cv.h_(x-4,y-2,9,C('gold',3)); cv.h_(x-3,y-7,7,C('road',2))
def ground(cv,y,ramp='road',a=2):
    cv.rect(0,y,W,H-y,C(ramp,a)); r=R(6); [cv.h_(r.randrange(W),r.randrange(y+2,H),r.choice([4,7,11]),C(ramp,r.choice([a-1,a+1]))) for _ in range(70)]
def ribbon(cv,pts,w0,w1,c):
    n=len(pts)
    for i,(x,y) in enumerate(pts): q=w0+(w1-w0)*i/n; cv.ell(x,y,q,q,c)
def curve(p0,p1,p2,n=40): return [((1-t)**2*p0[0]+2*t*(1-t)*p1[0]+t*t*p2[0],(1-t)**2*p0[1]+2*t*(1-t)*p1[1]+t*t*p2[1]) for t in (i/n for i in range(n+1))]
# ---- the alebrije: jaguar body, stag horns, dragon wing, and a tail that throws molcajetes
def alebrije(k):
    a=Cv(150,120,70,104); fire=k; arm=[0,0,-1,2,3,1][k]              # tail: rest, rest, pulls back, up, over, returns
    tail={-1:((-30,-34),(-66,-30),(-60,-52)),0:((-30,-34),(-60,-38),(-52,-60)),1:((-30,-34),(-50,-60),(-34,-76)),2:((-30,-34),(-50,-78),(-20,-86)),3:((-30,-34),(-40,-86),(2,-84))}[arm]
    T=curve(*tail); ribbon(a,T,6,3.4,C('pink',2)); [a.ell(x-1,y-1.5,2,1.2,C('pink',3)) for x,y in T[::3]]
    for i,(x,y) in enumerate(T[4::7]): a.ell(x,y,1.7,1.7,C(('gold','teal')[i%2],3))
    ex,ey=T[-1]; a.ell(ex,ey+1,8,5,C('wood',2)); a.ell(ex,ey-1,7,3,C('wood',0)); a.h_(ex-6,ey+1,12,C('gold',3))
    if arm<2: a.ell(ex,ey-4,5.4,5,C('road',2)); a.ell(ex-1,ey-6,3,2,C('road',4)); a.px(ex+2,ey-3,C('road',0)); a.px(ex-2,ey-2,C('road',0))
    # cart
    a.rect(-40,-12,84,5,C('wood',2)); a.h_(-40,-12,84,C('wood',4)); a.h_(-40,-8,84,C('wood',0))
    for i in range(0,84,7): a.rect(-39+i,-11,3,2,C(('red','teal','gold','pink')[(i//7)%4],2))
    lift=[0,0,1,-1,-2,0][k]
    for x,c in((-26,'jaca'),(-14,'jaca'),(14,'jaca'),(27,'jaca')):    # legs
        far=x in(-14,14); a.rect(x-4,-30,9 if not far else 7,18,C('blue',1 if far else 2)); a.rect(x-5,-15,11,4,C('gold',2 if far else 3))
        if not far: [a.rect(x-2,-28+j*5,4,2,C(('gold','pink','teal')[j%3],3)) for j in range(3)]
    a.blob(0,-37+lift,37,14,'blue',1,4); a.ell(2,-29+lift,28,5,C('teal',3)); 
    for i,(x,y) in enumerate([(-26,-40),(-17,-46),(-15,-36),(-5,-48),(-4,-39),(6,-47),(9,-37),(18,-44),(-28,-32),(20,-34)]):
        y+=lift; a.ell(x,y,3.6,3.2,C(('pink','gold','red')[i%3],2)); a.ell(x,y,2.2,1.9,C(('gold','jaca','teal')[i%3],3)); a.px(x,y,WH)
    for i in range(9): x=-29+i*7; a.poly([(x,-49+lift+abs(i-4)//2),(x+5,-49+lift+abs(i-4)//2),(x+1,-56+lift+abs(i-4)//2)],C(('red','gold')[i%2],3 if i%2 else 2))
    w=[0,1,2,-2,-3,-1][k]                                             # wing
    for j,(q,c) in enumerate((((-34,-84),'jaca'),((-20,-82),'pink'),((-7,-77),'gold'))): a.poly([(4,-44+lift),(16,-46+lift),(q[0]+16,q[1]+w*2+j*2)],C(c,2)); a.line(8,-46+lift,q[0]+16,q[1]+w*2+j*2,C(c,4)); a.ell(2+j*2-6,-60+j*3+w,1.8,1.8,WH)
    # neck, head, horns, tongue
    ribbon(a,curve((28,-42+lift),(42,-50+lift),(43,-62+lift)),11,9,C('blue',2)); [a.h_(33+j,-46-j*4+lift,8,C(('gold','pink','teal')[j%3],3)) for j in range(4)]
    X,Y=47,-68+lift; a.blob(X,Y,12,10,'red',1,3); a.blob(X+11,Y+3,9,6,'gold',1,4); a.ell(X+17,Y+1,2,1.6,INK)
    jaw=2 if k in(3,4) else 0; a.h_(X+5,Y+7,14,INK); 
    if jaw: a.rect(X+5,Y+7,13,5,C('red',0)); a.rect(X+7,Y+9,12,3,C('pink',3)); a.rect(X+5,Y+12,12,3,C('gold',2))
    [a.v_(X+7+i*3,Y+7,2,WH) for i in range(4)]
    a.ell(X+3,Y-3,4,4,WH); a.ell(X+4,Y-3,2,2.4,INK); a.px(X+3,Y-4,WH); [a.px(X-6+i*2,Y+4-(i%2)*2,C('gold',4)) for i in range(5)]
    a.poly([(X-9,Y-5),(X-3,Y-9),(X-12,Y-16)],C('teal',2)); 
    for s,o in((1,0),(-1,-7)):                                        # antlers
        bx=X+2+o; a.line(bx,Y-9,bx-2,Y-22,C('gold',2),2); a.line(bx-2,Y-15,bx+6,Y-21,C('gold',3),2); a.line(bx-2,Y-22,bx+3,Y-29,C('gold',3),2); a.line(bx-2,Y-22,bx-8,Y-28,C('gold',2),2); [a.px(bx-1,Y-11-j*3,C('red',2)) for j in range(4)]
    for x in(-27,31):                                                 # wheels, painted by three generations
        a.ell(x,-7,10,10,C('wood',0)); a.ell(x,-7,8.6,8.6,C('red',2)); a.ell(x,-7,5.6,5.6,C('gold',3)); a.ell(x,-7,2.4,2.4,C('wood',1))
        for t in range(6): u=t*pi/3+k*.17; a.line(x,-7,x+7.5*cos(u),-7+7.5*sin(u),C('wood',1))
    a.outline(INK); return a
def shotp(k): return {3:(-8,-100),4:(0,0)}.get(k)
def houses(cv,y,seed=4,night=0):
    r=R(seed); x=-6
    while x<W:
        w=r.randrange(34,50); h=r.randrange(40,62); c=r.choice([('pink',3),('teal',3),('gold',3),('brick',3),('jaca',3),('stone',4)])
        c0=(c[0],c[1]-(1+night)); cv.rect(x,y-h,w,h,C(*c0)); cv.rect(x,y-h,w,3,C('white',4-night)); cv.v_(x+w-1,y-h,h,C(c0[0],max(0,c0[1]-1)))
        for j in range(h-12,8,-17):
            for i in range(7,w-9,13): cv.rect(x+i,y-j,7,10,C('white',4-night)); cv.rect(x+i+1,y-j+1,5,8,C('gold',3) if night and r.random()<.5 else C('glass',1)); cv.h_(x+i-1,y-j+10,9,INK)
        x+=w
def esc_alebrije(k):
    cv=Cv(W,H); sky(cv,[(C('jaca',2),16),(C('pink',2),14),(C('pink',3),14),(C('brick',4),16),(C('gold',4),34)]); skyline(cv,84,C('pink',2),9,8,22); skyline(cv,92,C('jaca',1),14,8,18,True)
    ground(cv,94,'walk',3); cv.h_(0,94,W,C('walk',5))
    bx=232; cv.rect(bx,24,74,72,C('white',3)); cv.rect(bx,24,74,4,WH); cv.v_(bx+73,24,72,C('white',1)); [ (cv.rect(bx+8+i*17,36+j*17,10,11,C('glass',1)),cv.h_(bx+8+i*17,36+j*17,10,C('glass',3))) for i in range(4) for j in range(3)]
    cv.rect(bx+4,14,66,13,INK); cv.rect(bx+5,15,64,11,C('gold',3)); text(cv,bx+13,18,'LOFTS DESDE',C('red',1))
    cv.rect(bx+26,84,14,12,C('wood',1))
    if k in(4,5,0): 
        cv.ell(bx+14,50,8+(k==5)*2,8+(k==5)*2,INK); [cv.line(bx+14,50,bx+14+dx,50+dy,INK) for dx,dy in((-12,9),(12,12),(10,-12),(-8,-13))]
        if k!=0: [cv.rect(bx+14+int(cos(i*1.1)*(12+k*3)),50+int(sin(i*1.1)*(10+k*2)),3,3,C('white',1+i%3)) for i in range(7)]
    if k==5: cv.rect(bx+4,14,66,13,C('walk',3)) if False else None
    cv.blit(alebrije(k),122,112); 
    P_={3:(168,14),4:(212,30)}.get(k)
    if P_: cv.ell(*P_,5.4,5,C('road',2)); cv.ell(P_[0]-1,P_[1]-2,3,2,C('road',4)); [cv.h_(P_[0]-14-i*3,P_[1]-3+i*3-(k==3)*2,8,WH) for i in range(3)]
    put(cv,elenco.frames('foraneo','party' if k in(4,5) else 'idle','SE')[k%6][0],34,112); put(cv,elenco.frames('asambleista','salute' if k<3 else 'party','SE')[k%6][0],196,115,1)
    dogat(cv,216,117,k,0); return cv
# ---- trajinera with a sound system
def flowers(cv,x,y,w,k,arch=1):
    for i in range(w):
        t=i/(w-1); yy=y-round(arch*4*t*(1-t)); c=(('pink',3),('gold',3),('red',2),('white',4))[(i//3)%4]; cv.rect(x+i,yy-1,2,4,C(*c)); 
        if i%4==0: cv.px(x+i,yy+3,C('leaf',3))
def water(cv,y,k,a='teal'):
    cv.rect(0,y,W,H-y,C(a,1)); r=R(12)
    for i in range(90): X=(r.randrange(W)+k*2*(1 if i%2 else -1))%W; Y=r.randrange(y+1,H); cv.h_(X,Y,r.choice([4,7,12]),C(a,2 if i%3 else 3) if (i+k)%4 else C('blue',4))
def trajinera(k,name='LA BRONCA',sp=1):
    a=Cv(220,110,100,88); q=(k//2)%2
    a.poly([(-88,-16),(92,-16),(78,2),(-74,2)],C('red',2)); a.poly([(-84,-9),(88,-9),(78,2),(-74,2)],C('red',1)); a.rect(-88,-18,180,4,C('gold',3)); a.h_(-88,-18,180,C('gold',4))
    for i in range(0,150,10): a.rect(-72+i,-8,5,3,C(('gold','teal','white','pink')[(i//10)%4],3)); 
    for x in(-62,-24,16,56): a.rect(x,-56,3,38,C('gold',2)); a.v_(x,-56,38,C('gold',4))
    a.poly([(-70,-56),(66,-56),(58,-66),(-60,-66)],C('teal',2)); [a.poly([(-70+i,-56),(-60+i,-56),(-52+i*.87,-66),(-60+i*.87,-66)],C('white',4)) for i in range(0,130,22)]; a.rect(-70,-56,136,4,C('red',2)); [a.rect(-70+i,-52,4,3,C(('red','gold')[(i//4)%2],2)) for i in range(0,136,4)]
    w=tw(name)+14; a.rect(-w//2,-84,w,17,C('jaca',1)); a.rect(-w//2+1,-83,w-2,15,C('blue',1)); text(a,-w//2+7,-78,name,C('gold',4),INK); flowers(a,-w//2-2,-84,w+4,k,3); flowers(a,-w//2-2,-67,w+4,k,0)
    a.outline(INK); return a
def esc_trajinera(k):
    cv=Cv(W,H); sky(cv,[(C('blue',2),12),(C('blue',3),14),(C('blue',4),18),(C('walk',5),14),(C('gold',4),20)]); cv.ell(270,40,12,12,WH); volcano(cv,60,72,110,34,C('blue',3),WH); skyline(cv,76,C('teal',3),20,2,7)
    for x in range(-6,W,17): r=(x*7)%9; cv.v_(x+8,40+r,40,C('wood',1)); cv.ell(x+8,54+r,5,19,C('leaf',2+(x//17)%2)); cv.ell(x+6,48+r,2.5,12,C('leaf',3+(x//17)%2))
    cv.rect(0,76,W,6,C('leaf',2)); [cv.rect(x,76-(x//6)%2,3,3,C(('gold','pink','red')[(x//6)%3],3)) for x in range(0,W,6)]
    water(cv,81,k); dy=[0,0,1,1,1,0][k]
    # far boat: the target. it only wanted a quiet brunch
    f=trajinera(k,'ZEN'); 
    t=Cv(70,50,34,40); t.poly([(-30,-8),(30,-8),(24,1),(-24,1)],C('white',3)); t.rect(-30,-9,60,2,C('stone',4)); t.v_(-20,-28,20,C('stone',3)); t.v_(20,-28,20,C('stone',3)); t.rect(-26,-32,52,5,WH); t.rect(-11,-39,24,9,C('road',1)); text(t,-8,-37,'BRUNCH',C('gold',4)) if False else text(t,-6,-37,'YOGA',WH); t.outline(INK)
    s=[0,0,0,2,4,2][k]; cv.blit(t,272+s,94+(k in(3,4))); put(cv,elenco.frames('mirrey','hurt' if k in(3,4) else 'idle','SE')[min(k,1)][0],266+s,88+(k in(3,4)),1,0); put(cv,elenco.frames('ella','film','SE')[0][0],284+s,88,1,0)
    b=trajinera(k); cv.blit(b,112,108+dy)
    for i,(x,w_) in enumerate(((66,0),(94,1),(122,0))):
        c=who('charro','SE',z=(k+i)%2,R=(5,7,10+(k+i)%3),L=(-6,6,12),face='shout' if (k+i)%3==0 else 'joy'); put(cv,c,x,95+dy,0,0); hat(cv,x+2,95+dy-35-(k+i)%2,k)
        X,Y=x+3,95+dy-11; cv.ell(X,Y,5,3.4,C('brick',3)); cv.line(X+4,Y-2,X+12,Y-7,C('wood',1),2); cv.px(X,Y,INK)
    B=k in(3,4)                                                       # the speaker that is heard all the way to Cibeles
    speaker(cv,170,92+dy,k,1); speaker(cv,186,92+dy,k+1,1); speaker(cv,178,68+dy,k,1)
    rr=(k%6)*9+6
    for q_ in(0,1,2):
        rad=rr-q_*12
        if rad>4: [cv.px(192+rad*cos(u/22),70+dy+rad*.8*sin(u/22),C(('gold','white','pink')[q_],4)) for u in range(-22,23)]; [cv.px(193+rad*cos(u/22),70+dy+rad*.8*sin(u/22),C(('gold','white','pink')[q_],3)) for u in range(-22,23)]
    put(cv,who('cuate','SE',R=(9,4,16),L=(5,7,12)),30,96+dy,0,0); cv.line(42,60+dy,24,116,C('wood',3),2)
    [cv.h_(20+i*13-(k*2)%13,111+(i%2),8,C('blue',4)) for i in range(16)]; return cv
# ---- the battle cook
def esc_cocinera(k):
    cv=Cv(W,H); sky(cv,[(C('blue',0),24),(C('jaca',0),22),(C('jaca',1),22),(C('pink',1),30)]); stars(cv,40,40,k); houses(cv,95,8,1); ground(cv,95,'walk',2); bulbs(cv,0,26,160,22,12,k,12); bulbs(cv,160,22,319,28,12,k+2,12)
    for i in range(0,W,22): x=i+4; yy=34+round(6*sin(i/40)); c=('pink','teal','gold','jaca')[(i//22)%4]; cv.rect(x,yy,14,10,C(c,3)); [cv.px(x+2+j*3,yy+3+(j%2)*3,C('jaca',0)) for j in range(4)]; [cv.px(x+j,yy+10,C(c,3)) for j in range(0,14,2)]; cv.h_(i,yy-1,22,INK)
    x=158; cv.rect(x-26,104,52,6,C('brick',1)); [cv.v_(x-22+i*6,100-(k*3+i*5)%7,8,C(('gold','red')[i%2],3)) for i in range(8)]
    cv.ell(x,84,30,22,C('ink',1)); cv.ell(x-2,82,27,19,C('brick',1)); cv.blob(x,84,28,20,'brick',0,3); cv.ell(x,68,28,7,C('ink',1)); cv.ell(x,67,25,5.4,C('wood',0)); cv.ell(x,67,22,4,C('wood',1)); [cv.ell(x-14+((i*11+k*4)%30),66+(i%2),2+(k+i)%2,1.4,C('wood',2)) for i in range(4)]; [cv.px(x-12+i*6,67,C('gold',4)) for i in range(5)]
    cv.rect(x-34,78,6,9,C('ink',1)); cv.rect(x+28,78,6,9,C('ink',1)); cv.rect(x-11,79,23,11,WH); text(cv,x-8,82,'MOLE',C('red',1))
    for i in range(3): [cv.ell(x-12+i*12+round(2*sin((k+j+i)*1.05)),56-j*9-(k*1.5)%9,3.4-j*.6,2.6-j*.4,C('white',3+(j<1))) for j in range(3)]
    a=k*pi/3; sx=x-8+7*cos(a); put(cv,who('cocinera','SE',R=(8,8,15+sin(a)*1.5),L=(-7,3,10),face='shout' if k in(2,3) else 'joy'),x-44,110); cv.line(x-32,86,sx,68,C('wood',3),2)
    F=elenco.frames
    put(cv,F('taquero' if 0 else 'godin','party','SE')[k][0],226,112,1); put(cv,F('asambleista','party','SE')[(k+3)%6][0],254,113,1); put(cv,F('foraneo','defeat' if k<2 else 'idle' if k<4 else 'party','SE')[-1 if k<2 else k%6][0],284,112,1)
    for i,(X,Y) in enumerate(((222,74),(252,70),(284,74),(238,82),(270,82))): yy=Y-(k*3+i*4)%16; cv.h_(X-2,yy,5,C('leaf',4)); cv.v_(X,yy-2,5,C('leaf',4))
    dogat(cv,60,115,k,0,0); return cv
# ---- the places
def esc_centro(k):
    cv=Cv(W,H); sky(cv,[(C('jaca',2),16),(C('pink',3),16),(C('brick',4),16),(C('gold',4),50)]); skyline(cv,92,C('pink',2),31,10,26); tower(cv,44,94,C('jaca',1)); cv.rect(38,58,13,3,C('jaca',2))
    x=176; L=lambda l:C('white',l)
    cv.rect(x-92,60,184,36,L(3)); cv.h_(x-92,60,184,WH); cv.rect(x-92,92,184,4,L(1)); [ (cv.rect(x-86+i*12,66,3,26,WH),cv.v_(x-83+i*12,66,26,L(2)),cv.rect(x-82+i*12,72,6,14,C('glass',1))) for i in range(15)]
    for s in(-1,1): c=x+s*68; cv.rect(c-13,50,26,12,L(4)); cv.ell(c,50,13,11,C('gold',2)); cv.ell(c-3,48,7,8,C('gold',3)); cv.rect(c-13,51,26,2,L(2)); cv.v_(c,35,5,L(1))
    cv.rect(x-32,40,64,24,L(4)); cv.poly([(x-34,48),(x+34,48),(x,30)],L(3)); cv.rect(x-28,48,56,46,L(3)); cv.ell(x,70,18,20,C('ink',1)); cv.rect(x-18,70,36,26,C('ink',1)); [cv.rect(x-14+i*8,70,5,25,C('gold',2)) for i in range(4)]; [cv.v_(x+q,50,44,WH) for q in(-26,-23,23,26)]
    for j in range(34): q=34*(1-(j/34)**2.0)**.5; Y=40-j; [cv.px(x+i,Y,C('gold',4) if -q*.55<i<-q*.25 else C('brick',4) if i<q*.2 else C('brick',3) if i<q*.65 else C('brick',2)) for i in range(int(-q),int(q)+1)]
    for u in(-.7,-.35,0,.35,.7): [cv.px(x+34*u*(1-(j/34)**2)**.5,40-j,WH) for j in range(33)]
    cv.h_(x-34,40,69,L(1)); cv.rect(x-3,0,6,7,L(3)); cv.rect(x-34,41,69,3,WH)
    ground(cv,96,'walk',4); 
    r=R(9)                                                            # four centuries of marches, and the pigeons in charge
    for i in range(12): X=(20+i*15+k*2)%300; put(cv,who(('asambleista','cuate','morra','godin')[i%4],'SE',z=(k+i)%2,L=(-8,2,20) if i%3 else (-7,2,9)),X,113+(i%2)*3); 
    for i in(0,1): X=(40+i*92+k*2)%290; w=tw(('MARCHA','YA ESTUVO')[i])+8; cv.rect(X,72+i*4,w,12,WH); cv.h_(X,83+i*4,w,L(2)); text(cv,X+4,76+i*4,('MARCHA','YA ESTUVO')[i],C('red',2)); cv.v_(X,72+i*4,26,C('wood',1)); cv.v_(X+w-1,72+i*4,26,C('wood',1))
    for i in range(9): X=(i*37+k*7)%W; Y=12+(i*13)%34+round(2*sin(k+i)); u=(k+i)%2; cv.h_(X,Y,3,C('road',2)); cv.px(X-1,Y-u,C('road',3)); cv.px(X-2,Y-2*u,C('road',3)); cv.px(X+3,Y-u,C('road',3)); cv.px(X+4,Y-2*u,C('road',3))
    return cv
def esc_coyo(k):
    cv=Cv(W,H); sky(cv,[(C('blue',2),14),(C('blue',3),16),(C('blue',4),20),(C('walk',5),44)]); houses(cv,90,21); 
    x=250; cv.rect(x-34,36,60,56,C('gold',2)); cv.rect(x-34,36,60,3,C('gold',4)); cv.rect(x+8,14,20,78,C('gold',2)); cv.rect(x+8,14,20,3,WH); cv.ell(x+18,13,9,8,C('red',2)); cv.v_(x+18,0,6,INK); cv.ell(x+18,26,5,6,C('ink',1)); cv.ell(x+18,28,2.6,3,C('gold',3)); cv.ell(x-10,74,10,12,C('wood',0)); cv.rect(x-20,74,20,18,C('wood',0)); cv.ell(x-10,50,5,5,C('glass',2))
    for t in(26,82,214,300): cv.rect(t,54,4,40,C('wood',0)); [cv.blob(t+a,50-b,15,11,'leaf',1,4) for a,b in((-11,0),(12,2),(0,11))]
    ground(cv,92,'stone',3); cx,cy=150,101
    cv.ell(cx,cy+3,72,13,C('stone',1)); cv.ell(cx,cy,72,13,C('stone',5)); wv=lambda X,Y:C('wave',(int((((X-cx)/3)**2+((Y-cy)*3)**2)**.5/3)-k)%6); cv.ell(cx,cy-1,66,10,wv); cv.ell(cx,96,24,6,C('road',3)); cv.ell(cx,94,20,4,C('road',4))
    def coyote(X,Y,d):                                                # bronze, mid-howl: low body, thick neck, snout to the sky
        b=Cv(70,60,34,50); br=lambda l:C('wood',l)
        [b.rect(q,-11,3,12,br(1+(i%2))) for i,q in enumerate((-12,-8,6,10))]; b.blob(-1,-15,14,6,'wood',1,4)
        ribbon(b,curve((-13,-16),(-22,-14),(-24,-4)),2.4,3.6,br(2)); ribbon(b,curve((9,-17),(14,-21),(15,-26)),6,4.6,br(3)); b.ell(15,-28,5,4.4,br(3))
        b.poly([(13,-31),(20,-26),(27,-40)],br(3)); b.line(20,-28,25,-36,INK); b.poly([(11,-29),(15,-32),(7,-37)],br(2)); b.px(16,-30,INK); b.h_(-8,-21,14,br(4)); b.outline(INK); cv.blit(b,X,Y,d<0)
    cv.rect(cx-30,92,60,5,C('road',3)); cv.h_(cx-30,92,60,C('road',4)); coyote(cx+15,93,1); coyote(cx-15,93,-1)
    for s in(-1,1):
        for t in range(24): cv.px(cx+s*(62-t*1.4),98-round(28*4*(t/24)*(1-t/24)*.7),C('blue',4) if (t+k)%3 else WH)
    # artisanal revolution: everything two for one hundred
    cv.poly([(16,78),(76,78),(70,66),(22,66)],C('pink',2)); [cv.poly([(16+i,78),(23+i,78),(27+i*.8,66),(22+i*.8,66)],WH) for i in range(0,56,14)]; cv.v_(18,78,30,C('wood',2)); cv.v_(74,78,30,C('wood',2)); cv.rect(14,98,64,12,C('jaca',2)); [cv.rect(18+i*9,94,5,5,C(('gold','red','teal','pink','leaf','blue')[i],3)) for i in range(6)]; cv.rect(30,101,32,8,WH); text(cv,33,102,'2X100',C('red',2))
    put(cv,who('morra','S',z=ZB[k],R=(8,3,14 if k%3 else 9),face='shout' if k in(1,2) else ''),46,97,0,0); cv.rect(14,98,64,3,C('jaca',3))
    put(cv,elenco.frames('asambleista','chop','SE')[k%4][0],100,117); put(cv,elenco.frames('barista','idle','SE')[k%6][0],226,115,1); put(cv,elenco.frames('el','pose','SE')[k%3][0],282,116,1); dogat(cv,196,117,k,1,1); return cv
def esc_santafe(k):
    from street import carside
    from vida import truckside
    cv=Cv(W,H); sky(cv,[(C('blue',1),14),(C('blue',2),16),(C('jaca',3),14),(C('pink',4),16),(C('gold',4),40)]); skyline(cv,88,C('jaca',3),51,16,44,None,14,24)
    r=R(4)
    for x,w,h,c in((14,30,70,'blue'),(50,24,52,'teal'),(80,34,84,'glass'),(206,30,78,'blue'),(242,26,58,'teal'),(274,36,72,'glass')):
        y=90-h; cv.rect(x,y,w,h,C(c,1)); cv.rect(x+w-6,y,6,h,C(c,0)); [cv.h_(x,y+j,w-6,C(c,2)) for j in range(2,h,4)]; [cv.rect(x+2+r.randrange(0,w//4)*3,y+3+r.randrange(0,h//4)*4,2,2,C('gold',4)) for _ in range(9)]; cv.v_(x+3,y,h,C(c,3)); cv.h_(x,y,w,C(c,3))
    x=128                                                             # the one with the hole, trousers and all
    cv.rect(x,22,58,68,C('white',3)); cv.rect(x+48,22,10,68,C('white',1)); cv.ell(x+24,46,14,14,C('jaca',3)); cv.rect(x+14,60,20,30,C('jaca',2)); [cv.h_(x,24+j,10,C('white',1)) for j in range(0,66,5)]; [cv.h_(x+38,24+j,10,C('white',1)) for j in range(0,66,5)]; cv.h_(x,22,58,WH)
    # helicopter: nobody here has ever used the ramp
    X,Y=228+[0,1,2,2,1,0][k],14+[0,1,1,0,0,0][k]; cv.ell(X,Y,11,6,C('ink',1)); cv.ell(X+5,Y-1,5,4,C('glass',3)); cv.rect(X-26,Y-2,18,3,C('ink',1)); cv.rect(X-28,Y-6,3,7,C('gold',3)); cv.h_(X-8,Y+8,18,C('road',4)); cv.v_(X,Y-9,4,C('road',4)); cv.h_(X-(20 if k%2 else 8),Y-9,40 if k%2 else 16,WH); cv.rect(X-4,Y+1,6,1,C('gold',3))
    # second deck
    cv.rect(0,68,W,9,C('walk',4)); cv.h_(0,68,W,WH); cv.rect(0,76,W,3,C('walk',2)); [cv.rect(q,79,8,20,C('walk',2)) for q in(30,116,200,286)]
    q=[0,0,0,1,1,1][k]
    for i,(kd,xx) in enumerate((('taxi',26),('auto',84),('vocho',142),('taxi',200),('auto',258))): cv.blit(carside(kd),xx+(q if i%2 else 0),69)
    ground(cv,96,'road',2); [cv.rect(i,107,14,2,C('gold',3)) for i in range(4,W,30)]
    cv.blit(carside('auto'),24+q,117); cv.blit(carside('pesero'),92,117+(k%2)); cv.blit(truckside('gas'),176+q,118); cv.blit(carside('taxi'),248,117); cv.blit(carside('vocho'),306,117+(k%2))
    cv.rect(196,80,58,13,C('leaf',1)); cv.h_(196,80,58,WH); text(cv,200,84,'SANTA FE 3H',WH)
    if k in(1,2,4): [ (cv.line(q_,96-j*3,q_+4,94-j*3,C('gold',4))) for q_ in(60,126,226) for j in(0,1)]
    return cv
# ---- vehicles for the street, seen from the side
def cars():
    from street import carside
    from vida import truckside
    return {**{n:carside(n) for n in('pesero','taxi','vocho','auto')},**{n:truckside(n) for n in('gas','fierro','basura')}}
S=dict(alebrije=esc_alebrije,trajinera=esc_trajinera,cocinera=esc_cocinera,centro=esc_centro,coyoacan=esc_coyo,santafe=esc_santafe)
def one(a): n,k=a; return n,k,S[n](k).p
def rgba(p):
    lut=np.array(PAL,np.uint8); return np.dstack([lut[p],np.where(p>0,255,0).astype(np.uint8)])
if __name__=='__main__':
    from PIL import Image
    names=sys.argv[1:] or list(S)
    with ProcessPoolExecutor(6) as ex: R_=list(ex.map(one,[(n,k) for n in names for k in range(6)]))
    for n in names:
        im=np.hstack([rgba(p) for m,k,p in R_ if m==n]); Image.fromarray(im).save(f'{n}.png',optimize=True)
    for n,c in cars().items(): c=c.crop(); Image.fromarray(rgba(c.p)).save(f'car_{n}.png',optimize=True)
