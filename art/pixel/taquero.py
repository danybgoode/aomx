"""El Taquero, complete: five drawn sides (eight in the game), eleven performances."""
from cuerpo import *
T_=lambda l:C('tela',l)
K={'O':INK,'z':C('skin',0),'a':C('skin',1),'b':C('skin',2),'c':C('skin',3),'d':C('skin',4),'w':C('white',4),'W':C('white',3),'v':C('white',2),'V':C('white',1),
   'q':T_(0),'r':T_(1),'R':T_(2),'Q':T_(3),'m':C('wood',0),'n':C('wood',1),'N':C('wood',2),'k':C('club',1),'x':C('club',2),'X':C('club',3),'Y':C('gold',3),'G':C('gold',2),'g':C('gold',1),'j':C('red',1),'J':C('red',2)}
# every head stands on the neck: (rows, x of the first column)
HEAD={
'S':(["....rRRRRr....","..rRRQQQRRRr..",".rRRQQRRRRRRr.",".rRRRRwwRRRRr.",".rRRRwwwwRRRr.",".rrRRRRRRRRrr.","qrRRQQQQRRRRrq",".mqqqqqqqqqqm.","bbcwOccccOwcbb","abcwOccccOwcba","abccccddccccba",".bcmmmmmmmmcb.",".bmmmnmmnmmmb.","..bmcaaaacmb..","...bbccccbb..."],-7),
'SE':(["....rrRRRr......","..rRRQQQRRr.....",".rRRQQRRRRRr....",".rRRRRRwwRRr....",".rrRRRwwwwRRrr..",".qrrrrrrrrRRRRRr",".mmbbbbbbqqqqqq.",".mmccddccddcb...",".mbcdwOcdwOc....",".abcdwOcdwOcc...",".abccccccddcc...","..bcmmmmmmmmmc..","..bmmnmmmmnmm...","...bmcaaacmb....","....bbccccb....."],-7),
'E':(["....rRRRr.......","..rRRQQRRRr.....",".rRRQQRRRRRr....",".rRRRRRRRRwr....",".rrRRRRRRwwrr...",".qrrrrrrrrRRRRRr",".mmmmbbbbqqqqqq.",".mmmbbccccddb...",".mmbabcccdwOc...",".mbbaacccdwOc...",".mbbbbccccccdd..","..bbbcccmmmmmm..","...bbccmmnmmmm..","...bbcccaaacm...","....bbbccccb...."],-7),
'NE':([".....rRRRrr.....","...rRRQQRRRr....","..rRRQRRRRRRr...","..rRRRRRRRRRr...","..rrRRRRRRRRrr..","..qrrrrrrrrrrRRr","..mmmmmmmmmbbqq.","..mnmmnmmmmbccb.","..mmnmmnmmabcdb.","..mmmmmmmmaabcc.","..bmmnmmmmbbccc.","...bmmmmmbbcmmm.","...bbmmmbbbccm..","....bbbbbbbbb...","....abbbbbbb...."],-8),
'N':(["....rRRRRr....","..rRRQQRRRRr..",".rRRQRRRRRRRr.",".rRRRRRRRRRRr.",".rRRrmmmmrRRr.",".rrRrmnnmrRrr.",".qrrrrRRrrrrq.",".mmmmmmmmmmmm.","bmnmmnmmnmmmmb","abmnmmnmmnmmba","abmmmmmmmmmmba",".bmnmmnmmnmmb.","..bmmmmmmmmb..","...bbbccbbb...","....abbbba...."],-7)}
# a trucker cap: red front, white mesh, a trompo for a badge
CAP={
'S':["....rRRRRr....","..WrRQQQRRrv..",".WvRQQRRRRRvv.",".vWRRRYYRRRWv.",".WvRRGGGGRRvV.",".vWrRRGGRRrWV."],
'SE':["....WrRRRr......","..WwWrRQQRRr....",".WwWvrQQRRRRr...",".wWvWrRRRYYRr...",".WvWvrRRGGGGrr..",".VvVvqrRRGGRRRRr"],
'E':["....WWrRr.......","..WwWvrQQRr.....",".WwWvWrQRRRr....",".wWvWvrRRRYYr...",".WvWvWrRRGGGr...",".VvVvVqrRRRRRRRr"],
'NE':[".....WWWWr......","...WwWwWvWrr....","..WwWvWvWvrRr...","..wWvWvWvWrRr...","..WvWvWvWvrrrr..","..VrrrVrrrVqrRRr"],
'N':["....WWwWWv....","..WwWwWwWvWv..",".WwWwWvWvWvWv.",".wWvWvWvWvWvV.",".WvWvmmmmvWvV.",".vWvmmnnmmWvV."]}
for k_,rows_ in CAP.items(): HEAD[k_]=(rows_+HEAD[k_][0][6:],HEAD[k_][1])
EYES={'S':((3,8),(9,8)),'SE':((5,8),(9,8)),'E':((10,8),),'NE':(),'N':()}
MOUTH={'S':(5,13,4),'SE':(6,13,3),'E':(8,13,3)}
BODY={
'S':(["..WwwcccwwW..",".WwRwwcwwRwW.",".wwRwwwwwRwv.",".wwQRRRRRRrv.",".WwQRRRRRRrv.",".WwQRRRRRRrv.",".WwQrrrrrRrv.",".vwQrQRRrRrv.",".vvQrrrrrRrV.","..VQRRRRRRr.."],-6),
'SE':(["..WwwwcccwW..",".WwwRwwccwRv.",".WwwRwwwwwRv.",".WwwQRRRRRRrv",".WwwQRRRRRRRr",".vwwQRRRRRRRr",".vwwQrrrrrRRr",".vwwQrQRRrRRr",".VvwQrrrrrRr.","..VvQRRRRRRr."],-6),
'E':(["..Wwwwwcc...",".WwwwwwwwR..",".WwwwwwRRRr.",".WwwwwRRRRr.",".WwwwRRRRRRr",".vwwwRRRRRRr",".vwwwRRRRRRr",".vvrrrrrRRRr","..VvwRRRRRr.","...VvRRRRr.."],-6),
'NE':(["..WwwwwwwwW..",".WwRwwwwwRwW.",".WwwRwwwRwwv.",".WwwwRwRwwwv.",".WwwwRRwwwwRr",".vwwRwwRwwwRr",".vrrrrRrrrrRr",".vwwRrrRwwvRr",".VvRwwRwRvvr.","..VvvvvvvvV.."],-6),
'N':(["..WwwwwwwwW..",".WwRwwwwwRwW.",".WwwRwwwRwwv.",".WwwwRwRwwwv.",".WwwwRRRwwwv.",".vwwRwwwRwwv.",".vrrrrRrrrrv.",".vwwRrRrRwvv.",".VvRwwRwwRvV.","..VvvvvvvvV.."],-6)}
WHITE4,WHITE3,WHITE2,WHITE1=[C('white',i) for i in(4,3,2,1)]
# --- his tools -----------------------------------------------------------------------------------
def cleaver(b,h,u,w,cv,loose=False):
    t=Cv(cv.w,cv.h,cv.ox,cv.oy); blade(b,h,u,w,t,loose); t.outline(C('white',0),sel=False); cv.blit(t)
