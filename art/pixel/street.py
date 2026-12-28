"""Cibeles, street furniture and traffic."""
from places import *
def cyl(cv,cx,cy,r,h,ramp,lo=0,hi=4,topc=None):
    """Upright drum: hard vertical light bands."""
    n=hi-lo
    for x in range(-int(r),int(r)+1):
        e=r/2*(max(0,1-(x/(r+.4))**2))**.5; u=x/r
        l=hi-1 if u<-.75 else hi if u<-.35 else hi-1 if u<.1 else hi-2 if u<.55 else max(lo,hi-3)
        y0,y1=round(cy-h+e),round(cy+e)
        for y in range(y0,y1+1): cv.px(cx+x,y,C(ramp,l))
        cv.px(cx+x,y1,C(ramp,max(0,l-2)))
    if topc is not None: cv.ell(cx+.5,cy-h,r+.5,r/2,topc)
def lion(cv,x,y,k=0):
    w='white'
    for dx,l in((-9,1),(5,1)): cv.rect(x+dx+2,y-7,3,7,C(w,l)); cv.rect(x+dx+2,y-1,4,2,C(w,l))
    cv.blob(x-5,y-10,8,5.5,w,1,4); cv.blob(x+1,y-10,7,4.5,w,1,4)
    cv.rect(x-11,y-8,3,8,C(w,2)); cv.v_(x-11,y-8,7,C(w,3)); cv.rect(x-11,y-1,5,2,C(w,3))
    cv.rect(x+6,y-9,3,8,C(w,3)); cv.v_(x+8,y-9,8,C(w,1)); cv.rect(x+6,y-1,5,2,C(w,3)); cv.h_(x+6,y-2,4,C(w,4))
    cv.ell(x+8,y-15,7.6,8,C(w,1)); cv.blob(x+7.5,y-15.5,6.6,7,w,1,3)            # mane
    for i in range(9):
        t=i/9*6.283; X,Y=x+8+np.cos(t)*5.6,y-15+np.sin(t)*6; cv.line(X,Y,x+8+np.cos(t)*7,y-15+np.sin(t)*7.4,C(w,0)); cv.px(X-1,Y-1,C(w,4 if np.sin(t)<.2 else 2))
    cv.ell(x+11,y-15,5,5.2,C(w,1)); cv.blob(x+11,y-15,4.4,4.6,w,3,4); cv.rect(x+13,y-14,3,3,C(w,4)); cv.px(x+15,y-14,INK); cv.h_(x+13,y-11,3,C(w,1)); cv.px(x+12,y-16,INK); cv.px(x+14,y-17,C(w,1)); cv.px(x+7,y-20,C(w,4)); cv.px(x+8,y-20,C(w,2))
    cv.line(x-12,y-11,x-16,y-15,C(w,2)); cv.line(x-16,y-15,x-15,y-18,C(w,3)); cv.rect(x-16,y-20,3,2,C(w,1))
