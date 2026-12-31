"""The Assault Trajinera: a painted canal boat with a live trio, three speakers and four wheels nobody asked about.
Built like the alebrije, from points in body space (s = its right, f = forward, u = up) with a depth for every pixel, plus
flat boards, so the awning, the flowers and the speakers stay put from all five sides. It floats higher than it rolls:
afloat() leaves the wheels out. python trajinera.py X.png shows it."""
from alebrije import *
FL=(('pink',3),('gold',3),('red',2),('white',4),('gold',4),('pink',2))
class Boat(Clay):
    def dab(s,p,n,c,part):
        """One point of a flat board; n is where the board faces."""
        fx,fy=s.b.fx,s.b.fy; gx,y,gy=s.b.xy(p); nx=n[1]*fx-n[0]*fy; ny=n[1]*fy+n[0]*fx
        if ny*CO+n[2]*SI<=.01: return
        cv=s.b.cv; X,Y=round(gx)+cv.ox,round(y)+cv.oy; D=gy*CO+p[2]*SI
        if not(0<=X<cv.w and 0<=Y<cv.h) or D<=s.d[Y,X]: return
        l=-.5*nx+.7*n[2]+.3*ny; q=c(3 if l>.6 else 2 if l>.18 else 1,p)
        if q: s.d[Y,X]=D; s.id[Y,X]=part; cv.p[Y,X]=q
    def slab(s,s0,s1,f0,f1,u0,u1,c,part):
        """A box. The colour gets the light (1 to 3) and the point."""
        A=lambda a,b:np.arange(a,b+.01,.5)
        for f in A(f0,f1):
            for a in A(s0,s1): s.dab((a,f,u1),(0,0,1),c,part)
            for u in A(u0,u1): s.dab((s1,f,u),(1,0,0),c,part); s.dab((s0,f,u),(-1,0,0),c,part)
        for a in A(s0,s1):
            for u in A(u0,u1): s.dab((a,f1,u),(0,1,0),c,part); s.dab((a,f0,u),(0,-1,0),c,part)