def blade(b,h,u,w,cv,loose):
    """h = the fist, u = where the blade points, w = where its edge faces."""
    u,w=norm(u),norm(w); at=lambda a,q:b.xy(tuple(h[i]+u[i]*a+w[i]*q for i in range(3)))[:2]
    x0,y0=at(0 if loose else -2,0); x1,y1=at(3,0); cv.line(x0,y0,x1,y1,C('wood',2),2)
    P4=[at(3,-1.2),at(12,-1.2),at(12,4),at(4,4)]
    area=abs(sum(P4[i][0]*P4[(i+1)%4][1]-P4[(i+1)%4][0]*P4[i][1] for i in range(4)))/2
    if area<14: cv.line(*at(3,1),*at(12,1),WHITE4,2); cv.line(*at(3,2),*at(12,2),WHITE2); return
    cv.poly(P4,WHITE4); cv.line(*at(4,-1),*at(11,-1),WHITE2); cv.line(*at(4,-.2),*at(11,-.2),WHITE3); hx,hy=at(10,.9); cv.px(round(hx),round(hy),C('ink',1))
def taco(cv,x,y,k=0):
    cv.rect(x,y,5,2,C('gold',3)); cv.h_(x+1,y-1,3,C('brick',3)); cv.px(x+2,y-1,C('leaf',3) if k%2 else C('white',4)); cv.h_(x,y+1,5,C('gold',2)); cv.px(x,y,C('gold',4))
def plate(cv,x,y,n=2):
    x,y=round(x),round(y); cv.rect(x-4,y,10,1,WHITE4); cv.rect(x-3,y+1,8,1,WHITE2); cv.h_(x-4,y,2,C('club',3)); cv.h_(x+4,y,2,C('club',2))
    if n>2: taco(cv,x-1,y-4,1)
    if n>0: taco(cv,x-4,y-2,0)
    if n>1: taco(cv,x+1,y-2,1)