def cibeles():
    cv=Cv(110,110,52,84)
    # rock
    for bx,by,rx,ry in((-14,0,20,9),(10,3,24,9),(24,6,16,7),(-4,6,26,8)): cv.blob(bx,by,rx,ry,'stone',0,4)
    for x,y in((-20,3),(-6,8),(8,6),(22,9),(30,5),(-12,-2)): cv.line(x,y,x+5,y+3,C('stone',1)); cv.h_(x+1,y-1,4,C('stone',5))
    o=Cv(110,110,52,84); lion(o,12,-4); o.outline(); cv.blit(o,0,0)
    # chariot + goddess
    o=Cv(110,110,52,84); w='white'
    o.poly([(-30,-22),(-24,-10),(2,-10),(6,-18),(2,-25),(-6,-19),(-22,-19),(-26,-26)],C(w,2)); o.line(-30,-22,-24,-10,C(w,4),2); o.line(-24,-20,-7,-20,C(w,4)); o.line(-6,-20,2,-25,C(w,4)); o.line(-22,-14,2,-14,C(w,1)); 
    for i in range(-20,2,5): o.rect(i,-17,2,2,C('gold',3))
    o.blob(-12,-24,10,9,w,1,4); o.blob(-5,-19,8,6,w,1,4)                  # lap and robe
    for x0,x1 in((-17,-20),(-12,-13),(-7,-4),(-3,2)): o.line(x0,-28,x1,-15,C(w,1)); o.line(x0+1,-28,x1+1,-15,C(w,4))
    o.blob(-12,-35,6.5,8,w,1,4); o.line(-15,-31,-8,-29,C(w,1)); o.line(-13,-40,-8,-33,C(w,2)); 
    o.line(-7,-38,1,-33,C(w,3),3); o.line(1,-33,5,-37,C(w,3),2); o.px(5,-38,C(w,4)); o.line(4,-47,6,-30,C('gold',2)); o.ell(4.5,-48,2.5,2.5,C('gold',3)); o.px(4,-49,C('gold',4))
    o.line(-17,-38,-22,-30,C(w,4),3); o.line(-22,-29,-18,-24,C(w,3),2)
    o.art(-19,-59,[
    "...y..y..y..y...",
    "...Y..Y..Y..Y...",
    "...YYyYYyYYYG...",
    "...GGGGGGGGGg...",
    "..xXXwwwwwwX....",
    ".xXwwwwwwwwwx...",
    ".xXwXxwwwwwww...",
    "xXwXxXwwwoowwx..",
    "xXwXxXwwwoowww..",
    "xXwXxXXwwwwwwwX.",
    "xXwXxXXwwwwwww..",
    "xXXXxxXXwwwxxx..",
    "xxXXx.xXXwwwww..",
    ".xxXx.xxXXXXX...",
    "..xx...xXXww....",
    "........xXww...."],{'y':C('gold',4),'Y':C('gold',3),'G':C('gold',2),'g':C('gold',1),'w':C(w,4),'X':C(w,2),'x':C(w,1),'o':C(w,0)})
    o.outline(); cv.blit(o,0,0)
    # wheel
    o=Cv(110,110,52,84); o.ell(-17,-6,9,9,C(w,3)); o.ell(-17,-6,6.6,6.6,C(w,0)); 
    for t in range(6): o.line(-17.5,-6.5,-17.5+6*np.cos(t*1.047),-6.5+6*np.sin(t*1.047),C(w,3))
    o.ell(-17,-6,2.6,2.6,C('gold',3)); o.px(-18,-7,C('gold',4)); o.outline(); cv.blit(o,0,0)
    o=Cv(110,110,52,84); lion(o,24,3); o.line(2,-12,16,-6,C('gold',2)); o.outline(); cv.blit(o,0,0)
    return cv
def fountain():
    cv=Cv(200,200,100,140); c=C
    def pav(x,y): return C('walk',4 if (int(np.arctan2(y*2,x)*14)%2) else 3)
    cyl(cv,0,0,80,5,'walk',1,5,pav); 
    cyl(cv,0,-4,70,11,'stone',1,5,C('stone',5)); 
    for k in range(-62,63,14):                                          # cartouches on the drum
        e=35*(1-(k/70.4)**2)**.5; y=round(-4+e-7); cv.rect(k-3,y,6,4,C('stone',2 if k<20 else 1)); cv.h_(k-3,y+4,6,C('stone',5 if k<0 else 3))
    def water(x,y):
        r=((x)**2+(2*(y+13))**2)**.5; a=np.arctan2(2*(y+13),x)
        k=int(r/3.2+np.sin(a*9)*.55+np.sin(a*4+1)*.6)
        if r>61.5 and y<-14: return C('blue',1)
        return C('wave',k%6)
    cv.ell(.5,-15,66,33,C('stone',3)); cv.ell(.5,-13,64,31.5,water)
    cyl(cv,0,-14,38,9,'stone',1,5,C('stone',5)); cv.ell(.5,-23,35.5,17,lambda x,y:C('stone',3) if y<-30 else water(x,y-9))
    cyl(cv,0,-20,26,12,'stone',0,4,C('stone',4))
    for k in(-15,0,14):                                                 # spouting masks
        y=round(-26+13*(1-(k/26.4)**2)**.5); cv.blob(k,y,3.4,3.4,'stone',1,5); cv.px(k-1,y-1,INK); cv.px(k+1,y-1,INK); cv.rect(k-1,y+1,2,2,INK)
    cv.blit(cibeles(),-1,-34)
    return cv