def band(m,f): return max(0,abs(f)-17)*.45
def hull(m,z):
    """Flat bottom, both ends turned up, a gold rim and painted diamonds along the side."""
    A=np.arange
    for f in A(-27,27.1,.5):
        r=band(m,f); lo,hi=5+r+z,12.5+r*.75+z; end=1 if f>26 else -1 if f<-26 else 0
        for g in(-1,1):
            for u in A(lo,hi+.1,.5):
                d=(round(f)+30)%9; w=round((u-lo)); col=('gold',3) if u>hi-1.6 else (FL[int(f+30)//9%4] if abs(d-4)+abs(w-2.5)<2.6 else ('red',None)); m.dab((g*10,f,u),(g,0,0),lambda k,p,col=col:C(col[0],k-1 if col[1] is None else min(col[1],k+1)),1)
        for a in A(-10,10.1,.5):
            m.dab((a,f,hi-1.5 if abs(a)<9 and abs(f)<25 else hi),(0,0,1),lambda k,p:C('gold',4) if abs(p[0])>=9 or abs(p[1])>=25 else C('wood',3 if round(p[1])%4 else 2),1)
            if end:
                for u in A(lo,hi+.1,.5): m.dab((a,f,u),(0,end,0),lambda k,p:C('gold',3) if p[2]>hi-1.6 else C('red',k-1) if round(p[0])%5 else C('gold',2),1)
def wheel(m,s,f,u,a,part):
    g=1 if s>0 else -1
    for q in np.arange(0,20): m.rod((s-g*(1+q%3),f+cos(q*.33)*3.4,u+sin(q*.33)*3.4),(s-g*(1+q%3),f+cos(q*.33)*3.4,u+sin(q*.33)*3.4),1,1,ramp('ink',0,1),part)
    for i in np.arange(-4.5,4.6,.5):
        for j in np.arange(-4.5,4.6,.5):
            r=(i*i+j*j)**.5
            if r>4.5: continue
            spoke=abs(sin(a)*i-cos(a)*j)<.7 or abs(cos(a)*i+sin(a)*j)<.7
            m.dab((s,f+i,u+j),(g,0,0),lambda k,p:C('ink',1) if r>3.2 else C('gold',3) if r<1.1 or spoke else C('wood',1),part)
def speaker_(m,s,f,u,w,h,part,beat=0):
    def c(k,p):
        side=p[0]-s if abs(p[1]-(f+3))<.3 or abs(p[1]-(f-3))<.3 else p[1]-f; v=p[2]-u-h/2
        r=(side*side+v*v)**.5; R_=min(w,h)*.42+beat
        return C('ink',1) if p[2]>=u+h-.4 else C('gold',4) if r<1.2+beat*.6 else C('ink',0) if r<R_-1 else C('white',2+(beat>0)) if r<R_ else C('road',k)
    m.slab(s-w/2,s+w/2,f-3,f+3,u,u+h,c,part)
def player(m,s,f,u,coat,up=0,sing=0,part=40,hat='gold'):
    m.rod((s,f,u),(s,f,u+6),2.7,2.5,ramp(coat,1,3),part); H=(s,f,u+10+up*.5)
    m.ball(H,2.9,ramp('skin',1,4),part+1); m.ball((s,f+2.7,H[2]-.3),.9 if not sing else 1.3,ramp('ink' if sing else 'skin',0,1),part+2)
    m.ball((s,f-.6,H[2]+3.6),4.3,ramp(hat,1,4),part+3,.3); m.ball((s,f-.6,H[2]+5),2,ramp(hat,2,4),part+3); 
    if up:
        for g in(-1,1): m.rod((s+g*2.4,f,u+5),(s+g*4.6,f+1,u+10+up),1.1,1,ramp(coat,1,3),part)
    else: m.ball((s,f+3.1,u+3.5),2.3,ramp('wood',1,4),part+4); m.rod((s,f+3.2,u+4),(s+4.5,f+3.2,u+7),.8,.7,ramp('wood',0,2),part+4)
def boat(side,z=0,roll=0,wheels=1,beat=0,sway=0,up=(0,0,0),sing=0,roof=0,lean=0,splay=0,fx=None,push=0,bob=(0,0,0),armed=True):
    m=Boat(side); z=z-(0 if wheels else 4.5); hull(m,z)
    if wheels:
        for n,(s,f) in enumerate(((10.6,15),(-10.6,15),(10.6,-15),(-10.6,-15))): wheel(m,s+(splay if s>0 else -splay),f+(splay*.6 if f>0 else -splay*.6),4.5,roll+n*.5,20+n)
    U=11+z
    for i,(s,f,c) in enumerate(((3.5,-14,'tela'),(-4,-6,'ink'),(3.5,2,'tela'))): armed and player(m,s,f,U+bob[i],c,up[i],sing and (i+sing)%2,40+i*6)
    # three speakers at the bow, two and one on top, aimed at whoever is having brunch
    if armed: speaker_(m,-4.6,17+push,U+1,8.6,9,60,beat); speaker_(m,4.6,17+push,U+1,8.6,9,61,beat); speaker_(m,0,17+push,U+10,8.6,8,62,beat)
    R_=U+22-roof
    for s in(-9,9):
        for f in(-22,9): m.rod((s,f,U),(s+lean*.4,f,R_-1),.9,.9,ramp('gold',1,3),30)
    for f in np.arange(-25,11.6,.5):                                    # the awning: your colour, white stripes, a fringe
        for a in np.arange(-11,11.1,.5):
            h=R_+3.2*(1-(a/11)**2)+lean*a*.12; m.dab((a,f,h),(a/16,0,.95),lambda k,p:C('white',4 if k>1 else 3) if int(p[1]+40)//4%3==0 else C('tela',max(1,min(3,k))),31)
        for g in(-1,1):
            for q in range(4): m.dab((g*11,f,R_+lean*g*1.3-q*.8),(g,0,0),lambda k,p,q=q:C('gold',4 if k>1 else 3) if q<3 or int(p[1]+40)%3 else None,31)
    for a in np.arange(-11,11.1,.5):
        for e in(-1,1):
            for q in np.arange(0,3.3*(1-(a/11)**2)+2,.5): m.dab((a,11.5 if e>0 else -25,R_-2+q+lean*a*.12),(0,e,0),lambda k,p:C('gold',3) if p[2]<R_-.4 else C('tela',max(1,k-1)),31)
    # the arch: paper flowers, taller than any bridge would like
    for i in range(19):
        t=i/18*pi; a=-cos(t)*11.5; h=R_-1+sin(t)*11; m.ball((a+sway*sin(t)*1.6+lean*sin(t)*2,12.6,h),2.5,ramp(FL[i%6][0],1,4),32+i%3,.95)
    for a in np.arange(-8,8.1,.5):
        top=(1-(a/10.5)**2)**.5*8.5
        for q in np.arange(1.5,top,.5): m.dab((a+sway*.8+lean,12.6,R_+q),(0,1,0),lambda k,p:C('jaca',1) if abs(p[0]-lean)>5.4 or (int(p[0]*1.3+20)+int(p[2]))%3 else C('gold',4),35); m.dab((a+sway*.8+lean,12,R_+q),(0,-1,0),lambda k,p:C('wood',1),35)
    m.ink(); fx and fx(m.b,(0,24,U+10)); return m.b.cv
def ring(k): return lambda b,t:[dot(b,(cos(q*.42)*(5+k*4.2),t[1]+k*4,t[2]+sin(q*.42)*(4+k*3.4)),C(('gold','white','pink')[k%3],4),1+(k<2),1) for q in range(15)]
def notes(i): return lambda b,t:[(dot(b,(-8+q*8,-14+q*9,44+(i*3+q*5)%13),C(('gold','white','pink')[q],4),2,2),dot(b,(-8+q*8,-14+q*9,48+(i*3+q*5)%13),C(('gold','white','pink')[q],4),1,3)) for q in range(3)]
def acts_trajinera():
    I=[dict(bob=[(0,0,0),(1,0,0),(1,1,0),(0,1,1)][i],sway=[0,1,0,-1][i],sing=i%2) for i in range(4)]
    P=[dict(z=-[0,2,3,1,0,0][i]*-1,bob=[(0,2,0),(2,0,2)][i%2],up=[(3,0,3),(0,3,0)][i%2],sing=1+i%2,sway=[-1,1][i%2],beat=.8*(i%2),fx=notes(i)) for i in range(6)]
    A=dict(idle=[(k,300) for k in I],
     walk=[(dict(roll=i*pi/8,z=[0,.6,1,.4][i%4],bob=[(0,1,0),(0,0,1),(1,0,0),(1,0,1)][i%4],sway=[0,1,0,-1][i%4]),95) for i in range(8)],
     chop=[(dict(sing=1,push=-1,up=(0,2,0)),150),(dict(sing=1,push=-2,z=.6,up=(2,2,2),bob=(1,1,1)),260),(dict(push=1.5,beat=1.3,sing=2,up=(3,3,3),z=1,fx=ring(0)),70),(dict(push=1,beat=.9,sing=2,up=(3,3,3),fx=ring(1)),110),(dict(beat=.6,sing=1,fx=ring(2)),110),(dict(beat=.2,sing=2,fx=ring(3)),120),(dict(sing=1),200)],
     serve=[(dict(sing=1+i%2,bob=[(0,1,0),(1,0,1)][i%2],beat=.6*(i%2),sway=[0,1,0,-1][i],fx=notes(i)),230) for i in range(4)],
     salute=[(dict(z=.5),80),(dict(up=(2,2,2),sing=1),180),(dict(up=(4,4,4),sing=2,sway=1),300),(dict(),90)],
     flourish=[(dict(sway=1.5,sing=1),380),(dict(sway=-1.5,sing=2),380),(dict(up=(3,0,0),sing=1),420),(dict(up=(0,3,0),beat=.8),200),(dict(up=(0,0,3),beat=.8),200)],
     hurt=[(dict(z=1.5,lean=1.6,sway=2,fx=lambda b,t:spark(b,(0,20,30),3,('white',4))),80),(dict(z=.8,lean=-1),110),(dict(),100)],party=[(k,95) for k in P],
     defeat=[(dict(lean=2,up=(3,3,3),sing=1),90),(dict(z=-2,lean=3,roof=4,splay=2,up=(3,3,3),fx=lambda b,t:dust(b,0,(0,-10,0))),90),(dict(z=-4.5,lean=2,roof=9,splay=5,up=(2,2,2),fx=lambda b,t:(dust(b,2,(0,-10,0)),bits(b,3,(0,8,20),5,8,('gold','pink','red','white')))),110),(dict(z=-4.5,lean=1.5,roof=11,splay=7,fx=lambda b,t:bits(b,6,(0,8,20),5,8,('gold','pink','red','white'))),130),(dict(z=-4.5,lean=1.5,roof=11.5,splay=7),900)])
    A['sail']=[(dict(wheels=0,z=[0,.8,1.2,.5][i],bob=[(0,1,0),(0,0,1),(1,0,0),(1,0,1)][i],sway=[0,1,0,-1][i],sing=1+i%2),210) for i in range(4)]
    A['volley']=[({**k,'wheels':0},ms) for k,ms in A['chop']]; return A
HIT=410
def frames_trajinera(act,side): return [(boat(side,**k),ms) for k,ms in acts_trajinera()[act]]
def nota(side,k):
    """What it throws: the chorus."""
    cv=Cv(40,56,20,44); y=-22+[0,-1,0,1][k]; g=C('gold',4)
    cv.rect(-5,y-8,2,11,g); cv.rect(4,y-10,2,11,g); cv.poly([(-5,y-9),(5,y-11),(5,y-8),(-5,y-6)],C('gold',3)); cv.ell(-6,y+3,3,2.4,g); cv.ell(3,y+1,3,2.4,g); cv.px(-7,y+2,C('white',4)); cv.px(2,y,C('white',4))
    cv.outline(INK); [cv.px(-13-q*3,y-6+q*4+(k+q)%2,C(('pink','white')[q%2],4)) for q in range(3)]; return cv
if __name__=='__main__':
    import sys
    rows=[('idle',s) for s in('S','SE','E','NE','N')]+[('sail','SE'),('sail','E'),('volley','SE'),('walk','E'),('chop','SE'),('party','SE'),('defeat','SE')]
    big=Cv(8*92,len(rows)*84)
    for j,(a,s) in enumerate(rows):
        for i,(c,_) in enumerate(frames_trajinera(a,s)): big.blit(c,46+i*92,70+j*84)
    for k in range(4): big.blit(nota('SE',k),50+(k+4)*92,70)
    save(big,sys.argv[1],2,bg=(120,118,140))