def bottle(b,h,u,cv):
    u=norm(u); at=lambda a:b.xy(tuple(h[i]+u[i]*a for i in range(3)))[:2]
    cv.line(*at(-2),*at(4),C('red',2),3); cv.line(*at(-2),*at(3),C('red',3)); cv.line(*at(5),*at(7),C('gold',3),2)
# --- one frame -----------------------------------------------------------------------------------
REST=dict(z=0,f=0,s=0,lean=0,twist=0,R=(8,1,8.5),L=(-7,5,9),fr=(3,0,0),fl=(-3,0,0),head=(0,0,0),face='',tool='cleaver',cu=(.25,.55,-.8),cw=(0,.8,.55),tacos=2,fx=None,cap=True,sit=0,lift=0,capat=None,more=None)
def frame(side,**kw):
    p={**REST,**kw}; b=Body(side); z=-p['z']; root=(p['s'],p['f'],0); tw=p['twist']
    mv=lambda v,up=True:(v[0]+root[0],v[1]+root[1],v[2]+(z if up else 0))
    def turn(v): return (v[0]*cos(tw)+v[1]*sin(tw),v[1]*cos(tw)-v[0]*sin(tw)+p['lean'],v[2])
    # legs: feet stay on the ground, hips ride the root
    for nm,sg in(('fr',1),('fl',-1)):
        foot=p[nm]; hip=mv((2.4*sg,p['sit']*-1,8.5)); far=(b.xy((sg,0,0))[2]<-.3)
        def leg(cv,foot=foot,hip=hip,far=far):
            hx,hy,_=b.xy(hip); fx,fy,_=b.xy(foot); l=1-far; c,cl,cd=C('road',1+l),C('road',2+l),C('road',l)
            kx,ky=(hx+fx)/2+b.fx*1.2*(1+foot[2]*.25),(hy+fy-2)/2
            tube(cv,hx,hy,kx,ky,4,c,cl,cd); tube(cv,kx,ky,fx,fy-2,4 if not far else 3,c,cl,cd)
            X,Y=round(fx),round(fy); s0,s1=C('ink',0),C('wood',2 if not far else 1)
            if p['sit']: cv.rect(X-1,Y-4,4 if abs(b.fx)<.3 else 3,5,s0); cv.v_(X-1+(3 if b.fx>.3 else 0),Y-4,5,WHITE2) if abs(b.fx)>.3 else cv.h_(X-1,Y,4,WHITE2); cv.h_(X-1,Y-4,2,s1)
            elif abs(b.fx)<.3: cv.rect(X-2,Y-2,4,3 if b.fy>0 else 2,s0); cv.h_(X-2,Y-2,3,s1); cv.h_(X-2,Y+(1 if b.fy>0 else 0),4,WHITE2)
            else: cv.rect(X-2,Y-2,6,2,s0); cv.rect(X-2,Y-3,4,1,s0); cv.h_(X-2,Y-2,3,s1); cv.h_(X-2,Y,6,WHITE2)
        b.add(-20+b.xy((2.4*sg,foot[1]*.2,0))[2],leg)
    # torso and head
    def torso(cv):
        rows,ox=BODY[side]; x,y,_=b.xy(mv((0,0,8))); lx=b.fx*p['lean']; n=len(rows)
        for j,r in enumerate(rows):
            k=(n-1-j)/(n-1); cv.art(round(x+ox+lx*k),round(y+b.fy*p['lean']*.4*k)-n+j+1,[r],K)
        if side!='E':   # the towel on his left shoulder wears the club's colour
            tx=round(b.xy((-3.6,p['f']+p['lean'],0))[0]+(b.xy((p['s'],0,0))[0])); ty=round(y)-9
            cv.rect(tx-1,ty,3,6,C('club',2)); cv.v_(tx-1,ty,6,C('club',3)); cv.h_(tx-1,ty+4,3,WHITE4)
        if b.fy>-.3:   # the apron's skirt follows the forward leg
            sw=round((p['fr'][1]-p['fl'][1])*.12); x0=round(x)+(-3 if side=='S' else -2 if side=='SE' else 0)
            w=7 if side!='E' else 5; cv.rect(x0+sw,round(y)+1,w,2,T_(2)); cv.v_(x0+sw+w-1,round(y)+1,2,T_(1)); cv.h_(x0+sw,round(y)+3,w-1,T_(0))
    b.add(0,torso)
    hs=mv((p['head'][0],p['head'][1]+p['lean']*1.15,17+p['head'][2]))
    def head(cv):
        rows,ox=HEAD[side]; x,y,_=b.xy(hs); X,Y=round(x)+ox,round(y)-len(rows)+2; up=p['lift']
        cv.art(X,Y,rows if p['cap'] and not up else bald(rows,side),K); face(cv,X,Y,side,p['face'])
        if up: cv.art(X,Y-up,CAP[side],K); cv.h_(X+2,Y-up+6,10,T_(0))
    b.add(1,head)
    # arms: shoulder, a bent elbow, a fist
    for nm,sg in(('R',1),('L',-1)):
        sh=mv(turn((5*sg,0,15.5))); ha=mv(turn(p[nm])); d=b.xy(ha)[2]*.6+b.xy(sh)[2]*.4-b.xy(mv((0,p['lean'],0)))[2]
        if p['sit']: d+=4
        front=d>=-.6; up=p[nm][2]>19; dep=(2+d*.01) if front else (-5+d*.01)
        def arm(cv,sh=sh,ha=ha,sg=sg,front=front,nm=nm):
            m=lerp(sh,ha,.5); L=sum((a-c)**2 for a,c in zip(sh,ha))**.5; k=max(0,11.5-L)*.42
            el=(m[0]+sg*(.8+k*.55),m[1]-k*.35,m[2]-k*.6); (x0,y0,_),(x1,y1,_),(x2,y2,_)=b.xy(sh),b.xy(el),b.xy(ha); s=0 if front else 1
            tube(cv,x1,y1,x2,y2,3,C('skin',3-s),C('skin',4-s),C('skin',2-s)); tube(cv,x0,y0,x1,y1,4 if front else 3,C('white',3-s),C('white',4-s),C('white',2-s))
            if nm=='R' and p['tool']=='cleaver': cleaver(b,ha,turn0(p['cu'],tw),turn0(p['cw'],tw),cv)
            if nm=='R' and p['tool']=='bottle': bottle(b,ha,turn0(p['cu'],tw),cv)
            X,Y=round(x2),round(y2); cv.rect(X-1,Y-1,3,3,C('skin',3-s)); cv.h_(X-1,Y-1,2,C('skin',4-s)); cv.px(X+1,Y+1,C('skin',2-s))
            if nm=='L' and p['tacos']>=0: plate(cv,X,Y-2,p['tacos'])
        b.add(dep,arm)
    if p['more']: p['more'](b)
    b.flush(); b.cv.outline()
    if p['fx']: p['fx'](b)
    return b.cv