def lamp():
    cv=Cv(24,60,12,54); i='ink'
    cv.rect(-1,-36,2,36,C('teal',0)); cv.v_(-1,-36,36,C('teal',1)); cv.rect(-3,-4,6,4,C('teal',0)); cv.h_(-3,-4,6,C('teal',2)); cv.rect(-2,-14,4,2,C('teal',1)); cv.h_(-7,-36,14,C('teal',0)); cv.h_(-6,-37,12,C('teal',1))
    for x in(-7,6): cv.ell(x+.5,-41,3,3.4,C('lamp',0)); cv.rect(x-1,-43,2,2,C('lamp',1)); cv.h_(x-1,-45,3,C('teal',1))
    cv.ell(.5,-46,3.5,4,C('lamp',0)); cv.rect(-1,-48,2,3,C('lamp',1)); cv.rect(-1,-41,2,4,C('teal',1)); cv.h_(-1,-51,3,C('teal',1)); cv.px(0,-52,C('teal',2)); return cv
def puesto():
    """The taco stand: tarp, one bulb, a trompo that turns (drawn live), and a griddle."""
    cv=Cv(90,90,45,64); 
    cv.box(-20,-10,0,40,16,17,'blue',(3,2,1)); 
    f=Face(40,17,'l'); f.rect(0,0,40,17,f.c('blue',2)); f.rect(0,0,40,3,f.c('white',4)); f.h_(0,3,40,f.c('white',1)); f.rect(0,14,40,3,f.c('red',2)); cv.left(f,-20,6,17)
    itext(cv,'l',-20,6,7,12,'PASTOR',C('gold',3),C('blue',0))
    cv.top(-20,-10,40,16,17,C('white',3)); cv.top(-6,-7,20,9,18,C('road',1)); cv.top(-5,-6,18,7,18,C('road',2))
    for i,(a,b) in enumerate([(-3,-4),(2,-2),(7,-4),(11,-1),(-2,0)]): x,y=P(a,b,19); cv.rect(x,y,3,2,C('gold',3)); cv.px(x+1,y,C('brick',2))
    for a,b,col in((17,2,'red'),(17,-2,'leaf'),(-18,3,'gold')): x,y=P(a,b,18); cv.rect(x-1,y-3,3,4,C(col,2)); cv.px(x-1,y-3,C(col,3))
    for a,b in((-19,-9),(19,-9),(-19,6),(19,6)):
        x,y=P(a,b,17); cv.v_(x,y-24,25,C('white',2 if b<0 else 3))
    return cv
