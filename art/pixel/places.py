"""Buildings and landmarks. Each returns a Cv whose origin is the building's front ground corner."""
from city import *
OFF=lambda side:0 if side=='l' else -1
def rooft(r,l):
    # waterproofed roof: big calm sheets with a seam every 14, and a dry puddle or two
    def f(a,b):
        a,b=int(a),int(b)
        if a%16==0: return C(r,l-1)
        if ((a-30)/9)**2+((b-22)/5)**2<1 or ((a-12)/5)**2+((b-40)/7)**2<1: return C(r,l-1)
        if a%16==1 and b%9<5: return C(r,l+1)
        return C(r,l)
    return f
def itext(cv,side,a,b,u,z,t,c,sh=None):
    """Lettering on a wall: every glyph stays upright and steps down as a block, so it stays legible."""
    for ch in t:
        w=len(FONT[ch][0]); m=u+w//2
        x,y=(a+u-b,(a+m+b)//2-z) if side=='l' else (a-b+u,(a+b-m)//2-z)
        text(cv,x,y,ch,c,sh); u+=w+1
def casona(seed=1,w=72,d=60,base='stone',bl=3,trim='white',shop='taqueria',flower='pink',door_r='teal'):
    """Porfirian corner house: cantera, French doors, iron balconies, a shop below and a whole life on the roof."""
    G,F,N=30,24,2; H=G+F*N+10; cv=Cv(w+d+60,H+(w+d)//2+110,d+30,H+(w+d)//2+80)
    a0,b0=-w,-d                                         # front corner sits at world (0,0)
    r=R(seed)
    cv.top(a0,b0,w,d,H-6,rooft('brick',2))      # roof terracotta tile
    # inner faces of the back parapet
    for i in range(w): x,y=P(a0+i,b0,H); [cv.px(x,y+q,C(base,bl)) for q in range(6)]; cv.px(x,y,C(trim,3))
    for i in range(d): x,y=P(a0,b0+i,H); [cv.px(x,y+q,C(base,bl-1)) for q in range(6)]; cv.px(x,y,C(trim,3))
    # rooftop: the cuarto de azotea, the tinaco, the gas tank, the laundry
    cv.box(a0+6,b0+5,H-6,26,22,19,'white',(3,3,1)); 
    x,y=P(a0+14,b0+27,H-6); cv.rect(x-3,y-11,6,12,C('teal',1)); cv.v_(x-3,y-11,12,INK)
    x,y=P(a0+25,b0+27,H-6); cv.rect(x-3,y-12,6,6,C('glass',1)); cv.rect(x-4,y-13,8,1,C('white',4)); cv.px(x+1,y-10,C('glass',3))
    tinaco(cv,a0+18,b0+14,H+13); antenna(cv,a0+30,b0+8,H+13)
    gas(cv,a0+44,b0+12,H-6); gas(cv,a0+50,b0+11,H-6); dish(cv,a0+60,b0+16,H-6)
    for side,L in(('l',w),('r',d)):
        f=Face(L,H,side); wall(f,base,bl,seed=seed+(side=='r'))
        # rusticated ground floor
        f.rect(0,H-G,L,G,f.c(trim,3)); 
        for y in range(H-G+4,H,5): f.h_(0,y,L,f.c(trim,2))
        for k,y in enumerate(range(H-G+4,H,5)):
            for x in range((k%2)*6,L,12): f.v_(x,y-4,4,f.c(trim,2))
        f.rect(0,H-4,L,4,f.c('road',2)); f.h_(0,H-4,L,f.c('road',3))
        for yy in range(10,H-G,4):                    # quoins on both ends
            f.rect(0,yy,4 if (yy//4)%2 else 6,3,f.c(trim,3)); f.rect(L-(4 if (yy//4)%2 else 6),yy,6,3,f.c(trim,3))
        cornice(f,0,trim,3); under(f,5,2)
        cornice(f,H-G-3,trim,3,0); under(f,H-G+1,2)
        f.h_(0,10+F-1,L,f.c(trim,3)); f.h_(0,10+F,L,f.c(base,bl-1))
        n=3 if L>62 else 2; st=L/n
        for fl in range(N):
            for k in range(n): window(f,int(st*k+st/2)-4,14+F*fl,9,17,trim,3,door_r)
        if side=='l' and shop=='taqueria':
            f.rect(5,H-20,38,20,INK); f.rect(6,H-19,36,17,f.c('gold',2)); f.rect(6,H-19,36,4,f.c('gold',1))
            f.rect(6,H-8,36,8,f.c('white',3)); talavera(f,6,H-8,36,8)
            f.rect(9,H-16,5,8,f.c('brick',2)); f.rect(10,H-17,3,2,f.c('gold',4)); f.rect(9,H-14,2,6,f.c('brick',4)); f.rect(20,H-15,16,1,f.c('white',4))
            for q in(21,25,30): f.rect(q,H-18,2,3,f.c('red',2)); f.px(q,H-18,f.c('red',3))
            door(f,52,H-22,11,22,'wood'); 
        elif side=='l' and shop=='cafe':
            glass(f,6,H-20,20,14); f.rect(5,H-6,22,2,f.c(trim,4)); f.v_(15,H-20,14,INK); f.rect(8,H-10,5,4,f.c('leaf',2)); f.rect(18,H-9,4,3,f.c('wood',3)); f.h_(18,H-14,6,C('lamp',0))
            door(f,33,H-22,10,22,'teal'); glass(f,50,H-20,15,14); f.rect(49,H-6,17,2,f.c(trim,4)); f.rect(53,H-11,8,5,f.c('gold',2))
        elif side=='l':
            shutter(f,6,H-21,24,20,'teal',2,'pink'); door(f,40,H-22,11,22,'wood')
        else:
            if shop=='cafe': glass(f,7,H-20,18,14); f.rect(6,H-6,20,2,f.c(trim,4)); door(f,36,H-22,10,22,'teal')
            else: shutter(f,7,H-20,20,19,'white',2,'jaca'); door(f,38,H-22,11,22,'wood')
        (cv.left if side=='l' else cv.right)(f,a0 if side=='l' else 0,0,H)
        for fl in range(N):
            for k in range(n):
                balcony(cv,side,a0 if side=='l' else 0,0,int(st*k+st/2)-8,17,H-14-F*fl-18,4,7,flower if (k+fl+seed)%3!=1 else None,seed+k+fl*5)
    if shop=='taqueria':
        awning(cv,'l',a0,0,3,42,24,11,6,'red'); 
        s=Face(40,9,'l'); sign(s,0,0,40,9,' ','gold','red',3,1,2); cv.left(s,a0+4,1,33); itext(cv,'l',a0+4,1,10,31,'TACOS',C('red',1),C('gold',2))
        awning(cv,'r',0,0,5,24,24,8,5,'teal')
    elif shop=='cafe':
        awning(cv,'l',a0,0,4,24,24,9,5,'teal'); awning(cv,'l',a0,0,48,19,24,9,5,'teal')
        s=Face(24,9,'l'); sign(s,0,0,24,9,' ','ink','white',1,4,0); cv.left(s,a0+26,2,35); itext(cv,'l',a0+26,2,5,33,'CAFE',C('white',4))
        awning(cv,'r',0,0,5,22,24,8,5,'teal')
    vines(cv,P(a0,0,H-2)[0]+2,P(a0,0,H-2)[1]+2,15,34,seed,flower)
    return cv
def deco(seed=2,w=56,d=56,base='teal',bl=3,name='HOTEL'):
    """Condesa art deco: stepped crown, vertical fins, a neon blade sign."""
    G,F,N=26,20,4; H=G+F*N+6; cv=Cv(w+d+60,H+(w+d)//2+110,d+30,H+(w+d)//2+80); a0,b0=-w,-d
    cv.top(a0,b0,w,d,H,rooft('road',2)); 
    for i in range(w): x,y=P(a0+i,b0,H+4); [cv.px(x,y+q,C(base,bl-1)) for q in range(4)]
    for i in range(d): x,y=P(a0,b0+i,H+4); [cv.px(x,y+q,C(base,bl-2)) for q in range(4)]
    cv.box(a0+12,b0+12,H,w-28,d-28,12,base,(bl+1,bl,bl-1)); cv.box(a0+18,b0+18,H+12,w-40,d-40,7,'white',(4,3,2)); 
    ac(cv,a0+44,b0+8,H); ac(cv,a0+44,b0+22,H); tinaco(cv,a0+8,b0+44,H,11,5)
    for side,L in(('l',w),('r',d)):
        f=Face(L,H+4,side); h=H+4; wall(f,base,bl,seed=seed,rough=.3)
        m=L//2
        for k in(6,m-14,m+13,L-7): f.rect(k-1,0,3,h-G,f.c('white',4)); f.v_(k+2,3,h-G-3,f.c(base,bl-2)); f.v_(k+1,0,h-G,f.c('white',2))
        f.rect(m-9,0,19,h-G,f.c('white',3)); 
        for q in range(-9,10,3): f.v_(m+q,0,12,f.c('white',2))
        f.rect(m-5,3,11,2,f.c('gold',2)); f.rect(m-3,6,7,2,f.c('gold',2)); f.rect(m-1,9,3,2,f.c('gold',2))
        for fl in range(N):
            y=15+F*fl
            glass(f,m-7,y,15,11); f.v_(m-2,y,11,f.c('white',4)); f.v_(m+3,y,11,f.c('white',4)); f.h_(m-7,y+5,15,f.c('white',3)); f.h_(m-8,y+11,17,f.c('white',4)); f.h_(m-8,y+12,17,f.c('white',1))
            for k in(9,L-17):
                glass(f,k,y,9,11); f.v_(k+4,y,11,f.c('white',3)); f.h_(k-1,y+11,11,f.c('white',4)); f.h_(k-1,y+12,11,f.c(base,bl-2)); f.h_(k-1,y-1,11,f.c('white',4))
        f.rect(0,h-G,L,G,f.c('ink',1) if False else f.c('jaca',1)); f.rect(0,h-G,L,2,f.c('white',4)); f.h_(0,h-G+2,L,f.c('jaca',0))
        glass(f,4,h-19,14,13); glass(f,L-18,h-19,14,13); f.rect(4,h-6,14,1,f.c('white',4)); f.rect(L-18,h-6,14,1,f.c('white',4))
        door(f,m-6,h-20,13,20,'gold'); f.rect(0,h-3,L,3,f.c('road',2))
        (cv.left if side=='l' else cv.right)(f,a0 if side=='l' else 0,0,H+4)
    cv.box(-w//2-11,0,20,22,8,3,'gold',(3,2,1))                # marquee
    s=Face(9,46,'l'); s.rect(0,0,9,46,C('ink',0)); s.rect(1,1,7,44,C('jaca',0))
    for i,ch in enumerate(name): None
    cv.box(-1,1,38,3,9,47,'ink',(1,1,0),False); cv.right(s,2,10,85)
    for i,ch in enumerate(name): itext(cv,'r',2,10,3,81-i*8,ch,C('neon',1),C('neon',0))
    return cv
def obra(seed=3,w=62,d=52):
    """The new building: glass, grey, a render of itself on the front. SE VENDE."""
    G,F,N=22,17,4; H=G+F*N; cv=Cv(w+d+60,H+(w+d)//2+110,d+30,H+(w+d)//2+80); a0,b0=-w,-d
    cv.top(a0,b0,w,d,H,rooft('white',2)); ac(cv,a0+8,b0+8,H); ac(cv,a0+22,b0+8,H); 
    # crane: slim mast and boom
    x,y=P(a0+16,b0+26,H)
    for q in range(0,62): cv.px(x-2,y-q,C('gold',2)); cv.px(x+2,y-q,C('gold',1)); cv.px(x-2+(q%5 if (q//5)%2 else 4-q%5),y-q,C('gold',1))
    for i in range(-16,52): cv.px(x+i,y-62-i//2,C('gold',3)); cv.px(x+i,y-58-i//2,C('gold',1)); cv.px(x+i,y-62-i//2+(i%5 if (i//5)%2 else 4-i%5),C('gold',2))
    cv.line(x,y-72,x+30,y-77,C('road',1)); cv.line(x,y-72,x-15,y-54,C('road',1)); cv.rect(x-2,y-72,5,12,C('gold',2)); cv.rect(x-17,y-54,6,6,C('road',2))
    cv.v_(x+44,y-84,30,C('road',2)); cv.rect(x+41,y-54,7,4,C('brick',2)); cv.h_(x+41,y-54,7,C('brick',3))
    for side,L in(('l',w),('r',d)):
        f=Face(L,H,side); wall(f,'white',2,seed=seed,rough=.2)
        for fl in range(N):
            y=3+F*fl; glass(f,2,y,L-4,12)
            for k in range(2,L-3,8): f.v_(k,y,12,f.c('road',1)); 
            for k in range(5,L-6,16):
                for q in range(9): f.px(k+q//1,y+10-q,C('glass',2)); f.px(k+q+1,y+10-q,C('glass',2 if q%3 else 3))
            f.h_(0,y+12,L,f.c('white',4)); f.rect(0,y+13,L,3,f.c('white',3)); f.h_(0,y+16,L,f.c('road',2))
        f.rect(0,H-G+3,L,G,f.c('gold',2))                       # hoarding
        for i in range(-20,L+20,8): 
            for q in range(5): 
                for z in range(4): f.px(i+q+z,H-1-z,INK)
        for k in range(0,L,14): f.v_(k,H-G+3,G-7,f.c('gold',1))
        f.h_(0,H-G+3,L,f.c('gold',3))
        (cv.left if side=='l' else cv.right)(f,a0 if side=='l' else 0,0,H)
    s=Face(50,22,'l'); s.rect(0,0,50,22,s.c('white',4)); s.rect(0,0,50,2,s.c('red',2));  s.h_(0,21,50,s.c('white',2))
    cv.left(s,a0+6,1,H-22); itext(cv,'l',a0+6,1,9,H-26,'SE VENDE',C('red',2)); itext(cv,'l',a0+6,1,6,H-35,'LOFTS',C('ink',0)); itext(cv,'l',a0+6,1,29,H-35,'100',C('ink',0))
    s=Face(40,10,'r'); s.off=0; sign(s,0,0,40,10,' ','pink','white',2,4,1); cv.right(s,1,-6,17); itext(cv,'r',1,-6,6,14,'PREVENTA'[:7]+'A' if 0 else 'DESDE $',C('white',4),C('pink',1))
    return cv
def vecindad(seed=4,w=66,d=60,base='brick',bl=3):
    """Two storeys, one patio, forty years of laundry."""
    H=62; cv=Cv(w+d+60,H+(w+d)//2+110,d+30,H+(w+d)//2+80); a0,b0=-w,-d; r=R(seed)
    cv.top(a0,b0,w,d,H-5,rooft('brick',1))
    cv.top(a0+18,b0+16,w-36,d-34,H-5,C('ink',0))
    for i in range(w): x,y=P(a0+i,b0,H); [cv.px(x,y+q,C(base,bl)) for q in range(5)]
    for i in range(d): x,y=P(a0,b0+i,H); [cv.px(x,y+q,C(base,bl-1)) for q in range(5)]
    tinaco(cv,a0+10,b0+9,H-5); tinaco(cv,a0+26,b0+8,H-5,11,5); antenna(cv,a0+44,b0+8,H-5); gas(cv,a0+54,b0+9,H-5)
    for side,L in(('l',w),('r',d)):
        f=Face(L,H,side); wall(f,base,bl,seed=seed,rough=1.2); 
        f.rect(0,H-20,L,20,f.c('blue',2)); f.h_(0,H-21,L,f.c('white',4)); 
        for _ in range(14): x=r.randrange(L-7); f.h_(x,r.randrange(H-18,H-4),r.choice([3,5]),f.c('blue',1))
        f.rect(0,0,L,2,f.c('white',4)); f.h_(0,2,L,f.c(base,bl-2))
        for k in range(3 if L>62 else 2):
            x=8+k*20+(3 if L<62 else 0); window(f,x,11,8,15,'white',4,'leaf',False)
        if side=='l':
            f.rect(26,H-26,15,26,f.c('white',4)); f.rect(28,H-24,11,24,INK); f.rect(29,H-20,9,20,f.c('ink',1)); f.rect(31,H-9,5,9,f.c('leaf',1)); f.rect(29,H-3,9,3,f.c('brick',2)); f.px(33,H-15,C('lamp',1)); f.px(33,H-14,C('lamp',0))
            None
            shutter(f,47,H-18,15,17,'white',3,'red')
        else: window(f,9,H-18,9,10,'white',4,'leaf',False); door(f,32,H-21,11,21,'leaf')
        (cv.left if side=='l' else cv.right)(f,a0 if side=='l' else 0,0,H)
    itext(cv,'l',a0,0,5,15,'ABARROTES'[:0]+'DONA',C('white',4),C('blue',1)); itext(cv,'l',a0,0,5,8,'LUPE',C('gold',3),C('blue',1)); x,y=P(a0+13,0,17); cv.h_(x,y,3,C('white',4))
    vines(cv,P(0,0,H)[0]+30,P(0,0,H)[1]-14,16,30,seed+1,'pink',-.5)
    return cv
def fachada(seed,w,d,base,bl,floors=3,trim='white'):
    """Quiet neighbours: same grammar, fewer words."""
    G,F=26,21; H=G+F*floors+6; cv=Cv(w+d+60,H+(w+d)//2+110,d+30,H+(w+d)//2+80); a0,b0=-w,-d; r=R(seed)
    cv.top(a0,b0,w,d,H-4,rooft('road',2))
    for i in range(w): x,y=P(a0+i,b0,H); [cv.px(x,y+q,C(base,bl)) for q in range(4)]; cv.px(x,y,C(trim,3))
    for i in range(d): x,y=P(a0,b0+i,H); [cv.px(x,y+q,C(base,bl-1)) for q in range(4)]; cv.px(x,y,C(trim,3))
    tinaco(cv,a0+12,b0+12,H-4); 
    if seed%2: antenna(cv,a0+w-14,b0+10,H-4)
    else: gas(cv,a0+w-16,b0+10,H-4); dish(cv,a0+w-28,b0+12,H-4)
    for side,L in(('l',w),('r',d)):
        f=Face(L,H,side); wall(f,base,bl,seed=seed+3); cornice(f,0,trim,3); under(f,5,2); n=max(2,L//20); st=L/n
        for fl in range(floors):
            for k in range(n): window(f,int(st*k+st/2)-4,10+F*fl,8,13,trim,3,['teal','wood','leaf'][seed%3],seed%2==0)
        f.rect(0,H-G,L,G,f.c(base,bl-1)); f.h_(0,H-G,L,f.c(trim,4)); f.h_(0,H-G+1,L,f.c(trim,1)); f.rect(0,H-3,L,3,f.c('road',2))
        shutter(f,5,H-20,18,19,'white',2,['jaca','pink','teal'][seed%3]); door(f,L-20,H-20,10,20,'wood')
        (cv.left if side=='l' else cv.right)(f,a0 if side=='l' else 0,0,H)
        for k in range(n):
            if (k+seed)%2: balcony(cv,side,a0 if side=='l' else 0,0,int(st*k+st/2)-7,14,H-10-F*(floors-2)-14,4,6,'pink' if seed%2 else 'gold',seed+k)
    return cv