def turn0(v,tw): return (v[0]*cos(tw)+v[1]*sin(tw),v[1]*cos(tw)-v[0]*sin(tw),v[2])
def bald(rows,side):
    top={'S':["..............","..............","....mmmmmm....","..mmmnnnmmmm..",".mmnnnnmmmmmm.",".mmnmmmmmmmmm.",".mmmccccccmmm.",".mbccddddccbm."],
      'SE':["................","................","....mmmmmm......","..mmmnnnmmmm....",".mmnnnnmmmmmm...",".mmnmmmmmmmmm...",".mmmccccccccb...",".mmccddccddcb..."],
      'E':["................","................","....mmmmmm......","..mmmnnnmmmm....",".mmnnnnmmmmmm...",".mmnmmmmmmmmm...",".mmmmmbbccccb...",".mmmbbccccddb..."],
      'NE':["................","................",".....mmmmmm.....","...mmmnnmmmm....","..mmnnnmmmmmm...","..mmnmmmmmmmm...","..mmmmmmmmmbcb..","..mnmmnmmmmbccb."],
      'N':["..............","..............","....mmmmmm....","..mmmnnnmmmm..",".mmnnnnmmmmmm.",".mmnmmmmmmmmm.",".mmmmmmmmmmmm.",".mmmmmmmmmmmm."]}[side]
    return top+rows[8:]
def face(cv,X,Y,side,mood):
    sk,lid,ln=C('skin',3),C('skin',1),INK
    for n,(ex,ey) in enumerate(EYES[side]):
        x,y=X+ex,Y+ey
        if mood in('blink','joy','ouch','zz'): cv.rect(x,y,2,2,sk)
        if mood=='blink': cv.h_(x,y+1,2,lid)
        if mood=='joy': cv.h_(x,y,2,ln); cv.px(x-1,y+1,ln) if side!='E' else None; cv.px(x+2,y+1,ln) if n or side!='SE' else None
        if mood in('ouch','zz'):
            for i,j in ((0,0),(1,1),(0,2),(2,0),(2,2)) if mood=='zz' else (((0,0),(1,1),(0,2)) if n==0 else ((1,0),(0,1),(1,2))): cv.px(x+i-(mood=='zz' and side!='E' and n==0),y+j,ln)
        if mood in('mad','shout'): cv.px(x-(n==1),y-1,C('wood',0)); cv.px(x+(n==0 and 1 or 0),y-1+(side!='E'),C('wood',0)); cv.px(x+1+(n==0),y-(0 if n==0 else 1),C('wood',0))
    if side in MOUTH and mood in('shout','joy','ouch'):
        mx,my,mw=MOUTH[side]; cv.rect(X+mx,Y+my,mw,2 if mood=='shout' else 1,INK)
        if mood=='shout': cv.h_(X+mx+1,Y+my+1,mw-2,C('red',2))
        if mood=='joy': cv.h_(X+mx,Y+my,mw,WHITE4)