def tarp(r1='red',r2='gold',w=48,d=28):
    cv=Cv(110,70,48,50)
    for a in range(w):
        for t in range(d*2):
            b=t/2; z=round(8*np.sin(np.pi*a/w)*.5+3*np.sin(np.pi*b/d)); x,y=P(a-w//2,int(b)-d//2,z); col=(r1 if (a//6)%2 else r2); l=2 if (a//6)%2 else 3
            if col=='white': l=4 if a<w*.55 else 3
            k=C(col,l+(1 if b<3 and col!='white' else 0)-(1 if a>w*.7 else 0)); cv.px(x,y+1,k); cv.px(x,y,k)
        x,y=P(a-w//2,d//2,round(4*np.sin(np.pi*a/w))); col=r1 if (a//6)%2 else r2
        for q in range(4 if a%6 in(1,2,3,4) else 3): cv.px(x,y+q,C(col,1 if col!='white' else 2))
    for b in range(d): x,y=P(w//2-1,b-d//2,2); [cv.px(x+1,y+q,C(r1,0 if r1!='white' else 1)) for q in range(3)]
    return cv
def metro():
    cv=Cv(110,90,55,70)
    cv.top(-20,-13,40,26,0,C('walk',2)); cv.top(-17,-9,34,18,0,INK)
    for k in range(6): 
        for b in range(-9,9):
            for a in range(3): x,y=P(-17+k*5+a,b,-0); cv.px(x,y+0,C('walk',3-min(3,k//2))) 
    for b,z in((-13,1),):  cv.box(-20,b,0,40,3,11,'white',(4,3,2))
    cv.box(-20,-10,0,3,20,11,'white',(4,3,2)); 
    f=Face(40,12,'l'); f.rect(0,0,40,12,f.c('gold',2)); f.h_(0,0,40,f.c('gold',3)); f.rect(0,8,40,4,f.c('white',4)); cv.box(-20,10,0,40,3,11,'gold',(3,2,1)); cv.left(f,-20,13,12); itext(cv,'l',-20,13,9,11,'METRO',C('white',4),C('gold',1))
    x,y=P(-20,13,0); cv.rect(x-1,y-38,2,38,C('road',1)); cv.rect(x-7,y-52,14,15,C('gold',2)); cv.h_(x-7,y-52,14,C('gold',3)); cv.v_(x+6,y-52,15,C('gold',1)); text(cv,x-3,y-47,'M',C('white',4)); cv.h_(x-7,y-37,14,C('gold',0))
    return cv
def car(axis='a',dr=1,kind='taxi',bob=0):
    """Heading along world axis a or b. Wheels stay put, the body bobs one pixel."""
    cv=Cv(100,80,50,52); L,W=(40,20) if kind!='pesero' else (54,22)
    col,rf={'taxi':('pink','white'),'vocho':('leaf','leaf'),'pesero':('white','leaf'),'auto':('blue','blue'),'gas':('white','white')}[kind]
    def bx(l0,w0,z,l,w,h,ramp,lv):
        if axis=='a': cv.box(l0 if dr>0 else -l0-l,w0,z,l,w,h,ramp,lv)
        else: cv.box(w0,l0 if dr>0 else -l0-l,z,w,l,h,ramp,lv)
    lv=(3,2,1) if col in('pink','leaf','blue') else (4,3,2)
    hl,hw=L//2,W//2
    def wheels(side):
        for p in(-hl+8,hl-9):
            q=p*dr
            x,y=(P(q,hw,0) if axis=='a' else P(hw,q,0)); y-=2
            cv.ell(x+.5,y,3.6,4.2,INK); cv.ell(x+.5+(-.5 if axis=='a' else .5),y,1.8,2.2,C('white',2)); cv.px(x,y,C('white',4))
    z=3-bob
    if kind=='pesero':
        bx(-hl,-hw,z,L,W,24,'white',(4,3,2)); bx(-hl+14,-hw+6,z+24,L-28,W-12,3,'white',(4,2,1)); 
        n='l' if axis=='a' else 'r'; f=Face(L,24,n); f.rect(0,0,L,24,f.c('white',4)); f.rect(0,0,L,3,f.c('leaf',3)); 
        for k in range(4): glass(f,4+k*12+(0 if dr>0 else 2),5,9,8)
        f.rect(0,15,L,9,f.c('leaf',2)); f.h_(0,15,L,f.c('gold',3)); f.h_(0,23,L,INK)
        (cv.left if axis=='a' else cv.right)(f,-hl if axis=='a' else hw,hw if axis=='a' else hl,24+z)
        fr=Face(W,24,'r' if axis=='a' else 'l'); fr.rect(0,0,W,24,fr.c('white',4)); glass(fr,2,7,W-4,8); fr.rect(2,1,W-4,5,INK); fr.rect(4,2,W-8,3,C('lamp',0)); fr.rect(0,16,W,8,fr.c('leaf',2)); fr.h_(3,20,W-6,INK); fr.rect(1,18,3,3,C('lamp',1)); fr.rect(W-4,18,3,3,C('lamp',1))
        if dr>0: (cv.right if axis=='a' else cv.left)(fr,hl if axis=='a' else -hw,hw if axis=='a' else hl,24+z)
    else:
        bx(-hl,-hw,z,L,W,8,col,lv); bx(-hl+(9 if dr>0 else 9),-hw+2,z+8,20,W-4,8,rf,(4,3,2) if rf=='white' else lv)
        f=Face(20,8,'l' if axis=='a' else 'r'); f.rect(0,0,20,8,f.c(rf,3 if rf=='white' else 2)); glass(f,1,1,8,6); glass(f,11,1,8,6); o0=(-hl+9 if dr>0 else hl-29)
        if axis=='a': cv.left(f,o0,hw-2,z+16)
        else: cv.right(f,hw-2,o0+20,z+16)
        g=Face(W-4,8,'r' if axis=='a' else 'l'); glass(g,1,1,W-6,7)
        if axis=='a': cv.right(g,o0+20,hw-2,z+16)
        else: cv.left(g,-hw+2,o0+20,z+16)
        # bonnet lights / tail
        e=Face(W,8,'r' if axis=='a' else 'l'); e.rect(0,0,W,8,e.c(col,2)); e.h_(0,0,W,e.c(col,3)); lc=C('lamp',1) if dr>0 else C('red',2)
        e.rect(2,2,3,3,lc); e.rect(W-5,2,3,3,lc); e.rect(7,3,W-14,2,INK); e.h_(0,6,W,e.c('white',2)); e.h_(0,7,W,INK)
        if axis=='a': cv.right(e,hl,hw,z+8)
        else: cv.left(e,-hw,hl,z+8)
        # door line + stripe
        for i in range(L):
            x,y=P(-hl+i,hw,z+4) if axis=='a' else P(hw,hl-i-1,z+4)
            cv.px(x,y,C('white',4 if axis=='a' else 2) if kind=='taxi' else C(col,1)); 
            if i in(14,24): [cv.px(x,y+q,C(col,1 if axis=='a' else 0)) for q in range(-3,4)]
        if kind=='taxi': x,y=P(o0+10,0,z+17) if axis=='a' else P(0,o0+10,z+17); cv.rect(x-3,y-3,7,4,C('gold',3)); cv.h_(x-3,y+1,7,C('gold',1)); cv.h_(x-2,y-2,5,INK)
    wheels(0); cv.outline(); return cv

def jardinera(seed=1,fl='pink',w=26,d=12):
    cv=Cv(70,56,34,40); cv.box(-w//2,-d//2,0,w,d,6,'stone',(4,4,2)); cv.top(-w//2+2,-d//2+2,w-4,d-4,6,C('wood',0)); cl=[]
    for k in range(5): a=-w//2+4+k*(w-8)/4; x,y=P(round(a),0,10); cl.append((x,y+(k%2)*2,6,5))
    leaves(cv,cl,'leaf',seed,flower=fl,hi=4); return cv
def banca():
    cv=Cv(50,34,24,24)
    for a in(-10,9): x,y=P(a,2); cv.v_(x,y-5,6,INK); x,y=P(a,-2); cv.v_(x,y-5,5,INK)
    cv.box(-13,-4,5,26,8,2,'wood',(4,3,2)); 
    f=Face(26,7,'l'); f.rect(0,0,26,2,f.c('wood',4)); f.rect(0,3,26,2,f.c('wood',3)); cv.left(f,-13,-4,15); return cv
def kiosco():
    """Newsstand: covers clipped everywhere, one shelf of candy, a tired umbrella."""
    cv=Cv(80,80,40,56); cv.box(-13,-10,0,26,20,26,'teal',(3,2,1)); f=Face(26,26,'l'); f.rect(0,0,26,26,f.c('teal',2)); f.rect(2,5,22,12,INK); r=R(4)
    for j in range(2):
        for i in range(5): f.rect(3+i*4,6+j*5,3,4,f.c(r.choice(['red','gold','pink','blue','white']),3)); f.px(4+i*4,7+j*5,f.c('skin',4))
    f.rect(1,18,24,3,f.c('white',4)); 
    for i in range(7): f.px(3+i*3,18,f.c(['red','gold','leaf','pink'][i%4],2))
    cv.left(f,-13,10,26); cv.box(-16,-13,26,32,29,4,'gold',(3,2,1)); itext(cv,'l',-16,16,5,31,'REVISTAS'[:0]+'DIARIO',C('red',1)); 
    g=Face(20,26,'r'); g.rect(0,0,20,26,g.c('teal',2)); g.rect(3,4,14,17,g.c('pink',2)); g.rect(4,5,12,8,g.c('gold',3)); g.rect(6,15,8,1,g.c('white',4)); g.rect(6,17,6,1,g.c('white',4)); cv.right(g,13,10,26); return cv
def senal():
    cv=Cv(40,50,20,46); cv.rect(0,-40,2,40,C('white',2)); cv.v_(1,-40,40,C('white',1))
    for k,(y,c) in enumerate(((-41,'leaf'),(-33,'leaf'))): cv.rect(-15+k*4,y,31,7,C(c,1)); cv.h_(-15+k*4,y,31,C(c,2)); text(cv,-13+k*4,y+1,['ORIZABA','DURANGO'][k],C('white',4))
    return cv
def picado(k,n=9):
    """Papel picado: cut-paper flags on a sagging string. k = sway frame."""
    from math import sin,pi
    cv=Cv(n*13+8,46,2,6); L=n*13
    for x in range(L): cv.px(x,round(14*sin(pi*x/L)),C('white',2))
    for i in range(n):
        c=['pink','gold','teal','jaca','red','leaf'][i%6]; x0=i*13+1; ph=k/8*2*pi+i*.8
        for x in range(11):
            y0=round(14*sin(pi*(x0+x)/L))+1
            for j in range(10+(2 if (x%4) in(1,2) else 0)):
                hole=((x-5)**2+(j-4)**2 in(4,5)) or (j==8 and x%3==1) or (j==1 and x%3==1) or (x==5 and j==4)
                if hole: continue
                cv.px(x0+x+round(sin(ph+j*.22)*1.3*j/9),y0+j,C(c,(3 if (sin(ph+x*.5)>.2) else 2)))
    return cv

KIND={'taxi':('pink','white'),'vocho':('leaf','leaf'),'pesero':('white','leaf'),'auto':('blue','blue')}
def carside(kind,dr=1):
    """Heading straight across the screen: the 45-degree in-between that makes a roundabout turn."""
    col,rf=KIND[kind]; bus=kind=='pesero'; L=70 if bus else 52; cv=Cv(100,60,50,44); h=L//2; m=3 if col!='white' else 4
    if bus:
        cv.rect(-h,-34,L,8,C('white',4)); cv.rect(-h+12,-33,L-24,4,C('white',3)); cv.rect(-h,-27,L,22,C('white',3)); cv.rect(-h,-26,L,2,C('leaf',3)); cv.rect(-h,-13,L,9,C('leaf',2)); cv.h_(-h,-13,L,C('gold',3)); cv.h_(-h,-5,L,C('leaf',0))
        for k in range(5): f=Face(10,9,'l'); glass(f,0,0,10,9); cv.blit(f,-h+4+k*13,-23)
        cv.rect(h-3,-11,3,3,C('lamp',1)); cv.rect(-h,-11,2,4,C('red',2))
    else:
        cv.rect(-h,-19,L,7,C(col,m)); cv.rect(-h,-13,L,9,C(col,m-1)); cv.h_(-h+1,-19,L-2,C(col,m+1 if m<4 else 4)); cv.h_(-h,-9,L,C('white',4) if kind=='taxi' else C(col,1)); cv.h_(-h,-5,L,INK); cv.h_(-h,-6,L,C('white',2))
        cv.poly([(-h+10,-13),(-h+15,-25),(h-19,-25),(h-12,-13)],C(rf,2 if rf!='white' else 3)); cv.poly([(-h+13,-24),(-h+16,-29),(h-20,-29),(h-17,-24)],C(rf,3 if rf!='white' else 4))
        for x in(-h+15,-h+25): f=Face(8,7,'l'); glass(f,0,0,8,7); cv.blit(f,x,-22)
        cv.px(h-15,-15,C('glass',2)); cv.v_(-h+24,-12,6,C(col,1)); cv.v_(-h+36,-12,6,C(col,1))
        cv.rect(h-2,-14,2,4,C('lamp',1)); cv.rect(-h,-14,2,4,C('red',2)); 
        if kind=='taxi': cv.rect(-4,-32,8,4,C('gold',3)); cv.h_(-3,-31,6,INK); cv.h_(-4,-29,8,C('gold',1))
    for x in(-h+10,h-11):
        cv.ell(x+.5,-4,4.6,4.6,INK); cv.ell(x+.5,-4,2.4,2.4,C('white',2)); cv.px(x,-5,C('white',4))
    cv.outline()
    if dr<0:
        o=Cv(100,60,49,44); o.p=cv.p[:,::-1].copy(); return o
    return cv
def carfront(kind,to=1):
    col,rf=KIND[kind]; bus=kind=='pesero'; W=30 if bus else 28; h=W//2; cv=Cv(60,80,30,62); m=2 if col!='white' else 3
    for x in(-h+1,h-6): cv.rect(x,-5,5,6,INK)
    if bus:
        cv.rect(-h,-52,W,20,C('white',4)); cv.rect(-h+5,-49,W-10,14,C('white',3)); cv.rect(-h,-32,W,28,C('white',3)); f=Face(W-4,10,'l'); glass(f,0,0,W-4,10); cv.blit(f,-h+2,-24)
        cv.rect(-h+2,-31,W-4,5,INK); 
        if to>0: cv.rect(-h+4,-30,W-8,3,C('lamp',0))
        cv.rect(-h,-13,W,9,C('leaf',2)); cv.h_(-h,-13,W,C('gold',3)); cv.rect(-h+7,-9,W-14,3,INK)
        for x in(-h+2,h-5): cv.rect(x,-10,3,3,C('lamp',1) if to>0 else C('red',2))
    else:
        k0=-32
        cv.rect(-h,-27,W,17,C(col,m+1)); cv.h_(-h+1,-27,W-2,C(col,m+1)); cv.rect(-h+3,k0-6 if to>0 else k0-2,W-6,14,C(rf,4 if rf=='white' else 3)); f=Face(W-8,7,'l'); glass(f,0,0,W-8,7); cv.blit(f,-h+4,k0+8 if to>0 else k0+11)
        cv.v_(-h+6,-16,6,C(col,m)); cv.v_(h-7,-16,6,C(col,m)); cv.rect(-h,-12,W,8,C(col,m)); cv.h_(-h,-12,W,C(col,m+1)); cv.rect(-h+8,-10,W-16,3,INK); cv.h_(-h,-5,W,C('white',2)); cv.h_(-h,-4,W,INK)
        for x in(-h+2,h-6): cv.rect(x,-10,4,3,C('lamp',1) if to>0 else C('red',2))
        if kind=='taxi': y=k0-8 if to>0 else k0-4; cv.rect(-4,y,8,4,C('gold',3)); cv.h_(-3,y+1,6,INK)
    cv.outline(); return cv
