"""The scenery of the opening: a street in La Roma at dawn, from the Metro to Cibeles, seen from the front.
The people come from their own sheets; game/ui/intro.gd says who walks where and when.
python intro.py OUT.png puts the layers together to look at them."""
import sys
from campana import *
from city import Face,wall,cornice,window,door,shutter,sign
LEFT,WIDE,TALL=-200,1010,132            # the street runs from x=-200 to 810; its last row stands on the pavement
def flat(cv,f,x): cv.blit(f,x-LEFT,TALL-f.h)
def front(w,h,ramp,l,seed,floors,shop=None,frame='white',dr='teal',awn=None):
    """A façade straight on: shop below, windows above, and one more thing on the roof than the permit says."""
    f=Face(w,h,'l'); wall(f,ramp,l,seed=seed); cornice(f,0,ramp,l); r=R(seed); f.rect(0,h-5,w,5,f.c('stone',1)); f.v_(0,4,h-4,f.c(ramp,l+1)); f.v_(w-1,4,h-4,f.c(ramp,l-1))
    n=max(2,w//24); gap=w/n; top=h-34
    for j in range(floors):
        y=12+j*((top-10)//floors)
        for i in range(n):
            x=round(gap*(i+.5))-5; window(f,x,y,10,15,frame,3,dr)
            if r.random()<.45: f.rect(x-3,y+12,16,1,INK); [f.v_(x-3+q,y+12,5,INK) for q in range(0,17,3)]; f.h_(x-3,y+17,16,INK); r.random()<.7 and [f.rect(x-2+q*4,y+10+q%2,3,3,C('leaf',3-q%2)) for q in range(4)]
    f.h_(0,top+2,w,f.c(ramp,l-1)); f.h_(0,top+3,w,f.c(ramp,l+1))
    if shop is None: door(f,w//2-6,h-26,12,25,dr); window(f,9,h-24,10,14,frame,3,dr); window(f,w-19,h-24,10,14,frame,3,dr)
    else:
        name,bg,fg=shop; sign(f,4,top+5,w-8,9,name,bg,fg); shutter(f,8,h-20,w-16,20,'white',2)
    return f
def street():
    cv=Cv(WIDE,TALL,0,0)
    # what is behind the roofs of the square: trees, and nobody's idea of a view
    for x,s in((318,1),(352,2),(530,3),(566,4)): cv.v_(x-LEFT,88,44,C('ink',0)); cv.rect(x-LEFT-1,90,3,42,C('wood',1)); [cv.blob(x-LEFT+a,86-b,15,10,'jaca',1,4) for a,b in((-12,0),(12,2),(0,11),(-3,-3))]
    row=[(-200,64,104,'jaca',3,31,3,None),(-136,58,92,'stone',3,32,2,('PAPELERIA','blue','white')),(-78,66,112,'teal',3,33,3,None),(-12,76,98,'brick',3,34,2,('TORTILLAS','gold','ink')),
         (64,62,108,'stone',4,35,3,None),(222,78,96,'pink',3,37,2,None),(598,70,108,'gold',3,38,3,('ESTETICA','pink','white')),(668,62,94,'teal',4,39,2,None),(730,80,112,'brick',4,40,3,('ABARROTES','red','white'))]
    for x,w,h,ra,l,sd,fl,shop in row: flat(cv,front(w,h,ra,l,sd,fl,shop),x)
    # the taqueria: its shutter is another drawing, so that it can open
    f=front(96,88,'white',4,36,1); f.rect(0,48,96,40,f.c('white',4)); [f.rect(q*6,48+j*6,6,6,f.c('red',2)) for q in range(16) for j in(5,6) if (q+j)%2]; sign(f,6,38,84,11,'TACOS AL PASTOR','red','gold')
    f.rect(12,54,72,29,C('ink',0)); f.rect(13,55,70,28,C('lamp',0)); f.rect(13,55,70,3,C('gold',2)); [f.v_(x,58,8,C('wood',2)) for x in(24,40,56,72)]; [f.rect(x-2,64,5,4,C('leaf',2)) for x in(24,72)]
    f.rect(60,60,2,20,C('road',3)); [f.h_(61-w_//2,61+j,w_,C('brick',3+(j%3==0))) for j,w_ in enumerate((4,7,9,10,10,9,9,8,7,6,5,4))]; f.rect(59,58,4,3,C('gold',4)); f.rect(13,78,70,5,C('white',3)); f.h_(13,78,70,WH); flat(cv,f,126)
    for x,k in((-120,3),(30,1),(250,2),(690,5)):
        h=int(np.nonzero(cv.p[:,x-LEFT])[0][0]); t=Cv(40,40,20,34); tank(t,0,0); cv.blit(t,x-LEFT,h)
    for a,b in((-60,-20),(226,292)):                                         # washing, because it is Tuesday
        h=min(int(np.nonzero(cv.p[:,a+4-LEFT])[0][0]),int(np.nonzero(cv.p[:,b-4-LEFT])[0][0])); cv.v_(a-LEFT,h-12,12,C('road',3)); cv.v_(b-LEFT,h-12,12,C('road',3)); cv.h_(a-LEFT,h-12,b-a,C('road',4)); [cv.rect(a-LEFT+5+i*11,h-11,7,8-(i%2)*2,C(q,4)) for i,q in enumerate(('pink','white','teal','gold','jaca')) if a+16+i*11<b]
    return cv
def metal(k):
    """The shutter, 0 down to 5 all the way up."""
    cv=Cv(72,29,0,0); h=29-k*5
    if h<5: h=4
    f=Face(72,h,'l'); shutter(f,0,0,72,h,'white',2); f.h_(0,h-1,72,C('white',4)); f.rect(33,h-3,6,2,C('ink',0)); cv.blit(f,0,0); return cv
def far():
    cv=Cv(640,90,0,0); volcano(cv,150,74,150,48,C('jaca',2),C('pink',4)); volcano(cv,250,76,120,34,C('jaca',2),C('jaca',3))
    for i in range(3): cv.ell(158+i*6,22-i*4,5+i,3,C('pink',4))
    for x in(0,320):
        t=Cv(W,90,0,0); skyline(t,78,C('jaca',2),71+x,8,24,None,12,24); tower(t,236,80,C('jaca',1)); skyline(t,88,C('jaca',1),72+x,6,18,True,14,28); cv.blit(t,x,0)
    return cv
SKY=dict(noche=[(C('ink',0),40),(C('blue',0),40),(C('jaca',0),36),(C('jaca',1),30)],antes=[(C('blue',0),34),(C('jaca',0),30),(C('jaca',1),30),(C('pink',1),26),(C('pink',2),26)],alba=[(C('jaca',2),30),(C('jaca',3),26),(C('pink',3),28),(C('brick',4),28),(C('gold',4),34)],dia=[(C('blue',3),44),(C('blue',4),44),(C('walk',5),30),(C('gold',4),28)])
def heaven(n): cv=Cv(W,146); sky(cv,SKY[n]); return cv
def ground():
    cv=Cv(320,60); cv.rect(0,0,320,30,C('walk',3)); cv.h_(0,0,320,C('walk',5)); r=R(6); [cv.h_(r.randrange(320),r.randrange(2,27),r.choice([5,8,12]),C('walk',r.choice([2,4]))) for _ in range(60)]
    for x in range(0,320,40): cv.line(x,1,x-9,27,C('walk',2))
    cv.rect(0,27,320,3,C('stone',4)); cv.h_(0,29,320,C('stone',1)); cv.rect(0,30,320,30,C('road',1)); [cv.h_(r.randrange(320),r.randrange(32,59),r.choice([3,6]),C('road',r.choice([0,2]))) for _ in range(60)]; [cv.rect(x,44,22,2,C('gold',3)) for x in range(9,320,53)]; return cv
def fuente(k):
    from street import cibeles
    cv=Cv(240,120); cx,cy=120,98; cv.ell(cx,cy+3,112,16,C('stone',1)); cv.ell(cx,cy,112,16,C('stone',4)); cv.ell(cx,cy-1,106,13,C('stone',2)); wv=lambda x,y:C('wave',(int((((x-cx)/2.6)**2+((y-cy)*3)**2)**.5/3)-k)%6); cv.ell(cx,cy,105,12.5,wv); cv.blit(cibeles(),cx,92)
    for x,d in((36,1),(204,-1)):
        for t in range(26): y=94-round(30*4*(t/26)*(1-t/26)*.8); X=x+d*t*1.3; cv.px(X,y,C('blue',4) if (t+k)%3 else WH); cv.px(X,y+1,C('blue',3))
        [cv.px(x+d*34+(k*3+i*5)%9-4,93-(i+k)%3,WH) for i in range(4)]
    for i in range(224): x=cx-112+i; q=16*(1-((x-cx)/112)**2)**.5; yy=round(cy+q); cv.v_(x,yy-2,3,C('stone',5)); cv.v_(x,yy+1,5,C('stone',3 if (i//11)%2 else 2)); cv.px(x,yy+6,C('stone',0))
    return cv
def boca(part):
    """The way out of the Metro: what stands behind whoever comes up (0) and the wall in front of them (1)."""
    cv=Cv(70,74,0,0)
    if part==0:
        cv.rect(8,40,46,34,C('ink',0)); [cv.rect(8+j*8,44+j*6,46-j*8,3,C('road',2)) for j in range(5)]; cv.rect(8,38,46,3,C('white',3)); cv.v_(8,38,36,C('white',3))
        cv.v_(10,6,34,C('road',1)); cv.rect(2,0,18,17,INK); cv.rect(3,1,16,15,C('gold',2)); cv.h_(3,1,16,C('gold',3)); text(cv,9,6,'M',WH)
    else: cv.rect(6,50,46,24,C('white',3)); cv.h_(6,50,46,WH); cv.rect(6,56,46,9,C('gold',2)); cv.h_(6,56,46,C('gold',3)); text(cv,18,58,'METRO',WH); cv.v_(51,50,24,C('white',1)); cv.h_(6,73,46,C('stone',1))
    return cv
def carrito(k):
    cv=Cv(28,34,14,32); speaker(cv,0,-4,k,1); cv.rect(-10,-4,20,2,C('wood',3)); cv.h_(-10,-3,20,C('wood',1))
    for x in(-7,6): cv.ell(x+.5,-.5,2.4,2.4,INK); cv.px(x+(k%2),-1,C('white',3))
    cv.outline(); return cv
# --- the endings happen on the same street ---
SITS=('foraneo','asambleista','godin','mirrey','broker','barista','bicitaxista','cocinera')
def sit(w,k,club):
    """On a crate with a taco, one bite every six beats. Whoever fought can sit."""
    cv=Cv(40,44,20,38); up=k in(2,3); cv.rect(-8,-7,14,8,C('gold',1)); cv.h_(-8,-7,14,C('gold',3)); [cv.v_(x,-6,6,C('wood',1)) for x in(-5,-1,3)]; cv.h_(-8,0,14,C('wood',0))
    c=seat(w,k,'SE',tool=None,z=ZB[k],R=(3,7,20) if up else (6,7,13),L=(-5,6,9),face='blink' if up else ''); p=c.p.copy()
    for l in range(4): p[c.p==IDX['tela'][l]]=C('club' if club=='blue' else 'tela',l)
    c.p=p; cv.blit(c,0,-4); x,y=(4,-21) if up else (8,-15); cv.h_(x-1,y,4,C('gold',4)); cv.h_(x-1,y+1,4,C('gold',2)); cv.h_(x,y-1,2,C('leaf',3)); cv.px(x+1,y-1,C('red',2)); return cv
def lona(k):
    """The blue tarp that goes up on every pavement at the first drop, full of water in the middle."""
    cv=Cv(136,74,0,0)
    for x in(3,131): cv.v_(x,4,68,C('wood',3)); cv.v_(x+1,4,68,C('wood',1))
    for x in range(134):
        d=round(4*sin(pi*x/133)+1.2*sin(x/9+k*pi/3)); cv.v_(x,2+d,9,C('blue',2 if (x//17)%2 else 3)); cv.px(x,2+d,C('blue',4)); cv.px(x,10+d,C('blue',1))
    for i in range(5): cv.v_(12+i*27,14+(k*4+i*7)%22,3,C('blue',4))
    return cv
def catalogue_intro():
    o={'intro_street':([street()],None),'intro_far':([far()],None),'intro_ground':([ground()],None),'intro_sky':([heaven(n) for n in SKY],['f%d'%k for k in range(4)]),'intro_shutter':([metal(k) for k in range(6)],['f%d'%k for k in range(6)]),
       'intro_fuente':([fuente(k) for k in range(6)],['f%d'%k for k in range(6)]),'intro_metro':([boca(0),boca(1)],['f0','f1']),'intro_carrito':([carrito(0),carrito(1)],['f0','f1'])}
    b=['f%d'%k for k in range(6)]; o['intro_lona']=([lona(k) for k in range(6)],b)
    for w in SITS:
        for club in('blue','red'): o['intro_sit_%s_%s'%(w,club)]=([sit(w,k,club) for k in range(6)],b)
    return {n:(c,f,0) for n,(c,f) in o.items()}
if __name__=='__main__':
    big=Cv(1010,560,0,0); st=street(); big.blit(heaven('alba'),0,0); big.blit(heaven('alba'),320,0); big.blit(heaven('dia'),640,0); big.blit(heaven('dia'),960,0); big.blit(far(),0,50); big.blit(far(),640,50); big.blit(st,0,8); [big.blit(ground(),x,140) for x in(0,320,640,960)]
    big.blit(metal(2),126-LEFT+12,8+TALL-88+54); big.blit(fuente(0),430-120-LEFT,40); big.blit(boca(0),70-LEFT,72); big.blit(boca(1),70-LEFT,72); big.blit(carrito(0),140-LEFT,156); [big.blit(heaven(n),i*250,240) for i,n in enumerate(SKY)]; big.blit(carrito(1),60,430)
    save(big,sys.argv[1],2)