# --- effects, in his own space, so they land where he aims ----------------------------------------
def dot(b,q,c,w=1,h=1):
    x,y,d=b.xy(q); x,y=round(x),round(y)
    for i in range(w):
        for j in range(h):
            if d>=-1 or not b.cv.get(x+i,y+j): b.cv.px(x+i,y+j,c)
def smear(b,h0,h1,u0,u1,t0=0,t1=1,r=(5,14)):
    """The path of the blade between two frames: thin where it began, bright where it is."""
    cols=[C('white',4),C('gold',4),C('gold',3),C('gold',2)]; n=70
    for i in range(n+1):
        t=t0+(t1-t0)*i/n; k=i/n; u=slerp(u0,u1,t); h=lerp(h0,h1,t); a=r[1]-(r[1]-r[0])*k**1.5
        q=a
        while q<=r[1]: dot(b,tuple(h[m]+u[m]*q for m in range(3)),cols[min(3,int((1-k)*3.2)+(1 if q<a+1.5 and k<.8 else 0))]); q+=.5
def bits(b,k,org,seed,n=6,kinds=('brick','gold','leaf','brick'),spread=1):
    r=random.Random(seed)
    for i in range(n):
        vs,vf,vu=r.uniform(-1.5,1.5)*spread,r.uniform(.3,2.2)*spread,r.uniform(1.6,3.4); z=org[2]+vu*k-.42*k*k
        c=kinds[i%len(kinds)]; g=z<=0; q=(org[0]+vs*k,org[1]+vf*k,max(0,z)); dot(b,q,C(c,2 if g else 3),2,1 if g else 2)
        if not g: dot(b,(q[0],q[1],q[2]-1),C(c,1))
