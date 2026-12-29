"""The campaign's story pictures: one place per act as it opens (px_stage_N) and as it ends (px_stage_N_end).
320x120, so a card shows them at exactly 1x or 2x. The same newcomer lives through all four, with their speaker and a yellow dog.
python campana.py OUT/ [1 1e 2 ...] saves the scenes to look at."""
import sys
from elenco import *
from city import *
from extra import *
import elenco
W,H,N=320,120,6                                                             # six drawings a scene, 170 ms each
WH=C('white',4)
# --- the same person, four ages later; the landlord, the boss, the one with the jugs -----------------------------
def d_vest(b,cv,x,y,s):
    d_godin(b,cv,x,y,s)
    if s in('S','SE'): cv.line(x-3,y-9,x+1,y-4,C('blue',2)); cv.rect(x,y-4,4,4,WH); cv.px(x+1,y-3,C('skin',2)); cv.h_(x,y-1,4,C('blue',2))
def d_linen(b,cv,x,y,s):
    if s in('N','NE'): return
    c=x+dict(S=0,SE=2,E=3)[s]; cv.rect(c-1,y-9,2,4,C('skin',3)); cv.v_(c-2,y-9,9,C('walk',3)); cv.v_(c+1,y-8,8,C('walk',2)); cv.h_(x-5,y,9,C('wood',2)); cv.px(c,y-3,C('walk',2))
def d_casero(b,cv,x,y,s):
    """Undershirt, a belly and every key in the building."""
    if s in('N','NE'): return
    c=x+dict(S=0,SE=2,E=3)[s]; cv.rect(c-2,y-9,4,2,C('skin',3)); cv.rect(c-4,y-3,9,3,WH); cv.h_(c-4,y,9,C('wood',0)); cv.px(c-4,y+1,C('gold',3)); cv.px(c-5,y+2,C('gold',4)); cv.px(c-4,y+3,C('gold',2))
def d_plain(b,cv,x,y,s): cv.h_(x-5,y-1,9 if s!='E' else 8,C('ink',1))
G=elenco.WHO; F=G['foraneo']
G.update(
 yo1=F,
 yo2=dict(F,shirt=sh('jaca',3,2,1,0),arm='jaca',al=2,dress=lambda b,cv,x,y,s:(d_plain(b,cv,x,y,s),s in('S','SE') and cv.rect(x-1,y-7,4,3,C('gold',3)))),
 yo3=dict(F,top=PARTED,shirt=sh('white',4,4,3,2),arm='white',leg=('road',2),shoe=('wood',1),dress=d_vest),
 yo4=dict(F,shirt=sh('walk',5,5,4,3),arm='walk',al=4,leg=('walk',4),shoe=('wood',3),dress=d_linen),
 casero=dict(hair='ink',top=SLICK,shirt=sh('white',4,4,3,2),arm='white',long=0,leg=('road',3),shoe=('blue',3),dress=d_casero,grin=1,tone=0),
 jefe=dict(hair='ink',top=SLICK,shirt=sh('road',3,2,1,0),arm='road',al=2,long=1,leg=('road',2),shoe=('wood',1),dress=d_broker,tone=0),
 cuate=dict(hair='dark',top=MESSY,shirt=sh('teal',3,2,1,0),arm='teal',al=2,long=0,leg=('blue',1),shoe=('white',4),dress=d_plain,tone=0),
 morra=dict(hair='wood',top=PARTED,knot=1,shirt=sh('gold',3,3,2,1),arm='gold',al=3,long=0,leg=('blue',2),shoe=('red',2),dress=d_plain,tone=0))
# --- set pieces ---------------------------------------------------------------------------------------------------
def sky(cv,bands,y=0):
    for i,(c,h) in enumerate(bands):
        cv.rect(0,y,W,h,c)
        if i:
            for x in range(0,W,2): cv.px(x,y-1,c); cv.px(x+1,y,bands[i-1][0])
            for x in range(0,W,4): cv.px(x+1,y-3,c); cv.px(x+3,y+2,bands[i-1][0])
        y+=h
def stars(cv,n,h,k,seed=3):
    r=R(seed)
    for i in range(n): x,y=r.randrange(W),r.randrange(h); cv.px(x,y,C('white',(4 if i%3 else 2) if (k+i)%6 else 1))
