"""Landmark plates: Glorieta de los Insurgentes, the university stadium, the castle on the hill."""
from vida import *
def insurgentes():
    cv=Cv(330,230,165,104); r=R(3); RX,RY=128,64; DP=22
    cv.ell(.5,0,158,79,C('road',2)); cv.ell(.5,0,136,68,C('walk',4)); cv.ell(.5,0,133,66.5,C('walk',3))
    for t in np.arange(0,6.28,.13):                                     # lane marks
        if int(t/.13)%3: cv.px(cos(t)*147,sin(t)*73.5,C('white',3)); cv.px(cos(t)*147+1,sin(t)*73.5,C('white',3))
    # the sunken floor and the curved wall around it
    def inside(x,y):
        q=((x+.5)/RX)**2+((y+.5-DP)/RY)**2
        if q<=1:
            a=np.arctan2((y-DP)*2,x); d=q**.5; k=int(d*11); m=int(a*(6+k*2)/1.0)
            return C('walk',3 if (k+m)%2 else 4) if k%4 else C('brick',3 if d>.5 else 2)
        yt=-RY*(max(0,1-((x+.5)/RX)**2))**.5; z=y-yt; u=np.arcsin(max(-1,min(1,x/RX))); b=u*RX/8.2; n=int(np.floor(b)); f=b-n
        lit=3 if x<30 else 2
        if z<3: return C('stone',lit+1)
        if z<7: return C(['red','gold','teal','pink','blue','leaf'][n%6],2 if x<30 else 1)
        if f<.12: return C('stone',lit)
        if z<DP-1: return C('glow',1 if (z+int(f*6))%5 else 2) if n%3 else C('white',2 if int(z)%3 else 1)
        return C('stone',1)
    cv.ell(.5,0,RX,RY,inside)
    sh=cv.p.copy(); yy,xx=np.mgrid[0:cv.h,0:cv.w]; X=xx-cv.ox; Y=yy-cv.oy; m=((X-26)/54)**2+((Y-DP-6)/22)**2<1; cv.p[m]=SHADE[cv.p[m]]
    # station: a drum carved with symbols of our own
    cyl(cv,0,DP,42,24,'stone',1,5,C('stone',5)); 
    GL=[['.##.','#..#','#.##','.##.'],['#..#','####','.##.','#..#'],['##.#','.#.#','#.#.','#.##'],['.##.','####','#..#','####']]
    for j in range(2):
        for i,k in enumerate(range(-36,37,9)):
            e=21*(max(0,1-(k/42.4)**2))**.5; y=round(DP+e-20+j*9); l=3 if k<-6 else 2 if k<18 else 1
            cv.rect(k-3,y,7,7,C('stone',l)); g=GL[(i*3+j)%4]; [cv.px(k-2+x,y+1+q,C('stone',5 if k<10 else 3)) for q in range(4) for x in range(4) if g[q][x]=='#']
    cv.rect(-7,DP+9,15,13,INK); cv.rect(-6,DP+9,13,3,C('gold',2)); [cv.h_(-6,DP+13+q*2,13,C('road',2+q//2)) for q in range(4)]
    cyl(cv,0,DP-24,33,3,'stone',2,5,C('stone',4)); cv.ell(.5,DP-27,24,12,C('stone',3)); cv.ell(.5,DP-27,22,11,C('leaf',2)); leaves(cv,[(-10,DP-30,10,6),(6,DP-32,11,7),(0,DP-26,12,6)],'leaf',4,flower='pink',hi=4)
    # stairs and passages
    for s in(-1,1):
        x0=s*112
        for k in range(8): cv.h_(x0-8+(-s)*k*3,DP-2-(7-k)*3+6,17,C('walk',5)); cv.rect(x0-8+(-s)*k*3,DP-1-(7-k)*3+6,17,2,C('walk',2))
    x,y=60,DP+22; cv.rect(x,y-34,2,34,C('road',1)); cv.rect(x-7,y-50,17,17,C('pink',2)); cv.h_(x-7,y-50,17,C('pink',3)); cv.rect(x-3,y-43,8,5,C('white',4)); cv.rect(x-1,y-46,4,3,C('white',4)); cv.px(x+1,y-37,C('white',4))   # our own bell, metro style
    for k,x,y in(('pesero_f',0,-66),): cv.blit(carside('pesero',-1),x-52,y+4)
    cv.blit(carside('taxi',-1),62,-62); cv.blit(car('b',-1,'taxi'),-142,-14) if False else None
    for ks,x,y in(('taxi',-40,82),('vocho',34,83)): cv.blit(carside(ks,1),x,y)
    return cv
def estadio():
    cv=Cv(330,230,165,140); r=R(9); RX,RY,H=140,70,46
    for y in range(-80,84):
        for x in range(-164,165):
            if (x/162)**2+(y/82)**2<1: cv.px(x,y,C('leaf',2 if r.random()<.93 else 3))
    for z in range(H):                                                  # a sloped crater of lava stone
        q=1-z/H*.16
        def rock(x,y,z=z):
            u=x/RX+((int(x)+int(y))%2)*.07+((int(x)//2+int(y))%3)*.04; l=4 if u<-.72 else 3 if u<-.3 else 2 if u<.3 else 1 if u<.75 else 0; h=(int(x)//5*7+z//4*13)%7
            return C('wood' if h==2 else 'road',l+(1 if h==1 else 0)-(1 if z%4==0 else 0))
        cv.ell(.5,-z,RX*q,RY*q,rock)
    q=.84; top=-H; cv.ell(.5,top,RX*q,RY*q,C('white',4)); cv.ell(.5,top,RX*q-3,RY*q-1.6,C('white',2))
    N=13
    for k in range(N):                                                  # rows of people, all of them right
        f=1-k/N*.5; rx,ry=(RX*q-5)*f,(RY*q-3)*f; yy=top+k*1.9
        def seat(x,y,k=k,rx=rx):
            a=np.arctan2(y-yy,x/2); 
            if int(a*9.5+20)%5==0: return C('walk',2)
            h=(int(x)*31+int(y)*17+k*7)%11; c='gold' if h<5 else 'blue' if h<8 else 'white' if h<10 else 'red'
            return C(c,(3 if y<yy else 2) if c!='white' else 3)
        cv.ell(.5,yy,rx,ry,seat)
    y0=top+N*1.9; cv.ell(.5,y0,62,29,C('brick',2)); cv.ell(.5,y0,57,26,C('brick',3)); cv.ell(.5,y0,51,22.5,lambda x,y:C('leaf',3 if (int(x+300)//9)%2 else 2))
    for x in range(-36,37): cv.px(x,y0-13,C('white',4)); cv.px(x,y0+13,C('white',4))
    for y in range(-13,14): cv.px(-36,y0+y,C('white',4)); cv.px(36,y0+y,C('white',4)); cv.px(0,y0+y,C('white',4))
    for t in np.arange(0,6.3,.12): cv.px(cos(t)*9,y0+sin(t)*4.5,C('white',4))
    # a stone mosaic of our own on the front slope
    bx,by=-30,18
    cv.poly([(bx,by),(bx+60,by),(bx+68,by+38),(bx-8,by+38)],C('stone',2))
    cv.poly([(bx+3,by+3),(bx+57,by+3),(bx+64,by+35),(bx-4,by+35)],lambda x,y:C('blue',2) if (x+y)%7 else C('blue',3))
    cv.poly([(bx-4,by+35),(bx+10,by+18),(bx+26,by+29),(bx+44,by+15),(bx+64,by+35)],lambda x,y:C('leaf',2 if (x+y)%5 else 3)); cv.ell(0,by+13,8,7,C('gold',2)); cv.ell(-.5,by+12.5,6.5,5.6,C('gold',3)); cv.ell(0,by+13,2.4,2.2,C('red',2))
    for a in range(12): cv.line(cos(a*.524)*10,by+13+sin(a*.524)*9,cos(a*.524)*14,by+13+sin(a*.524)*12,C('gold',4))
    for s in(-1,1): cv.line(s*24,by+31,s*17,by+20,C('skin',2),3); cv.line(s*17,by+20,s*9,by+16,C('skin',3),2); cv.ell(s*25,by+17,3.5,3.5,C('skin',3))
    for x,y in((-140,52),(136,54),(-104,74),(108,72)): cv.blit(tree('leaf',abs(x),.7)[0],x,y)
    return cv
def arcade(f,y,h,w=9,ramp='stone',l=4):
    for x in range(4,f.w-w,w+4): f.rect(x-1,y-1,w+2,h+1,f.c('white',4)); f.rect(x,y+2,w,h-2,f.c('glow',1)); f.h_(x+1,y+1,w-2,f.c('glow',1)); f.h_(x+2,y,w-4,f.c('glow',0)); f.v_(x+w//2,y+2,h-2,f.c('white',3))
def castillo():
    cv=Cv(330,270,165,186); r=R(12)
    for y in range(-20,82):                                             # the hill: rock ribs under forest
        w=150*(1-((y-30)/54)**2 if y>30 else 1)**.5 if y<84 else 0
        for x in range(-164,165):
            if (x/160)**2+((y-20)/62)**2<1:
                cv.px(x,y,C('stone',3 if x+((x+y)%2)*8<-20 else 2 if x+((x+y)%2)*8<70 else 1))
    for k in range(-150,150,17): cv.line(k*.86,2+abs(k)*.1,k+8,60-abs(k)*.24,C('stone',1)); cv.line(k*.86-1,2+abs(k)*.1,k+7,60-abs(k)*.24,C('stone',4))
    for i in range(90): x,y=r.randrange(-130,130),r.randrange(8,60); L=r.randrange(4,11); cv.h_(x,y,L,C('stone',r.choice([1,4,2]))); cv.h_(x+1,y+1,L-2,C('stone',1))
    cl=[]
    for i in range(70): cl.append((r.randrange(-150,150),r.randrange(-24,46),r.randrange(9,14),r.randrange(7,10)))
    for i in range(80):
        a=i/80*3.2-.03; q=r.uniform(.72,1.0); cl.append((cos(a)*150*q,22+sin(a)*56*q,r.randrange(9,15),r.randrange(7,11)))
    cl.sort(key=lambda c:c[1]); 
    cl=[c for c in cl if (c[0]/158)**2+((c[1]-20)/60)**2<1]
    for i in range(0,len(cl),8): leaves(cv,cl[i:i+8],'leaf',i+3,hi=4,flower='jaca' if i%24==0 else None)
    def block(a,b,z,w,d,h,floors,ramp='stone',lv=(5,4,2)):
        cv.box(a,b,z,w,d,h,ramp,lv)
        for n,L,side in(('l',w,0),('r',d,1)):
            f=Face(L,h,n); f.rect(0,0,L,h,f.c(ramp,lv[1] if not side else lv[1])); cornice(f,0,ramp,4)
            fh=h//floors
            for k in range(floors): arcade(f,k*fh+7,fh-10)
            f.h_(0,h-1,L,f.c(ramp,1))
            if n=='l': cv.left(f,a,b+d,z+h)
            else: cv.right(f,a+w,b+d,z+h)
        for i in range(0,w,5): x,y=P(a+i,b+d-1,z+h); cv.rect(x,y-4,3,4,C(ramp,5)); cv.v_(x+2,y-4,4,C(ramp,3))
        for i in range(0,d,5): x,y=P(a+w-1,b+i,z+h); cv.rect(x,y-4,3,4,C(ramp,3))
    cv.box(-92,-48,0,170,92,10,'stone',(4,3,2)); f=Face(170,10,'l'); f.rect(0,0,170,10,f.c('stone',3)); [f.v_(x,2,8,f.c('stone',2)) for x in range(6,170,12)]; f.h_(0,0,170,f.c('stone',5)); cv.left(f,-92,44,10)
    cv.top(-90,-46,166,88,10,lambda a,b:C('white',4) if (int(a)//5+int(b)//5)%2 else C('road',3))
    block(-86,-42,10,76,70,40,2); block(6,-42,10,66,56,28,1,'white',(4,3,2))
    cv.top(10,-38,58,48,38,C('walk',4)); cv.box(22,-28,38,34,28,6,'glass',(3,2,1)); [cv.line(*P(22+q,-28,44),*P(22+q,0,44),C('white',4)) for q in range(0,35,7)]
    cv.top(-82,-38,68,62,50,lambda a,b:C('leaf',2) if 14<a<54 and 12<b<50 else C('walk',4)); leaves(cv,[(P(-48+q*9,-8,56)[0],P(-48+q*9,-8,56)[1],8,6) for q in(-2,-1,0,1,2)],'leaf',9,flower='pink',hi=4)
    x,y=P(-50,-14,50); cyl(cv,x,y,15,34,'stone',2,5,C('stone',5)); 
    for k in(-9,0,8): cv.rect(x+k-2,y-22,5,13,C('glow',1)); cv.rect(x+k-2,y-23,5,1,C('white',4)); cv.v_(x+k,y-22,13,C('white',3))
    cyl(cv,x,y-34,18,4,'white',1,4,C('white',4)); cyl(cv,x,y-38,8,9,'stone',2,5,C('stone',4)); cv.v_(x,y-76,34,C('road',3)); 
    for i in range(20):
        q=round(sin(i*.45)*1.5); cv.rect(x+1+i,y-76+q,1,12,C('leaf' if i<7 else 'white' if i<13 else 'red',2 if i<7 or i>12 else 4))
    for a,b in((-88,38),(-40,38),(8,38),(60,38)): x,y=P(a,b,10); cv.blit(lamp(),x,y)
    x,y=P(40,30,10); cv.blit(jardinera(3,'pink'),x,y); x,y=P(-20,34,10); cv.blit(jardinera(6,'gold'),x,y)
    return cv