def spark(b,q,n,c=('gold',4)):
    x,y,_=b.xy(q); x,y=round(x),round(y); b.cv.px(x,y,C('white',4))
    for i in range(1,n+1):
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): b.cv.px(x+dx*i,y+dy*i,C(*c) if i>1 else C('white',4))
def dust(b,k,org=(0,0,0)):
    for i in range(6):
        a=i*pi/3+.3; r=4+k*2.2
        if k<4: dot(b,(org[0]+cos(a)*r,org[1]+sin(a)*r,k*.5),C('walk',5 if k<2 else 4),max(1,3-k),max(1,2-k//2))
def fly_taco(b,q): x,y,d=b.xy(q); b.add(3 if d>=-1 else -6,lambda cv:taco(cv,round(x)-2,round(y)))
# --- performances ---------------------------------------------------------------------------------
W8=[(6,0),(4,0),(1,0),(-2,0),(-5,.5),(-5,3),(0,4.5),(5,3)]
def steps(i): n,f=W8[i],W8[(i+4)%8]; return dict(fr=(2.6,n[0],n[1]),fl=(-2.6,f[0],f[1]),z=[1,0,-1,0][i%4])
DN,DW=(.25,.55,-.8),(0,.8,.55)
def idle():
    o=[]
    for i in range(8):
        z=[0,0,1,1,1,1,0,0][i]; o.append((dict(z=z,head=(0,0,[0,0,0,-1,0,0,0,0][i]),face='blink' if i==6 else '',R=(8,1,8.5-(i in(3,4))),L=(-7,5,9+(i in(1,2)))),[200,160,160,260,240,160,90,160][i]))
    return o
def flourish():
    """Nobody asked. The cleaver goes up, spins twice and comes home."""
    o=[(dict(z=1,R=(8,3,8)),160),(dict(z=2,R=(8,4,7),cu=(.1,.9,-.2),cw=(0,.2,1)),140)]
    for i in range(6):
        t=(i+.5)/6; h=15+14*4*t*(1-t); a=i*pi*4/6+.4
        def more(b,h=h,a=a): b.add(4,lambda cv:cleaver(b,(15,5,h),(0,cos(a),sin(a)),(0,-sin(a),cos(a)),cv,True))
        o.append((dict(z=-1 if i<3 else 0,R=(11,5,13 if i in(0,5) else 11),tool=None,more=more,head=(0,0,1 if 1<i<5 else 0),face=''),70))
    return o+[(dict(z=2,R=(11,4,10),cu=(.6,.4,.6),cw=(.7,0,-.7)),110),(dict(z=0,R=(11,3,13),cu=(.5,.1,.85),cw=(.85,0,-.5),face='joy',fx=lambda b:spark(b,(18,4,26),2)),340)]
def walk():
    o=[]
    for i in range(8):
        sw=[-4,-3,0,3,4,3,0,-3][i]; o.append((dict(steps(i),R=(7.5,1+sw*.9,8.5+abs(sw)*.3),L=(-7,5+(i%4==2),9.5+(i%4==1)),twist=sw*.035,head=(0,0,-(i%4==1)),lean=1),85))
    return o
def carry():
    """Three to go, held high: the job where the clock matters."""
    o=[]
    for i in range(8):
        sw=[-4,-3,0,3,4,3,0,-3][i]; o.append((dict(steps(i),tool=None,tacos=3,R=(7.5,sw*1.1,9+abs(sw)*.4),L=(-8,3,20+(i%4==1)),twist=sw*.035,head=(0,0,-(i%4==1)),lean=1.6),75))
    return o
def chop():
    a0,a1,a2=(.35,-.75,.55),(.05,.5,.85),(-.35,.85,-.5); w=(0,.9,-.4); h0,h1,h2=(8,-4,20),(6,5,21),(0,11,9)
    st=dict(fr=(3.5,-4,0),fl=(-3,5,0))
    return [(dict(z=1,R=(8,-1,12),cu=(.3,-.2,.9),cw=(0,.9,.2)),110),
     (dict(z=2,f=-2,lean=-2,twist=.5,R=h0,cu=a0,cw=(.2,.5,.8),L=(-7,6,11),face='mad',**dict(fr=(3.5,-3,0),fl=(-3,3,0))),230),
     (dict(z=-1,f=2,lean=1,twist=.1,R=h1,cu=a1,cw=w,L=(-7,3,10),face='shout',fx=lambda b:smear(b,(h0[0],h0[1]+1,h0[2]),(h1[0],h1[1]+2,h1[2]),a0,a1),**st),45),
     (dict(z=2,f=4,lean=3,twist=-.4,R=h2,cu=a2,cw=(0,-.5,-.85),L=(-8,0,10),face='shout',fx=lambda b:(smear(b,(h1[0],h1[1]+3,h1[2]),(h2[0],h2[1]+4,h2[2]),a1,a2,0,.92,(4,15)),bits(b,1.2,(0,17,6),1)),**st),45),
     (dict(z=3,f=4,lean=3,twist=-.45,R=(-1,11,7),cu=(-.35,.85,-.6),cw=(0,-.5,-.85),L=(-8,0,10),face='mad',fx=lambda b:(bits(b,3,(0,17,6),1),spark(b,(-3,19,4),3)),**st),130),
     (dict(z=2,f=3,lean=2,twist=-.3,R=(1,10,9),cu=(-.2,.9,-.3),cw=(0,-.3,-.9),L=(-8,1,10),fx=lambda b:bits(b,5.5,(0,17,6),1),**st),110),
     (dict(z=1,f=1,lean=1,R=(6,5,10),cu=(.1,.8,-.5),cw=(0,.5,.8),L=(-7,4,10),fr=(3,-1,0),fl=(-3,2,0),fx=lambda b:bits(b,8.5,(0,17,6),1)),110),
     (dict(z=0),160)]
def work():
    """At the board: two fast, one slow, the sound every street knows."""
    o=[]
    for i in range(8):
        dn=i in(1,3,6); h=(3,8,8.5) if dn else (4,7,13 if i not in(4,5) else 16)
        o.append((dict(z=1+dn,lean=1.5+dn*.5,R=h,cu=(-.5,.8,-.1) if dn else (-.35,.7,.6),cw=(0,.1,-1) if dn else (0,.6,-.75),L=(-4,7,8),tacos=-1,head=(0,0,-1 if dn else 0),more=board,fx=(lambda b,i=i:bits(b,1.6,(-1,11,8),i,4,spread=.8)) if dn else None),[70,80,70,90,90,130,90,160][i]))
    return o
def board(b):
    def f(cv):
        x,y,_=b.xy((-1,11,6)); x,y=round(x),round(y); cv.rect(x-7,y,14,2,C('wood',3)); cv.h_(x-7,y,14,C('wood',4)); cv.h_(x-7,y+2,14,C('wood',1)); cv.rect(x-3,y-2,5,2,C('brick',3)); cv.h_(x-2,y-2,2,C('brick',4)); cv.rect(x+3,y-1,2,1,C('leaf',3))
        for q in(-6,5): cv.v_(x+q,y+3,5,C('wood',1))
    b.add(1.5 if b.fy>-.3 else -8,f)
def serve():
    """Tortilla, meat, a flick of pineapple, and out it goes."""
    o=[(dict(z=1,tool=None,tacos=0,R=(4,7,12),L=(-4,8,10)),140)]
    for i,(q,n) in enumerate([((5,-1,22),0),((4,6,21),0),((-1,8,16),0)]):
        o.append((dict(z=0,tool=None,tacos=1,R=(6,2,20) if i==0 else (3,6,17) if i==1 else (0,8,13),L=(-4,8,10+(i==2)),head=(0,0,1),fx=lambda b,q=q:(dot(b,(q[0],q[1]+2,q[2]+5),C('gold',3),2,2),dot(b,(q[0],q[1]+2,q[2]+4),C('gold',2),2,1))),80))
    return o+[(dict(z=2,tool=None,tacos=1,L=(-4,9,9),R=(1,7,12)),110),(dict(z=1,f=1,lean=2,tool=None,tacos=2,L=(-2,12,12),R=(7,-2,9),face='joy',fl=(-3,3,0)),130),(dict(z=1,f=1,lean=2.5,tool=None,tacos=2,L=(-2,13,13),R=(7,-3,9),face='joy',fl=(-3,3,0),fx=lambda b:spark(b,(-5,16,20),2)),380),(dict(z=0,tool=None,tacos=2),140)]
def salsa():
    """Splash damage, honestly labelled."""
    o=[]
    for i in range(4): o.append((dict(z=1+i%2,tool='bottle',R=(7,5,17+(i%2)*3),cu=(-.2,.3,.95),cw=DW,L=(-7,4,9),face='mad' if i>1 else ''),75))
    o.append((dict(z=2,lean=-1,f=-1,tool='bottle',R=(6,2,19),cu=(0,.2,1),L=(-7,4,10),face='mad'),170))
    for i in range(5):
        def fx(b,i=i):
            for n,a in enumerate((-.55,-.18,.18,.55)):
                for j in range(34):
                    t=j/33; hd=(i+1)*.36
                    if t>hd or t<hd-.62 or (t>.6 and (j+n)%3==0): continue
                    d=13+t*16; q=(3*(1-t)+sin(a)*d,cos(a)*d,17+9*t-26*t*t); dot(b,q,C('red',2 if (j+n)%4 else 3),2,2)
                if i>=2:
                    m=min(3,i); X=(sin(a)*29,cos(a)*29)
                    x,y,dd=b.xy((X[0],X[1],0)); b.cv.ell(round(x),round(y),2+m*1.1,1+m*.3,C('red',1)); b.cv.h_(round(x)-m,round(y)-1,m+1,C('red',2)); b.cv.px(round(x)-m+1,round(y)-1,C('red',3))
                    if i==3: dot(b,(X[0],X[1],5),C('red',3),2,2)
        o.append((dict(z=1,lean=2,f=1,tool='bottle',R=(3,11,17),cu=(0,.95,-.15),L=(-8,1,11),face='shout',fr=(3,-3,0),fl=(-3,4,0),fx=fx),75))
    return o+[(dict(z=0,tool='bottle',R=(7,4,19),cu=(0,.1,1),face='joy'),260)]
def salute():
    return [(dict(z=1,R=(8,3,12),cu=(.1,.6,.7),cw=(0,.7,-.6)),90),(dict(z=-1,R=(6,6,21),cu=(-.1,.1,1),cw=(0,1,0),head=(0,0,1),fx=lambda b:spark(b,(6,7,33),1)),110),(dict(z=0,R=(6,6,21),cu=(-.1,.1,1),cw=(0,1,0),face='joy',fx=lambda b:spark(b,(6,7,33),2)),360),(dict(z=1,R=(8,4,13),cu=(.1,.7,.5),cw=(0,.5,-.7)),100)]
def hurt():
    return [(dict(z=1,f=-3,lean=-3,face='ouch',lift=3,R=(11,-3,14),L=(-10,1,15),cu=(.9,-.4,.4),fr=(3,1,0),fl=(-3,-1,0),fx=lambda b:spark(b,(0,8,14),3,('white',4))),70),(dict(z=2,f=-4,lean=-3,face='ouch',lift=5,R=(11,-2,12),L=(-9,2,13),cu=(.9,-.2,.1),fr=(3,1,0),fl=(-3,-1,0)),90),(dict(z=2,f=-3,lean=-1,face='ouch',lift=2,L=(-8,4,10)),90),(dict(z=1,f=-1),90)]
def defeat():
    S0=dict(tool=None,tacos=-1)
    def drop(q,a):
        return lambda b:(b.add(4,lambda cv:cleaver(b,q,(0.3,cos(a),sin(a)),(0,-sin(a),cos(a)),cv,True)))
    def both(*f): return lambda b:[g(b) for g in f]
    tac=lambda h,f=0:(lambda b:fly_taco(b,(0,f,h)))
    down=(10,7,1); sit=dict(sit=1,fr=(4.5,8,0),fl=(-4.5,8,0),R=(8,0,7),L=(-8,0,7))
    lie=lambda b:b.add(4,lambda cv:cleaver(b,down,(.5,.85,0),(.85,-.5,0),cv,True))
    o=[(dict(z=1,f=-3,lean=-3,face='ouch',lift=4,R=(10,-2,15),L=(-10,1,17),cu=(.6,-.2,.8)),90),
     (dict(z=0,f=-4,lean=-2,face='ouch',lift=6,R=(10,2,18),L=(-10,2,18),more=both(drop((11,4,22),.6),tac(34,3)),**S0),90),
     (dict(z=2,f=-4,lean=1,face='ouch',lift=4,R=(9,-1,16),L=(-9,-1,16),fr=(4,3,0),fl=(-4,2,0),more=both(drop((11,6,14),2.2),tac(42,2)),**S0),90),
     (dict(z=5,f=-5,lean=-1,face='ouch',lift=3,more=both(drop((11,7,5),4),tac(44,1)),**S0,**sit),80),
     (dict(z=7,f=-5,lean=-1,face='zz',lift=1,more=both(lie,tac(40)),fx=lambda b:dust(b,0,(0,-5,0)),**S0,**sit),80),
     (dict(z=6,f=-5,face='zz',more=both(lie,tac(33,-5)),fx=lambda b:dust(b,1,(0,-5,0)),**S0,**sit),80),
     (dict(z=8,f=-5,face='blink',head=(0,0,-1),more=both(lie,tac(24,-5)),fx=lambda b:dust(b,3,(0,-5,0)),**S0,**sit),130)]
    for i in range(6):
        def st(b,i=i):
            for k in range(3): a=i*pi/9+k*2*pi/3; q=(cos(a)*11,-5+sin(a)*11,29); dot(b,q,C('gold',4),2,2); dot(b,(q[0],q[1],q[2]-1),C('gold',2),2,1)
        o.append((dict(z=7,f=-5,face='zz',more=both(lie,tac(25,-5)),head=(0,0,0),fx=st,**S0,**sit),130))
    return o
def party():
    o=[]
    for i in range(8):
        t=i/8; up=max(0,sin(t*2*pi))*7; land=i in(4,5); L=1 if i<4 else -1
        o.append((dict(z=-up+(2 if land else 0),face='joy',R=(10,0,23 if i<5 else 20),cu=(.75+.15*L,-.1,.8),cw=(.8,0,-.75),L=(-8,3,22 if i<5 else 19),fr=(3.5,0,up),fl=(-3.5,0,up*.8),
            fx=(lambda b,i=i:([dot(b,(cos(q*2.4)*13,sin(q*2.4)*13,34-((i*4+q*7)%34)),C(['pink','gold','teal','club','red'][q%5],3),2,1+(i+q)%2) for q in range(12)]))),80))
    return o
ACTS=dict(idle=idle,flourish=flourish,salute=salute,walk=walk,carry=carry,work=work,serve=serve,chop=chop,salsa=salsa,hurt=hurt,defeat=defeat,party=party)
def frames(act,side): return [(frame(side,**k),ms) for k,ms in ACTS[act]()]
if __name__=='__main__':
    import sys
    for act in sys.argv[2:]:
        A={s_:frames(act,s_) for s_ in SIDES}; n=len(A['S']); big=Cv(n*84,5*78)
        for j,s_ in enumerate(SIDES):
            for i,(c,_) in enumerate(A[s_]): big.blit(c,40+i*84,62+j*78)
        save(big,f'{sys.argv[1]}/{act}.png',2,bg=(150,120,130)); print(act,n,sum(m for _,m in A['S']),'ms')