def skyline(cv,y,c,seed,lo=6,hi=22,lit=None,w0=9,w1=22,k=0):
    r=R(seed); x=-4
    while x<W:
        w,h=r.randrange(w0,w1),r.randrange(lo,hi); cv.rect(x,y-h,w,h+4,c)
        q=r.random()
        if q<.3: cv.rect(x+3,y-h-3,4,3,c)
        elif q<.5: cv.v_(x+w//2,y-h-6,6,c)
        if lit:
            for j in range(y-h+3,y-2,4):
                for i in range(x+2,x+w-2,4):
                    if r.random()<.34: cv.rect(i,j,2,2,C('gold',1 if r.random()<.5 else 2))
        x+=w+r.randrange(0,3)
def tower(cv,x,y,c):                                                         # the tall one downtown with the mast
    for w,h in((16,14),(12,28),(8,36),(4,40)): cv.rect(x-w//2,y-h,w,h,c)
    cv.v_(x,y-54,16,c)
def volcano(cv,x,y,w,h,c,snow):
    for j in range(h):
        q=int(2+(w/2)*(j/h)**1.35); cv.h_(x-q,y-h+j,2*q,snow if j<h*.24+((j*7)%3) else c)
        if j<h*.42:
            for t in range(-q,q,5): cv.px(x+t+j%4,y-h+j,snow)
def tank(cv,x,y,s=1):                                                        # tinaco on its blocks
    cv.rect(x-9,y-4,5,4,C('stone',2)); cv.rect(x+4,y-4,5,4,C('stone',1)); w=11
    for j in range(20):
        q=w-(j<2)*2-(j<1)*2; Y=y-24+j
        for i in range(-q,q): cv.px(x+i,Y,C('road',4 if -7<i<-4 else 3 if i<-3 else 2 if i<4 else 1))
        if j in(6,12,17): cv.h_(x-q,Y,2*q,C('road',1))
    cv.rect(x-4,y-27,8,3,C('road',2)); cv.h_(x-4,y-27,8,C('road',4))
def speaker(cv,x,y,k=0,on=0):
    """More miles on it than you: one corner taped, one cone new."""
    b=on and k%2; cv.rect(x-8,y-24,16,24,C('ink',1)); cv.rect(x-7,y-23,14,22,C('road',1)); cv.v_(x-7,y-23,22,C('road',3)); cv.h_(x-7,y-23,14,C('road',3))
    cv.ell(x,y-8,5.4+b*.6,5.4+b*.6,C('ink',0)); cv.ell(x,y-8,4,4,C('road',2)); cv.ell(x,y-8,1.7+b*.5,1.7+b*.5,C('gold',3)); cv.ell(x,y-18,3,3,C('ink',0)); cv.ell(x,y-18,1.5,1.5,C('red',2))
    cv.line(x+3,y-23,x+6,y-20,C('white',3),2); cv.rect(x-4,y-26,8,2,C('ink',0)); cv.v_(x-8,y,1,INK); cv.v_(x+7,y,1,INK)
def notes(cv,x,y,k,c=None):
    for i in range(2):
        t=(k+i*3)%6; X=x+i*11+round(2*sin(t)); Y=y-t*3; q=c or C('gold',3 if i else 4); cv.v_(X,Y-5,5,q); cv.rect(X-2,Y-1,3,2,q); cv.h_(X,Y-5,3,q)
def suitcase(cv,x,y,w,h,r):
    cv.rect(x,y-h,w,h,C(r,2)); cv.h_(x,y-h,w,C(r,3)); cv.v_(x+w-1,y-h,h,C(r,1)); cv.h_(x,y-1,w,C(r,0)); cv.rect(x+w//2-3,y-h-3,6,3,C('ink',1))
    cv.v_(x+3,y-h,h,C('wood',3)); cv.v_(x+w-4,y-h,h,C('wood',2)); cv.rect(x+w//2-1,y-h+3,3,2,C('gold',3))
def jug(cv,x,y,full=0):                                                       # garrafon
    cv.rect(x-5,y-12,10,12,C('blue',3)); cv.v_(x-4,y-11,10,C('blue',4)); cv.v_(x+4,y-12,12,C('blue',2)); [cv.h_(x-5,y-j,10,C('blue',2)) for j in(4,8)]; cv.rect(x-2,y-15,4,3,C('blue',3)); cv.rect(x-2,y-16,4,1,C('blue',1))
    if not full: cv.rect(x-3,y-11,6,3,C('blue',4)); cv.h_(x-3,y-2,6,C('blue',4))
def bulbs(cv,x0,y0,x1,y1,sag,k,n=9):
    for i in range(x1-x0): t=i/(x1-x0); cv.px(x0+i,y0+(y1-y0)*t+sag*4*t*(1-t),C('ink',0))
    for i in range(1,n): t=i/n; x=round(x0+(x1-x0)*t); y=round(y0+(y1-y0)*t+sag*4*t*(1-t)); q=(i+k//2)%3; cv.rect(x-1,y+1,2,3,C('lamp',1 if q else 0)); cv.px(x-1,y+3,C('gold',3 if q else 2))
def bubble(cv,x,y,w,h,tail=-1):
    cv.rect(x+1,y,w-2,h,WH); cv.rect(x,y+1,w,h-2,WH); q=x+6 if tail<0 else x+w-8; [cv.h_(q+(j if tail>0 else 0),y+h+j,4-j,WH) for j in range(4)]
def cup_(cv,x,y,r='red'): cv.rect(x-2,y-5,4,5,C(r,2)); cv.h_(x-2,y-5,4,WH); cv.v_(x+1,y-4,4,C(r,1))
def put(cv,c,x,y,flip=0,sh_=1):
    if sh_:
        for i in range(-9,10):
            for j in(0,1):
                if abs(i)<9-j*2 and 0<=x+i<W and y+j<H: cv.p[y+j,x+i]=SHADE[cv.p[y+j,x+i]]
    cv.blit(c,x,y,bool(flip))
def who(w,side='SE',**kw): return person(w,side,**kw)
ZB=[0,0,1,1,1,0]
def dogat(cv,x,y,k,flip=0,sit=0):
    from vida import dogsleep
    c=dogsleep(k) if sit else dog(k%4,0); put(cv,c,x,y,flip)
def signb(cv,x,y,t,bg='white',fg='red',pad=3,l=4,fl=2):
    w=tw(t)+pad*2; cv.rect(x,y,w,5+pad*2,C(bg,l)); cv.h_(x,y+4+pad*2,w,C(bg,max(0,l-2))); text(cv,x+pad,y+pad,t,C(fg,fl)); return w
# --- I. a room on a roof ------------------------------------------------------------------------------------------
def roof(cv,k,when):
    """The roof, the tank, the washing and the room itself. when: dusk (it opens), noche (a crew), alba (years later)."""
    if when=='dusk': B=[(C('jaca',2),12),(C('pink',2),12),(C('brick',3),13),(C('brick',4),12),(C('gold',3),12),(C('gold',4),24)]; far,mid,near=C('pink',2),C('jaca',2),C('jaca',1)
    elif when=='noche': B=[(C('blue',0),22),(C('jaca',0),22),(C('jaca',1),20),(C('pink',1),12),(C('pink',2),10)]; far,mid,near=C('pink',0),C('ink',1),C('blue',0)
    else: B=[(C('blue',2),14),(C('blue',3),16),(C('blue',4),16),(C('walk',5),14),(C('gold',4),20)]; far,mid,near=C('blue',3),C('teal',2),C('teal',1)
    sky(cv,B)
    if when=='noche': stars(cv,34,40,k)
    if when=='dusk': cv.ell(74,58,9,9,C('gold',4)); cv.ell(74,58,7,7,WH)
    cv.rect(0,82,W,16,near); volcano(cv,34,78,86,34,far,C('white',4) if when!='noche' else C('jaca',3)); q=[0,1,2,2,1,0][k]
    for i,(x,y,r) in enumerate([(36,40,3),(41,37,4),(47,33,4),(55,31,3)]): cv.ell(x+q*(i>0),y,r,r*.7,C('white',3) if when!='noche' else C('jaca',2))
    skyline(cv,80,far,5,4,12); tower(cv,132,82,mid); skyline(cv,86,mid,8,6,17,when=='noche'); skyline(cv,94,near,12,5,15,when!='alba',12,26)
    # the metro, super close
    cv.v_(103,70,14,C('ink',0)); cv.rect(100,66,7,6,C('brick',3)); cv.rect(101,67,5,4,C('gold',3))
    # parapet and red waterproof paint
    cv.rect(0,90,W,8,C('brick',2)); cv.h_(0,90,W,C('brick',4)); cv.h_(0,97,W,C('brick',0)); r=R(4)
    for i in range(0,W,13): cv.v_(i+(i//13)%2*3,92,5,C('brick',1))
    cv.rect(0,98,W,22,C('brick',2))
    for _ in range(60): x,y=r.randrange(W),r.randrange(99,119); cv.h_(x,y,r.choice([4,7,11]),C('brick',r.choice([1,3,3])))
    for x in(63,150,241): cv.line(x,98,x-14,119,C('brick',1))
    tank(cv,20,98); cv.line(31,90,44,90,C('road',3)); cv.v_(44,90,9,C('road',3))
    bx,by=196,42                                                              # the room, cut open like a doll's house
    cv.rect(bx-4,by,118,58,C('stone',2)); r=R(9)
    for j in range(0,58,6):
        cv.h_(bx-4,by+j,118,C('stone',1))
        for i in range((j//6)%2*6,118,12): cv.v_(bx-4+i,by+j,6,C('stone',1))
    cv.v_(bx-4,by,58,C('stone',4)); cv.v_(bx+113,by,58,C('stone',0))
    wall_=('jaca',4,3) if when!='noche' else ('jaca',2,1)
    cv.rect(bx+2,by+5,106,51,C(wall_[0],wall_[1])); cv.rect(bx+2,by+38,106,18,C(wall_[0],wall_[2])); cv.h_(bx+2,by+37,106,WH if when!='noche' else C('jaca',3))
    for x,y in((bx+14,by+16),(bx+92,by+24)): cv.rect(x,y,7,3,C(wall_[0],wall_[2])); cv.rect(x+3,y+3,6,3,C(wall_[0],wall_[2]))
    cv.rect(bx+2,by+52,106,6,C('wood',2)); cv.h_(bx+2,by+52,106,C('wood',3)); [cv.v_(bx+2+i,by+53,5,C('wood',1)) for i in range(8,106,17)]
    hx,hw=bx+46,36                                                            # the skylight nobody planned
    if when=='dusk':
        cv.rect(hx,by-1,hw,6,B[3][0])
        for i,h in enumerate((3,1,4,2,0,3)): cv.rect(hx+i*2,by+5-h,2,h,C('stone',2)); cv.rect(hx+hw-2-i*2,by+5-h,2,h,C('stone',2))
        for j in range(48):                                                    # so much natural light
            a,b_=hx+3-j//3,hx+hw-6-j//5
            for x in range(a,b_):
                if x>bx+2: cv.px(x,by+5+j,C('gold',4) if (a+3<x<b_-3) else (C('gold',4) if (x+j)%2 else cv.get(x,by+5+j)))
        for i in range(7): t=(k*2+i*7)%44; cv.px(hx+6+(i*11)%20-t//4,by+8+t,WH)
    elif when=='noche':
        cv.rect(hx-5,by-4,hw+10,6,C('blue',2)); cv.h_(hx-5,by-4,hw+10,C('blue',3)); [cv.v_(hx-5+i,by+2,2+(i+k)%3,C('blue',2)) for i in range(0,hw+10,3)]
        cv.rect(bx+36,by+5,2,7,INK); cv.ell(bx+37,by+14,3,3,C('lamp',1)); cv.ell(bx+37,by+14,1.4,1.4,WH)
        for x in range(bx+2,bx+108):
            for j in range(5,57):
                d=((x-bx-37)/1.5)**2+(j-14)**2; v=NAMES[cv.get(x,by+j)]
                if v and v[0]=='jaca' and d<900 and (d<640 or (x+j)%2): cv.px(x,by+j,C('brick',4 if d<150 or (d<240 and (x+j)%2) else 3) if v[1]>1 else C('brick',2))
    else: cv.rect(hx-3,by-3,hw+6,5,C('teal',2)); cv.h_(hx-3,by-3,hw+6,C('teal',4)); cv.rect(hx,by+5,hw,12,C('blue',4)); cv.rect(hx,by+5,hw,1,WH); cv.v_(hx+17,by+5,12,WH); cv.h_(hx-1,by+17,hw+2,WH)
    # bed, crate, one hook
    cv.rect(bx+44,by+44,44,6,WH); cv.h_(bx+44,by+49,44,C('blue',2)); [cv.v_(bx+48+i,by+45,4,C('blue',3)) for i in range(0,38,6)]; cv.rect(bx+44,by+50,44,2,C('road',2)); cv.rect(bx+79,by+41,9,4,C('pink',3))
    cv.rect(bx+94,by+42,13,10,C('wood',2)); [cv.h_(bx+94,by+43+j,13,C('wood',3)) for j in(0,4)]; cv.v_(bx+100,by+36,6,C('leaf',2)); cv.px(bx+99,by+35,C('leaf',3)); cv.px(bx+101,by+34,C('pink',3))
    cv.rect(bx+6,by+12,17,40,C('teal',1)); cv.rect(bx+8,by+14,13,38,C('teal',2)); cv.v_(bx+8,by+14,38,C('teal',3)); cv.px(bx+19,by+34,C('gold',3))          # a door that opens
    x=bx+100; cv.v_(x,by-20,20,C('road',1)); [cv.line(x-6+q,by-19+q*2,x+6-q,by-21+q*2,C('road',3)) for q in(0,2,3)]
    # washing line from the tank to the room
    cv.line(31,72,60,73,C('white',2)); cv.blit(laundry(k),60,73); cv.line(111,73,bx-4,56,C('white',2))
def s1(k):
    cv=Cv(W,H); roof(cv,k,'dusk')
    cv.rect(216,18,48,18,C('stone',0)); cv.rect(217,19,46,16,WH); text(cv,221,21,'SE RENTA',C('red',2)); text(cv,231,28,'$1800',C('blue',1)); cv.v_(222,36,6,C('wood',1)); cv.v_(257,36,6,C('wood',1))
    speaker(cv,96,108); suitcase(cv,110,112,17,13,'red'); suitcase(cv,113,99,12,9,'teal'); jug(cv,207,112)
    put(cv,who('yo1','SE',z=ZB[k],face='blink' if k==4 else '',head=(0,0,0),R=(7,2,8.5),L=(-7,2,8.5)),145,113)
    up_=[0,0,1,2,1,0][k]; put(cv,who('casero','S',L=(-12.5,1,15+up_),R=(6,3,8),face='shout' if k in(1,2,3) else ''),180,113)
    dogat(cv,56,112,k); return cv
def s1e(k):
    cv=Cv(W,H); roof(cv,k,'noche'); bulbs(cv,40,62,192,50,9,k,12)
    speaker(cv,88,110,k,1); notes(cv,92,78,k); jug(cv,205,114,1)
    crowd(cv,k,((60,'asambleista',0,0),(120,'yo1',0,3),(150,'taquero',1,1),(180,'godin',1,4)))
    dogat(cv,226,112,k,1,1); return cv
def crowd(cv,k,L,y=113,act='party'):
    """Friends doing one thing, each on their own beat."""
    import taquero
    for x,w,f,d in L:
        fr=taquero.frames(act,'SE') if w=='taquero' else elenco.frames('foraneo' if w=='yo1' else w,act,'SE')
        put(cv,fr[(k+d)%len(fr)][0],x,y,f)
# --- II. the campus at 3:47 ---------------------------------------------------------------------------------------
def rock(cv,x,y,w,h,s=1):                                                     # lava, cracked, with grass in the cracks
    r=R(s); base=[r.randrange(-2,3) for _ in range(9)]
    for i in range(w):
        t=i/w; q=h*(1-abs(2*t-1)**3)+base[int(t*8)]; top=int(y-max(2,q))
        for Y in range(top,y+1): d=Y-top; cv.px(x+i,Y,C('road',4 if d<1 and i%5 else 2 if d<h*.35 else 1 if (i*3+Y)%9 else 0))
    for _ in range(w//14): gx=x+r.randrange(4,w-4); gy=y-r.randrange(1,max(2,h//2)); [cv.line(gx,gy,gx+j,gy-5+abs(j),C('leaf',2 if j else 3)) for j in(-2,0,2)]
def campus(cv,k,when):
    night=when=='noche'
    if night: sky(cv,[(C('blue',0),26),(C('ink',1),20),(C('jaca',0),20),(C('jaca',1),24)]); stars(cv,60,56,k,8); cv.ell(262,17,9,9,C('gold',4)); cv.ell(259,15,8,8,WH); cv.ell(258,17,2,2,C('gold',4)); cv.ell(263,12,1.5,1.5,C('gold',4))
    else: sky(cv,[(C('blue',2),14),(C('blue',3),14),(C('brick',4),18),(C('gold',4),44)]); cv.ell(288,66,13,13,WH)
    skyline(cv,86,C('jaca',1) if night else C('teal',3),21,3,9)
    # the library: a book with no windows, all of it stone pictures
    x,y,w,h=30,12,92,66; cv.rect(x-8,y+h,w+16,7,C('road',2 if night else 4)); cv.rect(x-8,y+h+7,w+16,9,C('glow',1)); [cv.v_(x-8+i,y+h+7,9,C('road',1)) for i in range(0,w+16,8)]
    [cv.rect(x-8+i,y+h+8,6,7,C('gold',2)) for i in(9,41,65)] if night else None
    T=[('teal',1),('teal',2),('brick',2),('gold',2),('stone',3),('blue',2),('leaf',2)] if night else [('teal',2),('teal',3),('brick',3),('gold',3),('stone',4),('blue',3),('leaf',3)]
    r=R(31)
    for j in range(0,h,3):
        for i in range(0,w,3):
            q=T[4] if r.random()<.8 else r.choice(T); u=min(i,w-3-i)
            if j<5 or j>h-7: q=T[2] if (i//3)%2 else T[3]
            cv.rect(x+i,y+j,3,3,C(*q)); cv.px(x+i,y+j,C(q[0],q[1]+1)) if r.random()<.4 else None
    for cx,ci in((x+24,3),(x+w-25,5)):                                         # two wheels: the sun and the moon
        for R_,c in((16,T[2]),(14,T[0]),(11,T[ci]),(7,T[2]),(4,T[4])): cv.ell(cx,y+28,R_,R_,C(*c))
        for t in range(12): a=t*pi/6; cv.rect(cx+12.5*cos(a)-1,y+28+12.5*sin(a)-1,2,2,C(*T[3]))
    cx=x+w//2; cv.rect(cx-5,y+8,10,46,C(*T[5])); [cv.rect(cx-3,y+11+j,6,4,C(*T[3 if j%16 else 2])) for j in range(0,42,8)]
    for q in(x+12,x+w-22): [cv.rect(q+i,y+50,3,6,C(*T[[2,0,3][i//4%3]])) for i in range(0,12,4)]
    cv.v_(x+w-1,y,h,C('ink',0)); cv.v_(x,y,h,C(*T[4]))
    if night: cv.p[y:y+h,x:x+w]=SHADE[cv.p[y:y+h,x:x+w]]
    # the rectory, one floor still awake
    x=214; cv.rect(x,24,34,62,C('road',2 if night else 4)); cv.rect(x+34,24,9,62,C('brick',1 if night else 3))
    for j in range(28,82,5):
        for i in range(2,33,4): cv.rect(x+i,j,3,3,C('gold',3) if night and j in(48,) and i>8 else C('glow',1 if night else 3))
    for t,yy,s in((152,90,1.0),(194,91,.8),(300,92,1.1)):
        cv.v_(t,yy-24*s,24,C('ink',0)); cv.v_(t+1,yy-24*s,24,C('wood',0)); [cv.blob(t+a*s,yy-(28+b)*s,9*s,7*s,'leaf',0,2 if night else 4) for a,b in((-7,0),(7,1),(0,8))]
    cv.rect(0,90,W,30,C('leaf',0 if night else 2)); r=R(5)
    for _ in range(110): a,b=r.randrange(W),r.randrange(91,119); cv.h_(a,b,r.choice([2,3,5]),C('leaf',1 if night else 3))
def seat(w,k,side='SE',**kw):
    return who(w,side,**{**dict(z=6,sit=5,fr=(3,8,0),fl=(-3,8,0)),**kw})
def bucket(cv,x,y,k):                                                         # paint bucket, food grade by decision
    cv.rect(x-9,y-14,18,14,C('white',3)); cv.v_(x-9,y-14,14,WH); cv.rect(x+6,y-14,3,14,C('white',1)); cv.ell(x,y-14,9.5,3,C('white',2)); cv.ell(x,y-14,7.5,2,C('pink',2)); cv.h_(x-4+k%3,y-15,3,C('pink',4)); cv.px(x+3-k%2,y-14,C('gold',3)); cv.px(x-3,y-14,C('leaf',4))
    cv.rect(x-5,y-10,9,6,C('blue',2)); cv.line(x+4,y-15,x+9,y-24,C('wood',3)); [cv.px(x+q,y-17-(k+q)%4,C('pink',3)) for q in(-4,1)]
def banner(cv,x,y,t,k):
    w=tw(t)+10; [cv.v_(x+q,y-3,44,C('wood',1)) for q in(-1,w)]
    for i in range(w): d=round(1.4*sin(i/13+k*pi/3)); cv.v_(x+i,y+d,13,WH if i%17 else C('white',3)); cv.px(x+i,y+d+12,C('white',2))
    cx=x+5
    for ch in t: text(cv,cx,y+4+round(1.4*sin((cx-x)/13+k*pi/3)),ch,C('red',2)); cx+=tw(ch)+1
def s2(k):
    cv=Cv(W,H); campus(cv,k,'noche'); bulbs(cv,126,58,196,62,6,k,7); bulbs(cv,196,62,304,58,8,k+2,10); banner(cv,132,69,'ASAMBLEA HOY',k)
    speaker(cv,206,106,k,1); notes(cv,212,78,k,C('pink',3))
    rock(cv,8,115,58,17,2); rock(cv,228,117,70,15,6); rock(cv,82,116,44,9,9)
    put(cv,elenco.frames('asambleista','chop','SE')[[0,1,2,3,3,1][k]][0],38,99,0,0)
    put(cv,seat('yo2',k,R=(6,6,15),L=(-5,6,10),face='' if k<4 else 'blink'),104,111); cup_(cv,113,97+(k in(2,3)))
    bucket(cv,160,113,k); c=who('cuate','SE',z=ZB[k],R=(9,5,13),L=(-9,5,13),face='joy'); put(cv,c,184,113,1); [jugs(cv,184+q,104-ZB[k]) for q in(-11,9)]
    put(cv,seat('morra',k,z=5,face='zz' if k%6<5 else 'blink',lean=2,head=(0,1,-1),R=(5,7,2),L=(-5,7,2)),262,106,1,0); [cv.px(x,y,WH) for x,y in((250,70-k),(251,70-k),(251,71-k),(250,72-k),(251,72-k))]
    dogat(cv,292,113,k,1); return cv
def jugs(cv,x,y): cv.rect(x-3,y-8,7,10,C('pink',2)); cv.v_(x-3,y-8,10,C('pink',4)); cv.v_(x+3,y-8,10,C('pink',1)); cv.rect(x-1,y-10,3,2,C('blue',3))
def s2e(k):
    cv=Cv(W,H); campus(cv,k,'alba')
    speaker(cv,206,106); rock(cv,8,115,58,17,2); rock(cv,228,117,70,15,6); rock(cv,82,116,44,9,9)
    put(cv,elenco.frames('asambleista','salute','SE')[-2 if k%3 else -3][0],38,99,0,0)
    bucket(cv,118,113,k); cv.rect(113,95,2,4,C('gold',3)); cv.ell(114,94,2.4,2.4,C('gold',4)); cv.px(114,94,C('gold',1)); cv.line(115,97,118,99,C('gold',2)); (k in(1,2)) and [cv.h_(108,91,3,WH),cv.v_(109,90,3,WH)]
    q=k<3; put(cv,who('yo2','S',R=(4.5,3,7 if q else 9),L=(-4.5,3,9 if q else 7),head=(-1 if q else 1,0,0),face='ouch' if k==5 else ''),152,114); bubble(cv,160,62,20,15); cv.ell(166,69,3,3,C('gold',2)); cv.ell(166,69,1.2,1.2,WH); cv.h_(168,69,7,C('gold',2)); cv.v_(172,70,2,C('gold',2)); cv.v_(174,70,2,C('gold',2))
    put(cv,elenco.frames('godin','defeat','SE')[-1][0],184,114,1); put(cv,seat('morra',k,z=5,face='zz',lean=2,head=(0,1,-1),R=(5,7,2),L=(-5,7,2)),262,106,1,0); put(cv,seat('cuate',k,face='zz',lean=2,head=(0,1,-1),R=(5,7,2),L=(-5,7,2)),228,116,0,0)
    r=R(2); [cup_(cv,r.randrange(70,310),r.randrange(108,118),'red') for _ in range(7)]
    dogat(cv,292,113,k,1,1); return cv
# --- III. the office, eight sharp ---------------------------------------------------------------------------------
def s3(k):
    cv=Cv(W,H); cv.rect(0,0,W,92,C('white',2)); cv.rect(0,0,W,10,C('white',1)); [cv.v_(x,0,10,C('white',0)) for x in range(20,W,40)]; cv.h_(0,10,W,C('white',0))
    for i,x in enumerate((36,136,236)): on=not(i==1 and k in(2,4)); cv.rect(x,5,44,4,WH if on else C('white',2)); cv.h_(x,9,44,C('gold',4) if on else C('white',0))
    cv.rect(0,92,W,28,C('road',3)); r=R(8); [cv.h_(r.randrange(W),r.randrange(93,119),r.choice([3,5]),C('road',r.choice([2,4]))) for _ in range(120)]; cv.rect(0,89,W,3,C('road',2)); cv.h_(0,89,W,C('white',4))
    # the view everybody is paying for
    cv.rect(8,18,96,56,C('road',1)); sky_=Cv(92,52); sky_.rect(0,0,92,52,C('walk',4)); sky_.rect(0,22,92,30,C('walk',5))
    for x in range(0,92,2): sky_.px(x,21,C('walk',5))
    for x,w,h,l in((2,12,30,2),(16,9,22,3),(27,14,43,2),(43,10,28,3),(55,8,47,2),(65,13,34,3),(80,11,25,2)):
        sky_.rect(x,52-h,w,h,C('blue',l)); [sky_.h_(x+1,52-h+j,w-2,C('blue',l+1)) for j in range(2,h,3)]
    sky_.v_(59,1,5,C('blue',2)); sky_.poly([(27,9),(41,9),(41,4)],C('blue',2)); cv.p[20:72,10:102]=sky_.p; [cv.rect(x,18,2,56,C('road',1)) for x in(39,71)]; cv.rect(6,74,100,3,WH); cv.h_(6,77,100,C('white',0))
    # the chart, and the faces of a call that was going to be quick
    cv.rect(120,18,74,46,INK); cv.rect(122,20,70,42,C('blue',0)); q=[(0,22),(7,18),(14,24),(21,14),(28,19),(35,9),(42,30)]
    for (a,b_),(c,d) in zip(q,q[1:]): cv.line(125+a,26+b_,125+c,26+d,C('red',2) if d>25 else C('teal',3),2)
    cv.v_(124,23,36,C('road',3)); cv.h_(124,59,46,C('road',3))
    for i in range(3):
        y=22+i*13; cv.rect(174,y,16,12,C(('teal','brick','jaca')[i],2)); cv.rect(179,y+3,6,6,C('skin',3)); cv.rect(178,y+2,8,3,C('wood',0 if i!=1 else 3)); cv.rect(178,y+9,8,3,C('white',3)); cv.h_(180,y+6,1,INK); cv.h_(183,y+6,1,INK); (i==k%3) and [cv.h_(174,y,16,C('gold',3)),cv.h_(174,y+11,16,C('gold',3)),cv.v_(174,y,12,C('gold',3)),cv.v_(189,y,12,C('gold',3))]
    # eight o'clock, and it stays eight o'clock
    cv.ell(210,30,8,8,INK); cv.ell(210,30,6.6,6.6,WH); cv.v_(209,25,6,INK); cv.line(209,30,206,33,INK); a=k*pi/3; cv.line(209,30,209+5*sin(a),30-5*cos(a),C('red',2))
    cv.rect(228,20,34,26,C('wood',2)); cv.rect(230,22,30,22,C('gold',2)); [cv.rect(x,y,6,6,C(c,4)) for x,y,c in((232,24,'gold'),(241,26,'pink'),(250,24,'teal'),(234,34,'blue'),(244,35,'gold'))]
    # the rubber plant gave up in March; the water jug followed them here
    cv.rect(10,86,14,14,C('brick',2)); cv.h_(9,86,16,C('brick',3)); cv.line(17,86,17,70,C('wood',1)); [cv.line(17,72+i*3,17+d*9,80+i*3,C('leaf' if i<1 else 'gold',2),2) for i,d in enumerate((-1,1,-1))]
    cv.rect(284,70,18,30,C('white',3)); cv.v_(301,70,30,C('white',1)); cv.rect(287,76,12,8,C('white',1)); cv.rect(289,78,2,3,C('red',2)); cv.rect(295,78,2,3,C('blue',2)); jug(cv,293,70,1)
    # everyone who could have read the email
    put(cv,who('jefe','S',L=(-12,1,13+[0,1,2,2,1,0][k]),R=(6,4,11),face='shout' if k%2 else 'joy'),112,104)
    for x,w,f in((140,'godin','zz' if k<5 else 'blink'),(164,'morra','blink' if k in(1,2) else ''),(188,'cuate','zz')): put(cv,who(w,'S',z=k%2 if f=='zz' else 0,face=f,R=(4,5,9),L=(-4,5,9)),x,107)
    cv.rect(124,96,80,7,C('wood',3)); cv.h_(124,96,80,C('wood',4)); cv.rect(124,103,80,10,C('wood',2)); cv.h_(124,103,80,C('wood',1)); [cup_(cv,x,96,'blue') for x in(152,177)]; cv.rect(131,93,8,3,WH); cv.rect(192,94,8,2,WH)
    # their desk: the speaker holds up the screen now
    put(cv,who('yo3','SE',z=0,R=(5,6,11+(k%2)),L=(-5,6,11+(1-k%2)),face='blink' if k==3 else ''),234,107)
    speaker(cv,262,98); cv.rect(250,56,25,17,INK); cv.rect(252,58,21,13,C('leaf',1)); [cv.h_(252,60+j*3,21,C('leaf',2)) for j in range(4)]; [cv.v_(258+i*6,58,13,C('leaf',2)) for i in range(3)]; cv.rect(259,63+(k//2)*3-3,5,2,C('leaf',5))
    cv.rect(222,98,64,6,C('white',4)); cv.h_(222,103,64,C('white',1)); cv.rect(224,104,4,14,C('white',1)); cv.rect(280,104,4,14,C('white',0)); cv.rect(238,96,10,2,C('road',2))
    # basket tacos, breakfast and lunch
    x,y=270,113; cv.rect(x-9,y-9,20,9,C('wood',3)); [cv.px(x-9+i,y-9+j,C('wood',2)) for i in range(20) for j in range(9) if (i//2+j)%2]; cv.ell(x+1,y-10,10,4,C('blue',3)); cv.ell(x+1,y-11,7,2.4,C('gold',3)); [cv.v_(x-3+i*4,y-13-(k+i)%3,2,WH) for i in range(3)]
    dogat(cv,304,115,k,1); cv.rect(295,107,3,4,WH); cv.px(296,108,C('blue',2)); return cv
def s3e(k):
    from street import cibeles
    cv=Cv(W,H); sky(cv,[(C('jaca',2),18),(C('jaca',3),14),(C('pink',3),14),(C('brick',4),14),(C('gold',4),34)]); skyline(cv,88,C('pink',2),44,14,34,None,14,28); skyline(cv,94,C('jaca',1),45,12,26,True,16,30)
    for t in(14,60,262,306): cv.v_(t,62,34,C('ink',0)); cv.v_(t+1,62,34,C('wood',1)); [cv.blob(t+a,60-b,12,8,'jaca',1,4) for a,b in((-9,0),(9,1),(0,8))]
    cv.rect(0,94,W,26,C('walk',3)); cv.h_(0,94,W,C('walk',5)); r=R(6); [cv.h_(r.randrange(W),r.randrange(96,119),r.choice([5,8,12]),C('walk',r.choice([2,4]))) for _ in range(60)]; [cv.px(r.randrange(W),r.randrange(97,119),C('jaca',4)) for _ in range(50)]
    # the fountain, filled to the brim; the goddess has never signed a lease
    cx,cy=146,98; cv.ell(cx,cy+3,112,16,C('stone',1)); cv.ell(cx,cy,112,16,C('stone',4)); cv.ell(cx,cy-1,106,13,C('stone',2)); wv=lambda x,y:C('wave',(int((((x-cx)/2.6)**2+((y-cy)*3)**2)**.5/3)-k)%6); cv.ell(cx,cy,105,12.5,wv)
    cv.blit(cibeles(),cx,92)
    for x,d in((62,1),(230,-1)):                                               # two jets, falling inwards
        for t in range(26): y=94-round(30*4*(t/26)*(1-t/26)*.8); X=x+d*t*1.3; cv.px(X,y,C('blue',4) if (t+k)%3 else WH); cv.px(X,y+1,C('blue',3))
        [cv.px(x+d*34+(k*3+i*5)%9-4,93-(i+k)%3,WH) for i in range(4)]
    for i in range(224): x=cx-112+i; q=16*(1-((x-cx)/112)**2)**.5 if abs(x-cx)<112 else 0; yy=round(cy+q); cv.v_(x,yy-2,3,C('stone',5)); cv.v_(x,yy+1,5,C('stone',3 if (i//11)%2 else 2)); cv.px(x,yy+6,C('stone',0))
    put(cv,seat('yo3',k,'S',face='joy' if k<4 else '',R=(8,6,15+(k in(1,2))),L=(-5,5,9)),148,114); cv.rect(138,95-(k in(1,2)),6,2,C('gold',3)); cv.px(140,94-(k in(1,2)),C('leaf',3)); cv.px(142,94-(k in(1,2)),C('red',2))
    put(cv,seat('godin',k,face='joy',R=(6,6,12),L=(-6,5,9)),112,113); put(cv,seat('morra',k,face='joy' if k%4 else 'blink',R=(6,6,12),L=(-6,5,9)),184,113,1)
    q=[0,1,2,1,0,0][k]; put(cv,who('casero','SE',lean=1,R=(6,7,15+q),L=(-7,3,9),face='shout' if k in(1,2,3) else ''),272,114,1); cv.rect(254,84-q,10,14,INK); cv.rect(255,85-q,8,12,WH); [cv.h_(256,87-q+i*2,5+i%2,C('road',4)) for i in range(4)]; cv.rect(256,95-q,4,1,C('red',2))
    speaker(cv,40,113,k,1); notes(cv,46,86,k,C('jaca',5)); dogat(cv,72,115,k); [cv.px((i*47+k*3)%W,(i*31+k*9)%92+8,C('jaca',5)) for i in range(16)]
    return cv
# --- IV. the terrace, with a view of where it started --------------------------------------------------------------
def s4(k):
    cv=Cv(W,H); sky(cv,[(C('blue',0),20),(C('jaca',0),20),(C('jaca',1),18),(C('pink',1),14),(C('pink',2),30)]); stars(cv,30,34,k,5)
    skyline(cv,90,C('jaca',0),61,16,40,None,14,26); skyline(cv,98,C('blue',0),62,10,30,True,14,26)
    x=182; cv.v_(x,14,80,C('gold',1)); cv.v_(x+4,14,80,C('gold',1)); [cv.line(x,14+j,x+4,18+j,C('gold',2)) for j in range(0,80,5)]; cv.h_(x-26,14,74,C('gold',2)); cv.h_(x-26,17,74,C('gold',1)); [cv.line(x-26+i,17,x-23+i,14,C('gold',1)) for i in range(0,74,5)]; cv.line(x+2,6,x-24,14,C('gold',1)); cv.line(x+2,6,x+44,14,C('gold',1)); cv.v_(x+2,6,8,C('gold',2)); q=[0,1,2,3,2,1][k]; cv.v_(x+38,17,14+q,C('road',3)); cv.rect(x+34,31+q,9,4,C('brick',3)); cv.rect(x+1,4,3,2,C('red',3 if k%2 else 1))
    cv.rect(0,92,W,28,C('blue',0))
    # across the street: the same roof, the same hole, another price
    cv.rect(0,80,88,40,C('brick',1)); cv.h_(0,80,88,C('brick',3)); cv.v_(87,80,40,C('brick',0)); [cv.rect(x,y,8,10,C('glow',1)) or cv.h_(x,y,8,C('glow',2)) for x in(8,30,52,70) for y in(90,108)]
    tank(cv,14,80); cv.rect(34,52,46,28,C('stone',1)); [cv.h_(34,52+j,46,C('stone',0)) for j in range(0,28,6)]; cv.rect(37,56,40,24,C('jaca',1)); cv.rect(40,62,8,18,C('teal',1)); cv.rect(53,52,14,5,C('jaca',0)); cv.rect(54,75,18,3,C('white',2)); cv.rect(54,78,18,2,C('road',2)); cv.rect(72,72,4,3,C('pink',2))
    cv.rect(30,26,56,20,INK); cv.rect(31,27,54,18,WH); text(cv,41,30,'SE RENTA',C('red',2)); text(cv,45,37,'$38000',C('blue',1)); cv.v_(38,46,6,C('wood',1)); cv.v_(77,46,6,C('wood',1)); [cv.v_(q,24,3,C('lamp',1)) for q in(44,71)]
    # the terrace: teak, plants with names, bulbs
    cv.rect(100,98,220,22,C('wood',2)); cv.h_(100,98,220,C('wood',4)); [cv.h_(100,98+j,220,C('wood',1)) for j in(6,12,18)]; r=R(3); [cv.v_(r.randrange(102,318),98+j,6,C('wood',1)) for j in(0,6,12) for _ in range(6)]; cv.v_(99,98,22,C('wood',0))
    [cv.v_(x,80,18,C('road',3)) for x in range(102,320,24)]; cv.h_(100,80,220,C('white',2)); cv.h_(100,81,220,C('road',3))
    bulbs(cv,100,34,206,40,10,k,9); bulbs(cv,206,40,319,30,10,k+2,9); cv.v_(100,34,46,C('ink',0)); cv.v_(206,40,58,C('ink',0))
    def monstera(x,y,s,n):
        r=R(n); [ (cv.line(x,y,x+a,y-h,C('leaf',1)),cv.ell(x+a,y-h,6,4,C('leaf',2)),cv.ell(x+a-1,y-h-1,4,2,C('leaf',3)),cv.line(x+a-3,y-h+3,x+a+1,y-h,C('leaf',0))) for a,h in((-12,17),(-5,26),(6,24),(13,15),(1,14))]; cv.rect(x-6,y,12,11,C('white',3)); cv.h_(x-6,y,12,WH); cv.rect(x+3,y,3,11,C('white',1))
    monstera(113,98,1,2); monstera(309,94,1,3)
    # the bar, and a mezcal that arrives as weather
    cv.rect(222,62,66,3,C('wood',3)); [cv.rect(225+i*7,53+(i%3),4,9-(i%3),C(c,2+(i%2))) for i,c in enumerate(('teal','gold','brick','leaf','jaca','gold','teal','pink','gold'))]; cv.rect(222,42,66,2,C('wood',3)); [cv.rect(228+i*9,36,5,6,C('white',3)) for i in range(7)]; cv.v_(222,42,40,C('wood',1)); cv.v_(287,42,40,C('wood',1))
    put(cv,who('barista','S',R=(8,4,13),L=(-5,5,11),face='blink' if k==4 else ''),260,94)
    cv.rect(224,86,70,24,C('teal',1)); [cv.v_(224+i,88,22,C('teal',0) if i%6 else C('teal',2)) for i in range(0,70,3)]; cv.rect(222,83,74,4,C('white',4)); cv.h_(222,86,74,C('white',1))
    X=238; cv.ell(X,76,8,8,C('white',2)); cv.ell(X,77,6.4,6.4,C('white',3)); [cv.ell(X-3+((k+i*2)%6),79-((k+i*3)%6),2,1.6,C('white',4)) for i in range(3)]; cv.rect(X-1,66,2,2,C('gold',3)); cv.rect(X-8,82,16,1,C('wood',1)); cv.rect(X-9,83,18,1,C('white',2)); cv.line(X-5,73,X-3,71,WH)
    [cv.ell(X+11+i*4+(k+i)%2,80-i*3-(k%3),2.4,1.6,C('white',3)) for i in range(3)]
    cv.rect(274,76,7,7,C('blue',4)); cv.rect(275,77,3,3,WH)                       # the ice has a place of origin
    # them. they said that. out loud
    put(cv,who('yo4','SE',R=(6,7,17+(k in(2,3))),L=(-7,2,9),face='shout' if k in(1,2,4) else 'blink' if k==5 else ''),184,113); q=k in(2,3); cv.rect(192,92-q,4,3,C('gold',3)); cv.rect(191,89-q,6,3,C('white',3)); cv.rect(193,95-q,2,2,C('white',3)); [cv.px(193+(k+i)%3,86-i*3-k%3,WH) for i in range(3)]
    put(cv,elenco.frames('ella','film','SE')[k%len(elenco.frames('ella','film','SE'))][0],136,114)
    # the speaker is vintage now: plinth, rope, little card
    cv.rect(296,108,22,8,WH); cv.v_(317,108,8,C('white',1)); speaker(cv,307,108); cv.rect(290,110,5,4,WH); cv.h_(291,111,3,C('road',2))
    dogat(cv,214,114,k,0,1) ; return cv
def s4e(k):
    cv=Cv(W,H); roof(cv,k,'alba'); cv.rect(216,18,48,18,C('stone',0)); cv.rect(217,19,46,16,WH); text(cv,221,21,'SE RENTA',C('red',2)); text(cv,227,28,'$38000',C('blue',1)); cv.v_(222,36,4,C('wood',1)); cv.v_(257,36,4,C('wood',1))
    q=[0,1,2,2,1,0][k]; put(cv,who('yo4','SE',z=ZB[k],R=(7,8,12+q),L=(-7,2,8.5),face='shout' if k in(1,2) else ''),146,113)
    put(cv,who('casero','S',R=(10,1,13+q),L=(-10,1,13+q),head=(0,0,-(q>1)),face='joy'),180,113); bubble(cv,120,60,26,15,1); text(cv,125,65,'$1800',C('red',2)); cv.h_(124,67,20,C('red',1))
    speaker(cv,96,108); jug(cv,207,112); dogat(cv,62,112,k); return cv
# --- the rule each act changes, 32x32 -----------------------------------------------------------------------------
def tile(r,fn):
    cv=Cv(32,32); cv.rect(1,1,30,30,C(r,1)); cv.rect(1,1,30,1,C(r,3)); cv.rect(1,16,30,14,C(r,2)); fn(cv); cv.rect(0,0,32,1,INK); cv.rect(0,31,32,1,INK); cv.rect(0,0,1,32,INK); cv.rect(31,0,1,32,INK)
    for x,y in((0,0),(31,0),(0,31),(31,31)): cv.p[y,x]=0
    return cv
def i_jam(cv):                                                                # nose to tail, nobody moving
    for x,y,r in((9,14,'gold'),(23,14,'teal'),(16,28,'leaf')):
        cv.rect(x-6,y-10,13,10,INK); cv.rect(x-5,y-9,11,8,C(r,3)); cv.h_(x-5,y-9,11,C(r,4)); cv.rect(x-4,y-8,9,3,C('blue',1)); cv.px(x-3,y-8,C('blue',4)); cv.rect(x-5,y-4,2,2,WH); cv.rect(x+4,y-4,2,2,WH); cv.h_(x-2,y-3,5,C('ink',0)); cv.rect(x-5,y,3,2,INK); cv.rect(x+3,y,3,2,INK)
def i_march(cv):
    for x,y,r in((8,9,'white'),(24,7,'gold'),(16,4,'pink')): cv.v_(x,y+6,16,C('wood',3)); cv.rect(x-6,y-2,13,9,INK); cv.rect(x-5,y-1,11,7,C(r,4)); cv.h_(x-3,y+1,7,C('red',2)); cv.h_(x-3,y+3,5,C('red',2))
    for x,y,h,t in((6,24,'wood','leaf'),(16,21,'ink','red'),(26,24,'wood','jaca')): cv.ell(x,y,5,5,INK); cv.ell(x,y,4,4,C('skin',3)); cv.rect(x-4,y-4,8,3,C(h,1)); cv.h_(x-2,y+2,4,INK); cv.rect(x-4,y+4,8,8,C(t,2))
def i_rent(cv):
    cv.poly([(2,17),(12,6),(22,17)],INK); cv.poly([(4,16),(12,8),(20,16)],C('red',3)); cv.rect(4,16,16,13,INK); cv.rect(5,16,14,12,WH); cv.rect(10,21,5,7,C('teal',2)); cv.rect(6,19,3,3,C('blue',3)); cv.rect(16,19,2,3,C('blue',3))
    cv.poly([(19,12),(25,3),(31,12)],INK); cv.rect(22,11,7,15,INK); cv.poly([(21,11),(25,5),(29,11)],C('gold',3)); cv.rect(23,11,5,14,C('gold',3)); cv.v_(23,11,14,C('gold',4))
def i_developer(cv): c=who('broker','SE',tool='keys',R=(8,6,14),L=(-7,3,9)); cv.blit(c,14,41); cv.v_(27,4,26,C('gold',2)); cv.h_(18,4,13,C('gold',3)); cv.v_(20,5,6,C('white',3)); cv.rect(18,10,5,3,C('brick',3))
def icons(): return dict(event_hora_pico=tile('jaca',i_jam),event_marcha=tile('teal',i_march),event_subio_la_renta=tile('blue',i_rent),card_desarrollador=tile('pink',i_developer))
CUT={1:(128,36),2:(20,26),3:(104,14),4:(150,28)}                                # the 96x72 corner that stands for each act on the home page
def poster(n):
    x,y=CUT[n]; c=SCENES[str(n)](2); o=Cv(120,84); o.p=c.p[y:y+84,x:x+120].copy(); return o
SCENES={'1':s1,'1e':s1e,'2':s2,'2e':s2e,'3':s3,'3e':s3e,'4':s4,'4e':s4e}
def frames(name): return [SCENES[name](k) for k in range(N)]
def catalogue_campaign():
    """For juego.py: solid pictures, so nothing in them glows or lets the card through."""
    o={'stage_'+n.replace('e','_end'):(frames(n),['f%d'%k for k in range(N)],0) for n in SCENES}
    o.update({n:([c],None,0) for n,c in icons().items()}); return o
if __name__=='__main__':
    for n in sys.argv[2:] or SCENES: save(SCENES[n](2),f'{sys.argv[1]}/{n}.png',4)
