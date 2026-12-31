"""The Alebrije Catapult: jaguar body, stag horns and a tail that throws molcajetes. Carved copal that walks.
Built from painted balls in body space (s = its right, f = forward, u = up) with a depth for every pixel, so the
spots, the blanket and the horns stay where they were painted from all five sides.
python alebrije.py X.png shows it."""
from elenco import *
CO,SI=.866,.5                      # the city is seen from thirty degrees up
def ramp(r,lo=0,hi=9): return lambda k,p,n:C(r,max(lo,min(hi,len(IDX[r])-1,k)))
SPOTS=[('gold',3),('pink',3),('teal',3)]
def hide(k,p,n):
    """Purple, with rosettes: a ring in one colour and a dot in another, painted by three generations."""
    if n[2]<-.45: return C('gold',max(1,k))
    a=p[1]/6.8; b=(1.5+(n[0] if abs(n[0])>.01 else 0)*1.9*(1 if n[2]>-.1 else 1.25)); i,j=round(a),round(b*1.1); d=((a-i)*6.8)**2+((b*1.1-j)*5.2)**2; q=SPOTS[(i*2+j)%3]
    if d<1.2: return C(SPOTS[(i*2+j+1)%3][0],min(4,k+1))
    if d<4.6: return C(q[0],max(1,k))
    return C('jaca',max(0,k))
def blanket(k,p,n):
    if abs(p[1]+1)>7.6: return hide(k,p,n)
    if n[2]<-.28: return hide(k,p,n)
    if n[2]<-.12: return C('gold',3 if round(p[1])%2 else 1)
    if abs(p[1]+1)>6.4: return C('gold',max(2,k))
    if abs(abs(p[1]+1)-3.6)<.6 and round(n[2]*7)%2==0: return WHITE4
    return C('tela',max(0,min(3,k)))
def muzzle(k,p,n): return C('gold',max(1,min(4,k+1)))
def mask(k,p,n):
    if n[2]>.5 and abs(n[0])<.3: return C('teal',max(1,k))
    return C('gold',max(1,min(3,k))) if (round(n[0]*4)+round(n[2]*4))%5 else C('jaca',max(1,min(3,k)))
def rings(a,b,step=3): return lambda k,p,n:C(*((a,max(1,k)) if int(p[2]//step)%2 else (b,max(0,k))))
class Clay:
    def __init__(s,side): s.b=Body(side,132,116,66,88); s.d=np.full((116,132),-1e9); s.id=np.zeros((116,132),int); s.n=0
    def ball(s,o,r,c,part=None,sq=1):
        """sq squashes it, for a paw or a plate."""
        fx,fy=s.b.fx,s.b.fy; gx,y0,gy=s.b.xy(o); s.n+=1; pid=part or 1000+s.n; D=gy*CO+o[2]*SI; cv=s.b.cv
        for y in range(int(y0-r*sq)-1,int(y0+r*sq)+2):
            for x in range(int(gx-r)-1,int(gx+r)+2):
                a=(x-gx)/r; b=-(y-y0)/(r*sq); q=a*a+b*b
                if q>1.02: continue
                z=max(0,1-q)**.5; X,Y=x+cv.ox,y+cv.oy
                if not(0<=X<cv.w and 0<=Y<cv.h) or D+z*r<=s.d[Y,X]: continue
                nu=b*CO+z*SI; ny=z*CO-b*SI; n=(-(a*fy)+ny*fx,a*fx+ny*fy,nu)   # back to its own right and forward
                l=-.55*a+.62*b+.42*z; k=3 if l>.72 else 2 if l>.18 else 1 if l>-.42 else 0
                s.d[Y,X]=D+z*r; s.id[Y,X]=pid; cv.p[Y,X]=c(k,(o[0]+n[0]*r,o[1]+n[1]*r,o[2]+n[2]*r),n)
    def rod(s,p,q,r0,r1,c,part=None):
        L=sum((a-b)**2 for a,b in zip(p,q))**.5; m=max(1,int(L/max(.7,min(r0,r1)*.6)))
        for i in range(m+1): s.ball(lerp(p,q,i/m),r0+(r1-r0)*i/m,c,part)
    def ink(s):
        """A line where one part passes in front of another, then the silhouette."""
        cv=s.b.cv; P_=cv.p.copy()
        for y in range(1,cv.h-1):
            for x in range(1,cv.w-1):
                if P_[y,x] and any(P_[y+j,x+i] and s.id[y+j,x+i]!=s.id[y,x] and s.d[y+j,x+i]-s.d[y,x]>4.2 for i,j in((1,0),(-1,0),(0,1),(0,-1))): cv.p[y,x]=OUT[P_[y,x]]
        cv.outline(INK)
def bez(a,b,c,t): return tuple((1-t)**2*p+2*t*(1-t)*q+t*t*r for p,q,r in zip(a,b,c))
# where the tail's tip is, and what it bends around: at rest, wound up, passing over, let go
TAIL=dict(rest=((0,-29,24),(0,-19,40)),low=((0,-32,16),(0,-32,28)),over=((0,-27,46),(0,-3,54)),past=((0,-22,46),(0,7,45)),left=((-6,-29,24),(-12,-22,30)),right=((6,-29,24),(12,-22,30)),down=((0,-27,10),(0,-34,5)))
def molcajete(m,o):
    m.ball((o[0],o[1],o[2]+2.4),3.9,ramp('road',1,4),7,.86); m.ball((o[0],o[1],o[2]+4.4),2.9,lambda k,p,n:C('leaf',3 if k>1 else 2),7,.5)
def beast(side,k=None,z=0,tail='rest',mix=None,load=1,head=(0,0,0),mood='',pitch=0,flat=0,paws=None,fx=None,jaw=0,brush=None):
    m=Clay(side); up_=lambda f:pitch*(f+10)/20-z-flat; T3=lambda s,f,u:(s,f,u+up_(f))
    for n,(s,f) in enumerate(((5.2,9.5),(-5.2,9.5),(5.2,-9.5),(-5.2,-9.5))):
        a=0 if k is None else k*pi/4+(0 if n in(0,3) else pi); sw=0 if k is None else sin(a)*4.5; lift=0 if k is None else max(0,cos(a))*3
        if paws and n in paws: sw,lift=paws[n]
        out=1+flat*.09; foot=(s*out,f+sw+(flat*.35 if f>0 else -flat*.35),1.9+lift); hip=T3(s*.82,f,13.5); hip=(hip[0],hip[1],max(4,hip[2])); knee=lerp(hip,foot,.5); knee=(knee[0],knee[1]+(1.6 if f<0 else -1),knee[2])
        m.rod(hip,knee,4.4,3.1,hide,20+n); m.rod(knee,foot,2.9,2.6,rings('gold','jaca',2.4),20+n); m.ball((foot[0],foot[1]+1.6,foot[2]-.2),3.2,ramp('teal',1,3),20+n,.75)
    for f,r in((-10,7.6),(-5.5,8.1),(0,8.3),(5,8.4),(9.5,8)): m.ball(T3(0,f,17.5),r,blanket,1)
    for i in range(5): f=-11+i*5; o=T3(0,f,26.6-abs(f)*.06); m.rod(o,(0,o[1]-1.5,o[2]+2.6),1.6,.8,ramp(('teal','gold')[i%2],2,3),2)
    # head on a short neck; the horns are the only thing it is proud of
    hx,hf,hu=head; N=T3(0,11,21); H=(hx,17.5+hf,27.5+hu+up_(17)*.8); m.rod(N,H,6,5.6,hide,3); m.rod((-4.6,14.6,21+up_(14)),(0,17.6,18.5+up_(14)),2.3,2.6,lambda k,p,n:C('tela',max(1,k)),33); m.rod((0,17.6,18.5+up_(14)),(4.6,14.6,21+up_(14)),2.6,2.3,lambda k,p,n:C('tela',max(1,k)),33); m.ball((0,20,16+up_(14)),2.1,ramp('gold',2,4),34); m.ball(H,7.4,mask,4)
    S=(hx,H[1]+6.2,H[2]-2.3); m.ball(S,4.4,muzzle,5,.86); m.ball((hx,S[1]+3.6,S[2]+1.8),1.5,ramp('ink',0,1),6)
    if jaw: m.ball((hx,S[1]+1.4,S[2]-3.4),3.2,ramp('red',0,1),5,.7); m.ball((hx,S[1]+2.4,S[2]-3.8),1.9,ramp('pink',2,3),5,.7)
    for g in(-1,1):
        m.ball((hx+g*5.6,H[1]-1.5,H[2]+5.2),2.7,ramp('teal',1,3),8+g); m.ball((hx+g*5.8,H[1]-.4,H[2]+5.2),1.5,ramp('pink',2,3),8+g)
        e=(hx+g*3.5,H[1]+5.4,H[2]+1.6)
        if mood in('blink','joy'): m.ball(e,1.7,ramp('ink',0,0),12+g,.45)
        elif mood=='zz': m.ball(e,2,ramp('ink',0,1),12+g)
        else: m.ball(e,2.4,lambda *_:WHITE4,12+g); m.ball((e[0]+g*.9,e[1]+1.7,e[2]-.2),1.4,ramp('ink',0,0),12+g)
        q=[(hx+g*2.4,H[1]-1,H[2]+6.4),(hx+g*5,H[1]-3,H[2]+12.5),(hx+g*7.5,H[1]-2,H[2]+18.5)]; hr=lambda k_,p,n:C('gold',4 if k_>1 else 2) if int(p[2]*.5)%2 else C('gold',1)
        m.rod(q[0],q[1],1.35,1.15,hr,15+g); m.rod(q[1],q[2],1.15,.9,hr,15+g); m.rod(lerp(q[0],q[1],.6),(hx+g*8.6,H[1]+.5,H[2]+12.5),1.05,.8,hr,15+g); m.rod(q[1],(hx+g*2.6,H[1]-3.5,H[2]+17.5),1.05,.8,hr,15+g)
    # the tail: a painted arm with a wooden spoon at the end
    A=T3(0,-15.5,20); c0,t0=TAIL[tail]
    if mix: c1,t1=TAIL[mix[0]]; c0,t0=lerp(c0,c1,mix[1]),lerp(t0,t1,mix[1])
    c0,t0=(c0[0],c0[1],c0[2]+up_(-15)*.8),(t0[0],t0[1],max(4,t0[2]+up_(-15)*.8))
    for i in range(27): t=i/26; m.ball(bez(A,c0,t0,t),3.2-1.1*t,(lambda k_,p,n,i=i:C(*[('jaca',max(1,k_)),('gold',max(1,k_)),('teal',max(1,k_))][(i//4)%3])),30)
    if brush: m.rod(t0,(t0[0],t0[1]-1,t0[2]+4),1.6,2.4,ramp(brush,2,4),31)
    else: m.ball(t0,4.7,ramp('wood',1,4),31,.62); load and molcajete(m,t0)
    m.tip=t0; m.ink(); fx and fx(m.b,t0); return m.b.cv
def acts_alebrije():
    dust_=lambda k:(lambda b,t:dust(b,k,(0,-14,0))); chips=lambda n,o,**q:(lambda b,t:bits(b,n,o,5,8,('gold','pink','teal','jaca')))
    whoosh=lambda b,t:[dot(b,(0,-19+q*3.2,55-abs(q-2)*1.3),WHITE4 if q%2 else C('white',3),2,1) for q in range(5)]
    I=[(dict(z=[0,.6,1,.6][i],head=(0,0,-[0,0,1,0][i]),mood='blink' if i==3 else ''),[300,260,320,220][i]) for i in range(4)]
    paint=lambda c:(lambda b,t:[dot(b,(t[0]+(q*3)%7-3,t[1]-2-q%3,t[2]+5-q*2),C(c,3),2,2) for q in range(4)])
    P=[(dict(k=None,z=-[0,3,5,2,0,0][i],paws={0:(0,[0,4,7,4,0,0][i]),1:(0,[0,4,7,4,0,0][i])} if i%6<4 else None,pitch=[0,3,6,3,0,0][i],tail='rest',mix=(('left','right')[i%2],.6),load=1,mood='joy',jaw=1,fx=lambda b,t,i=i:[dot(b,(cos(q*2.4)*19,sin(q*2.4)*19,46-((i*6+q*7)%44)),C(['pink','gold','teal','tela','red'][q%5],3),2,1+(i+q)%2) for q in range(12)]),95) for i in range(6)]
    D=[(dict(z=0,pitch=-2,mood='zz',tail='over',load=0,head=(0,-2,2)),90),(dict(flat=4,mood='zz',tail='rest',mix=('down',.5),load=0,fx=dust_(0)),90),(dict(flat=9,mood='zz',tail='down',load=0,head=(0,2,-3),fx=lambda b,t:(dust(b,2,(0,-14,0)),chips(3,(0,4,12))(b,t))),110),(dict(flat=10,mood='zz',tail='down',load=0,head=(0,3,-6),fx=chips(6,(0,4,12))),130),(dict(flat=10,mood='zz',tail='down',load=0,head=(0,3,-7)),900)]
    return dict(idle=I,walk=[(dict(k=i,z=-[0,1,1,0][i%4],head=(0,0,-(i%4==1)),mix=('low',.12*(i%4==1))),95) for i in range(8)],
     chop=[(dict(z=1.5,mix=('low',.55),head=(0,-1,-1)),150),(dict(z=2.5,tail='low',pitch=2,head=(0,-2,-1),mood=''),260),(dict(z=0,tail='over',load=0,pitch=-2,jaw=1,head=(0,1,0),fx=whoosh),70),(dict(z=1,tail='past',load=0,pitch=-3,jaw=1,head=(0,2,-2)),150),(dict(z=0,tail='over',load=0,mix=('rest',.6)),130),(dict(load=0),170),(dict(z=.6,load=0,mix=('low',.3)),200)],
     serve=[(dict(tail='left' if i%2 else 'right',mix=('rest',.35 if i in(1,2) else 0),brush=('tela','pink','gold','teal')[i],head=((-3,0,0) if i%2 else (3,0,0)),mood='joy' if i==3 else '',fx=paint(('tela','pink','gold','teal')[i])),230) for i in range(4)],
     salute=[(dict(z=1),80),(dict(z=-1,head=(0,1,2),jaw=1,pitch=3,paws={0:(1,6)}),180),(dict(z=-1,head=(0,1,3),jaw=1,mood='joy',pitch=3,paws={0:(3,9)}),300),(dict(z=0),90)],
     flourish=[(dict(head=(3,0,0)),380),(dict(head=(-3,0,0)),380),(dict(head=(0,1,3),mood='blink',pitch=1),420),(dict(z=1,head=(0,1,-1),mix=('left',.5)),200),(dict(z=1,head=(0,1,-1),mix=('right',.5)),200)],
     hurt=[(dict(z=1,pitch=3,head=(0,-3,1),mood='zz',fx=lambda b,t:spark(b,(0,22,26),3,('white',4))),80),(dict(z=2,pitch=2,head=(0,-3,0),mood='zz'),110),(dict(z=1),100)],party=P,defeat=D)
HIT=410
def frames_alebrije(act,side):
    seen={}; o=[]
    for k,ms in acts_alebrije()[act]: o.append((beast(side,**k),ms))
    return o
def stone(side,k):
    """What it throws: three little legs, spinning, with the salsa still in it."""
    m=Clay(side); a=k*pi/2; m.ball((0,0,22),4.2,ramp('road',1,4),1,.9)
    for j in range(3): q=a+j*2*pi/3; m.ball((cos(q)*2.6,sin(q)*1.5,22-3.6*cos(a)),1.3,ramp('road',0,3),2)
    m.ball((0,sin(a)*2,22+3*cos(a)),2.7,ramp('leaf',2,4),3,.6); m.ink(); [dot(m.b,(0,-5-q*3,22-q),C('leaf',3) if (q+k)%2 else C('red',2),2,1) for q in range(3)]; return m.b.cv
if __name__=='__main__':
    import sys
    A=acts_alebrije(); rows=[('idle',s) for s in('S','SE','E','NE','N')]+[('walk','SE'),('walk','E'),('walk','N'),('chop','SE'),('chop','E'),('chop','NE'),('serve','SE'),('salute','S'),('flourish','SE'),('hurt','E'),('party','SE'),('defeat','SE'),('defeat','E')]
    big=Cv(8*84,len(rows)*72)
    for j,(a,s) in enumerate(rows):
        for i,(c,_) in enumerate(frames_alebrije(a,s)): big.blit(c,40+i*84,62+j*72)
    for k in range(4): big.blit(stone('SE',k),40+(k+4)*84,62)
    save(big,sys.argv[1],2,bg=(120,118,140))
