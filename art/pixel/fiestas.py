"""What only three maps have. Match day: a full stadium, two faculties playing and the fans who plug the tunnels.
School visit: a yellow bus, a teacher with a flag and four children with too much energy.
Emos against punks: two crowds that came for a fight, and the three who walk out of the Metro with a drum.
python fiestas.py OUT.png shows everything."""
import sys
import elenco
from elenco import *
from relieve import relief,estadio,rnd,IN,OUT_
# --- people (they pass by, like the influencers: one sheet each) --------------------------------------------------
def d_kit(ramp,l,trim):
    def f(b,cv,x,y,s):
        w=9 if s!='E' else 8; cv.rect(x-5,y-1,w,5,C(ramp,l)); cv.v_(x-5,y,4,C(ramp,min(l+1,4))); cv.h_(x-5,y-1,w,C(*trim))
        if s in('N','NE'): cv.rect(x-2,y-7,4,4,C(*trim))                 # a patch where the number would be
        else: cv.h_(x-5,y-6,w,C(*trim)); cv.h_(x-5,y-5,w,C(*trim))
    return f
def d_maestra(b,cv,x,y,s):
    w=9 if s!='E' else 8; cv.rect(x-5,y-2,w,6,C('brick',1)); cv.v_(x-5,y-2,6,C('brick',2)); cv.h_(x-5,y+3,w,C('brick',0))
    if s in('N','NE'): return
    c=x+dict(S=0,SE=2,E=3)[s]; cv.rect(c-2,y-9,4,2,C('skin',3)); cv.v_(c-2,y-8,4,C('gold',3)); cv.v_(c+1,y-8,4,C('gold',3)); cv.rect(c-1,y-4,3,3,WHITE4); cv.px(c,y-3,C('blue',2))      # a badge on a ribbon
def d_school(pack,skirt):
    """Green jumper, white collar, and a backpack that weighs more than they do."""
    def f(b,cv,x,y,s):
        w=9 if s!='E' else 8
        if skirt: cv.rect(x-6,y-1,w+2,5,C('road',2)); [cv.v_(x-6+q,y-1,5,C('road',3)) for q in range(0,w+2,3)]; cv.h_(x-6,y+3,w+2,C('road',1))
        if s in('N','NE'):
            q=x-5 if s=='N' else x-6; cv.rect(q,y-10,9,10,C(pack,2)); cv.h_(q,y-10,9,C(pack,3)); cv.v_(q,y-9,8,C(pack,3)); cv.rect(q+2,y-5,5,4,C(pack,1)); cv.h_(q+3,y-4,3,C('gold',3)); return
        c=x+dict(S=0,SE=2,E=3)[s]; cv.rect(c-2,y-9,4,3,WHITE4); cv.px(c-1,y-7,C('red',2)); cv.px(c,y-7,C('red',2)); cv.v_(c-4,y-9,7,C(pack,3)); s!='E' and cv.v_(c+3,y-9,7,C(pack,2))
        if s=='E': cv.rect(x-8,y-9,4,8,C(pack,2)); cv.v_(x-8,y-9,8,C(pack,3))
    return f
def flag(b,h,u,w,cv):
    tip=along(h,norm(u),19); bar(b,cv,h,tip,C('wood',3),1); x,y=map(round,at(b,tip))
    for j in range(7): n=11-abs(j-3)*2; cv.h_(x+1 if b.side in('N','NE') else x-n+1,y+j,n,C('gold',3 if j<4 else 2))     # it flies away from her face
elenco.TOOL['flag']=flag
def notebook(b,h,cv): cube(b,cv,-4,4,h[1]-1,h[1]+4,h[2]-1,h[2],'white',(4,3,2,2)); bar(b,cv,(-4,h[1]+4,h[2]),(4,h[1]+4,h[2]),C('red',2))
G=elenco.WHO; base=dict(tone=0,long=0)
G.update(
 once=dict(base,hair='ink',top=MESSY,shirt=sh('gold',3,3,2,1),arm='gold',al=2,leg=('skin',3),shoe=('ink',1),dress=d_kit('blue',1,('white',4))),
 doce=dict(base,hair='dark',top=PARTED,shirt=sh('leaf',3,2,1,1),arm='leaf',al=2,leg=('skin',2),shoe=('white',4),dress=d_kit('white',3,('white',4))),
 arbitro=dict(base,hair='ink',top=SLICK,shirt=sh('pink',3,2,1,0),arm='pink',al=2,leg=('skin',3),shoe=('ink',1),dress=d_kit('ink',1,('ink',1))),
 maestra=dict(base,hair='dark',top=PARTED,knot=1,glasses=1,shirt=sh('jaca',4,3,2,1),arm='jaca',al=3,long=1,leg=('skin',2),shoe=('wood',1),dress=d_maestra),
 nina=dict(base,hair='dark',top=PARTED,mane=1,shirt=sh('leaf',3,2,1,1),arm='leaf',al=2,long=1,leg=('white',4),shoe=('ink',1),dress=d_school('pink',1)),
 nino=dict(base,hair='ink',top=MESSY,shirt=sh('leaf',3,2,1,1),arm='leaf',al=2,long=1,leg=('road',3),shoe=('ink',1),dress=d_school('blue',0)),
 nina2=dict(base,hair='wood',top=PARTED,knot=1,glasses=1,shirt=sh('leaf',3,2,1,1),arm='leaf',al=2,long=1,leg=('white',4),shoe=('ink',1),dress=d_school('jaca',1)),
 nino2=dict(base,hair='wood',top=MESSY,shirt=sh('leaf',3,2,1,1),arm='leaf',al=2,long=1,leg=('road',3),shoe=('red',2),dress=d_school('gold',0)))
KIDS=('nina','nino','nina2','nino2'); TEAMS=('once','doce'); NEW=(*TEAMS,'arbitro','maestra',*KIDS)
UP=dict(S=(.35,-.1,1),SE=(.4,-.1,1),E=(.2,-.35,1),NE=(.2,.1,1),N=(.2,.1,1))
for w in NEW: elenco.STAND[w]=dict(tool='flag',R=(10,-1,18),cu=UP) if w=='maestra' else {}
elenco.KEEP['maestra']=('R',)
def quick(w,ms): return loop_walk(w,ms)
def a_team(w): return dict(walk=quick(w,62),kick=[(dict(lean=-1,fr=(3,-6,3),R=(9,3,12),L=(-10,-2,14)),70),(dict(lean=1,fr=(3,8,5),R=(9,-3,13),L=(-9,4,12),z=-1),110),(dict(lean=1,fr=(3,4,1)),120)],
    cheer=[(dict(z=-h,face='joy',R=(9,1,22+k%2),L=(-9,1,22-k%2),fr=(3.5,0,h),fl=(-3.5,0,h*.7)),85) for k,h in enumerate((0,3,6,7,6,3,0,0))])
def a_kid(w):
    return dict(walk=quick(w,78),write=[(dict(item='drawing',L=(-3,7,11),R=(3+(k%3),8,13-(k%2)),head=(0,1,-1),face='blink' if k==5 else ''),170) for k in range(6)],
        point=[(dict(R=(8,5,23+(k in(1,2))),head=(0,-1,1),lean=-1,face='joy',z=-(k==1)),180) for k in range(4)],
        jump=[(dict(z=-h,face='joy',R=(9,0,21),L=(-9,0,21),fr=(3.5,1,h),fl=(-3.5,1,h)),75) for h in (0,3,6,7,6,3,0,0)])
for w in TEAMS+('arbitro',): setattr(elenco,'a_'+w,lambda w=w:a_team(w))
for w in KIDS: setattr(elenco,'a_'+w,lambda w=w:a_kid(w))
elenco.a_maestra=lambda:dict(call=[(dict(tool='flag',cu=UP,R=(10,-1,18+k%2),L=(-3,9,20),face='joy' if k%2 else ''),150) for k in range(4)])
elenco.STREET=tuple(elenco.STREET)+NEW
# --- emos against punks, and the ones with the drum (this really happened at that roundabout, in 2008) ----------------
LACIO={
'S':(0,["....mmmmmm....","..mmnnnnnnmm..",".mnnnNNNnnnnm.",".mnnNNnnnnnnm.",".mnnnnnnnnnnm.",".mQnnnnnnnnnm.","mnRQnnnnnnnnnm"]),
'SE':(0,["....mmmmmm......","..mmnnnnnnmm....",".mnnnNNNnnnnm...",".mnnNNnnnnnnm...",".mnnnnnnnnnnm...",".mnnnnQRnnnnnm..",".mmnnnQRnnnnnm.."]),
'E':(0,["....mmmmmm......","..mmnnnnnnmm....",".mnnnNNNnnnnm...",".mnnNNnnnnnnnm..",".mnnnnnnnnQRnm..",".mnnnnnnnnnQRnm.",".mmnnnnnnmnnQnm."]),
'NE':(0,["....mmmmmmm.....","...mnnnnnnnmm...","..mnnnNNNnnnnm..","..mnnNNnnnnnnm..","..mmnnnnnnnnnm..","..mmnnnnnnnnnnm."]),
'N':(0,["....mmmmmm....","..mmnnnnnnmm..",".mnnnNNNnnnnm.",".mnnNNnnnnnnm.",".mmnnnnnnnnmm.",".mmnnnnnnnnmm."])}
# The fringe goes on last: whatever the face is doing, one eye does not want to know.
FLECO={'S':(0,7,["mnRQnnnnm.....","mnnRnnnm......","mnnnnnm.......","mnnnnm........",".mnnm.........","..mm.........."]),'SE':(0,7,["......nnnnnnnm..","......mnnnnnm...",".......mnnnnm...","........mnnm....",".........mm....."]),'E':(0,7,["..........nnnm..","...........nnm..","............m..."])}
CRESTA={
'S':(-5,["......QR......","......QR......",".....QRRr.....",".....QRRr.....",".....QRRr.....","....QRRRRr....","....QRRRRr....","....mRRRrm....","..mbcRRRrcbm..",".mbcccRrcccbm.",".mccccccccccm."]),
'SE':(-5,["....QR..QR......","..QRRr.QRRr.....","..QRRrQRRRr.QR..",".QRRRRRRRRRQRr..",".QRRRRRRRRRRRr..",".QRRRRRRRRRRRr..",".rRRRRRRRRRRRr..","..rrRRRRRRRRr...","..mbrrrRRRRrc...",".mbbccccrrRcc...",".mmcccccccccc..."]),
'E':(-5,["...QR..QR.......",".QRRr.QRRr.QR...",".QRRRQRRRRQRRr..","QRRRRRRRRRRRRr..","QRRRRRRRRRRRRRr.","QRRRRRRRRRRRRRr.","rRRRRRRRRRRRRRr.",".rrRRRRRRRRRRr..","..mbrrrrrrrrrc..",".mbbcccccccccc..",".mmbbbcccccccc.."]),
'NE':(-5,["......QR..QR....",".QR..QRRr.QRr...",".QRRQRRRRQRRr...",".QRRRRRRRRRRRr..",".QRRRRRRRRRRRr..",".QRRRRRRRRRRRr..",".rRRRRRRRRRRRr..","..rRRRRRRRRRr...","..rRRRRRRrrbbm..",".mrRRrbbbbbbbb..",".mrRrbbbbbbbbc.."]),
'N':(-5,["......QR......","......QR......",".....QRRr.....",".....QRRr.....",".....QRRr.....","....QRRRRr....","....QRRRRr....","....QRRRRr....",".mbbQRRRRrbbm.",".mbbbRRRrbbbm.",".mbbbRRRrbbbm."])}
def d_emo(ramp):
    def f(b,cv,x,y,s):
        w=9 if s!='E' else 8; cv.h_(x-5,y-1,w,C('white',3)); [cv.px(x-4+q,y-1,C('ink',1)) for q in range(0,w-1,2)]          # a belt with studs
        if s in('N','NE'): return
        c=x+dict(S=0,SE=2,E=3)[s]; [cv.h_(x-5,y-q,w,C(ramp,3 if q==4 else 2)) for q in(4,7)]; cv.v_(c,y-9,5,C('red',2)); cv.px(c,y-4,C('red',1))
    return f
def d_punk(vest):
    def f(b,cv,x,y,s):
        w=9 if s!='E' else 8; cv.h_(x-5,y-1,w,C('white',4)); [cv.px(x-5+q,y-1,C('road',1)) for q in range(1,w,3)]; cv.px(x+3,y+1,C('white',3)); cv.px(x+4,y+2,C('white',3)); cv.px(x+3,y+3,C('white',3))      # a chain nobody has ever used
        if s in('N','NE'): cv.rect(x-2,y-7,4,4,C(vest,3)); cv.px(x-1,y-6,WHITE4); cv.px(x+1,y-6,WHITE4); cv.h_(x-1,y-4,2,WHITE4); return
        c=x+dict(S=0,SE=2,E=3)[s]; cv.rect(c-1,y-9,3,7,C(vest,3)); cv.v_(c-1,y-9,7,C(vest,4)); [cv.px(c-3,y-q,C('white',4)) for q in(9,7,5)]; s!='E' and [cv.px(c+3,y-q,C('white',4)) for q in(9,7,5)]
    return f
def d_canto(skirt,sash):
    """Loose trousers or a long skirt, and a garland somebody made this morning."""
    def f(b,cv,x,y,s):
        w=9 if s!='E' else 8
        for q in range(5): cv.h_(x-5-(q>1)-(q>3),y+q-1,w+(q>1)*2+(q>3)*2,C(skirt,3 if q in(1,) else 2))
        cv.h_(x-7,y+4,w+4,C(sash,4))
        if s in('N','NE'): cv.line(x-4,y-9,x+4,y-9,C(sash,4)); return
        c=x+dict(S=0,SE=2,E=3)[s]
        for q in range(-3,4): cv.px(c+q,y-4-abs(q)*1.5,C(sash,4)); cv.px(c+q,y-5-abs(q)*1.5,C('leaf' if q%2 else sash,3))
    return f
def pandero(b,h,u,w,cv):
    o=along(h,norm(u),4); disc(b,cv,o,(0,1,0),5.6,C('wood',3)); disc(b,cv,o,(0,1,0),4,WHITE4)
    x,y=map(round,at(b,o)); [cv.rect(x+i,y+j,2,2,C('gold',4)) for i,j in((-6,-1),(4,-1),(-1,-6),(-1,4))]
elenco.TOOL['pandero']=pandero
def tambor(b,h,cv):
    """A tall drum on a strap: skin on top, rope down the sides."""
    x,y=map(round,at(b,(0,h[1]-1,h[2]-4)))
    for q in range(12): w=6-(q>3)-(q>8)*0; cv.h_(x-w,y-2+q,2*w,C('brick',2)); cv.rect(x-w,y-2+q,2,1,C('brick',3)); cv.rect(x+w-2,y-2+q,2,1,C('brick',1))
    for i in(-5,-1,3): cv.line(x+i,y,x+i+2,y+8,C('gold',4)); cv.line(x+i+2,y+8,x+min(5,i+4),y,C('gold',3))
    cv.h_(x-6,y,12,C('wood',1)); cv.h_(x-5,y+9,10,C('wood',1)); cv.ell(x,y-2,6,2.2,C('white',4)); cv.ell(x,y-2,3,1.1,C('white',3))
G.update(
 emo=dict(base,hair='ink',top=LACIO,fleco=1,keys=dict(Q=('pink',4),R=('pink',3)),shirt=sh('ink',1,1,1,0),arm='pink',al=2,long=1,leg=('ink',1),shoe=('white',4),dress=d_emo('pink')),
 emo2=dict(base,hair='ink',top=LACIO,fleco=1,mane=1,keys=dict(Q=('jaca',4),R=('jaca',3)),shirt=sh('ink',1,1,1,0),arm='jaca',al=2,long=1,leg=('road',1),shoe=('pink',3),dress=d_emo('jaca')),
 punk=dict(base,hair='dark',top=CRESTA,keys=dict(m=('skin',1),n=('skin',2),Q=('teal',4),R=('teal',3),r=('teal',2)),shirt=sh('ink',1,1,1,0),arm='skin',al=3,leg=('road',2),shoe=('ink',1),dress=d_punk('white')),
 punk2=dict(base,hair='dark',top=CRESTA,mouth=1,keys=dict(m=('skin',1),n=('skin',2),Q=('gold',4),R=('gold',3),r=('brick',3)),shirt=sh('road',2,1,1,0),arm='skin',al=3,leg=('leaf',1),shoe=('ink',1),dress=d_punk('gold')),
 canto=dict(base,hair='dark',top=PARTED,mane=1,shirt=sh('gold',4,4,3,2),arm='gold',al=3,long=1,leg=('skin',2),shoe=('wood',2),dress=d_canto('gold','pink')),
 canto2=dict(base,hair='wood',top=PARTED,knot=1,shirt=sh('white',4,4,3,2),arm='white',long=1,leg=('skin',2),shoe=('wood',2),dress=d_canto('brick','gold')))
BANDS=('emo','emo2','punk','punk2'); SINGERS=('canto','canto2')
elenco.STAND.update(emo=dict(R=(3,6,11),L=(-3,6,12),head=(0,1,-1)),emo2=dict(R=(3,6,11),L=(-3,6,12),head=(0,1,-1)),punk={},punk2={},canto=dict(tool='pandero',R=(10,1,11),L=(-5,7,14),cu=(0,0,1)),canto2=dict(item='crate',R=(5,8,14),L=(-5,8,14)))
elenco.KEEP.update(canto=('R','L'),canto2=('R','L'))
def a_band(w):
    if w[:3]=='emo': pose=[(dict(R=(1,8,23+(k in(1,2))),L=(-4,6,10),head=(-(k in(1,2)),0,0),lean=0),[240,120,120,520][k]) for k in range(4)]     # out of the way, fringe. No: back
    else: pose=[(dict(R=(8,2,24+(k%2)*2),L=(-9,-1,9),fr=(5,1,0),fl=(-5,0,0),lean=1,face='shout' if k%2 else ''),[150,190][k%2]) for k in range(4)]
    d=[(dict(z=-h,face='joy',R=(9,1,22-h//2),L=(-9,1,16+h),fr=(3.5,0,h),fl=(-3.5,0,h*.7),twist=.3*(1 if k<4 else -1)),80) for k,h in enumerate((0,4,7,4,0,4,7,4))] if w[:4]=='punk' else \
      [(dict(s=q*1.4,z=-(k%2),face='joy',R=(9,2,20+q*2),L=(-9,2,20-q*2),twist=q*.25,head=(q*.6,0,0)),110) for k,q in enumerate((0,1,1.6,1,0,-1,-1.6,-1))]
    return dict(walk=quick(w,84),yell=[(dict(lean=1+(k in(1,2)),face='shout' if k in(1,2) else '',R=(7,8,20+2*(k in(1,2))),L=(-8,1,10),fr=(4,3,0),fl=(-4,-2,0)),[150,110,170,130][k]) for k in range(4)],pose=pose,dance=d)
def a_canto(w):
    hop=(0,2,3,2,0,2,3,2)
    if w=='canto': f=lambda k,h:dict(z=-h,tool='pandero',cu=(.3,0,1),face='joy' if k%4<2 else 'shout',R=(10,2,19+(k%2)*3),L=(-2+(k%2)*8,6,17+(k%2)*4),fr=(3.4,0,h),fl=(-3.4,0,h*.6),twist=.18*(1 if k<4 else -1))
    else: f=lambda k,h:dict(z=-h//2,face='shout' if k%4<2 else 'joy',item='crate',R=(5,8,14+(4 if k%2 else 0)),L=(-5,8,14+(0 if k%2 else 4)),fr=(3.4,0,h*.6),fl=(-3.4,0,h*.4))
    return dict(walk=quick(w,84),play=[(f(k,h),95) for k,h in enumerate(hop)])
for w in BANDS: setattr(elenco,'a_'+w,lambda w=w:a_band(w))
for w in SINGERS: setattr(elenco,'a_'+w,lambda w=w:a_canto(w))
NEW=NEW+BANDS+SINGERS; elenco.STREET=tuple(elenco.STREET)+BANDS+SINGERS
_head=elenco.draw_head
def draw_head(cv,X,Y,side,c,mood):
    _head(cv,X,Y,side,c,mood)
    if c.get('fleco') and side in FLECO: k={q:C(*v) for q,v in zip('mnNM',HAIR[c['hair']])}; k.update({q:C(*v) for q,v in c['keys'].items()}); x,y,rows=FLECO[side]; cv.art(X+x,Y+y,rows,k)
elenco.draw_head=draw_head
def small(cv,cut=(4,6,10,12,14)):
    """The same drawing with shorter legs and a shorter back, and all of the head: a child."""
    keep=[r for r in range(cv.h) if cv.oy-r not in cut]; o=Cv(cv.w,len(keep),cv.ox,cv.oy-len(cut)); o.p=cv.p[keep].copy(); return o
_frames=elenco.frames
def frames(w,act,side):
    if w=='canto2':
        kept=HOLD['crate']; HOLD['crate']=tambor
        try: return _frames(w,act,side)
        finally: HOLD['crate']=kept
    if w not in KIDS: return _frames(w,act,side)
    kept=HOLD['drawing']; HOLD['drawing']=notebook
    try: return [(small(c),ms) for c,ms in _frames(w,act,side)]
    finally: HOLD['drawing']=kept
elenco.frames=frames
# --- the fans in the tunnel ------------------------------------------------------------------------------------------
G.update(fan0=dict(G['once'],dress=lambda b,cv,x,y,s:cv.rect(x-5,y-1,9,3,C('blue',1)),leg=('blue',1),top=STRAW,shoe=('white',4)),fan1=dict(G['doce'],leg=('blue',2),dress=lambda b,cv,x,y,s:s in('S','SE') and (cv.h_(x-4,y-9,8,WHITE4),cv.rect(x+1,y-9,2,7,WHITE4)),mane=1),
 fan2=dict(G['once'],hair='wood',top=MESSY,shirt=sh('white',4,4,3,2),arm='white',leg=('road',2),dress=lambda b,cv,x,y,s:(cv.h_(x-5,y-7,9,C('gold',2)),cv.h_(x-5,y-3,9,C('gold',2)))),fan3=dict(G['doce'],hair='ink',top=SLICK,leg=('wood',2),dress=lambda b,cv,x,y,s:None))
def hinchas(v,k):
    """A tile of people with a ticket. Nobody is getting past them."""
    cv=Cv(92,104,46,84); r=(v*3+k*2)%8; hop=lambda q:[0,2,4,2,0,0,1,0][(r+q*3)%8]
    spots=[(-9,-7),(8,-8),(-8,8),(9,7)] if v%2 else [(0,-10),(-10,1),(10,0),(1,10)]
    for q,(a,b_) in enumerate(spots):
        h=hop(q); arms=dict(R=(9,1,22-(h>1)),L=(-9,1,21+(h>1))) if (q+v)%3 else dict(R=(9,1,20+(h>1)*2),L=(-7,3,9)); x,y=P(a,b_)
        cv.blit(person('fan%d'%((q+v)%4),['S','SE','E','SE'][(q+v)%4],z=-h,fr=(3,0,h),fl=(-3,0,h*.7),face='joy',**arms),x,y,flip=(q+v)%2==1)
    if v in(0,2):                                                     # a flag for each faculty
        c='gold' if v==0 else 'leaf'; x,y=-4,-34; cv.v_(x,y-40,42,C('wood',3)); w=[0,1,1,0][k]
        for i in range(26):
            d=round(sin((i+k*6.5)*.24)*2.2); cv.v_(x+1+i,y-40+d,15,C(c,3 if sin((i+k*6.5)*.24+1)>-.2 else 2)); cv.v_(x+1+i,y-34+d,3,C('white',4) if v==0 else C('white',3))
    cv.outline(); return cv
def balon(k):
    cv=Cv(14,14,7,10); cv.ell(.5,-2.5,3.4,3.4,WHITE4); [cv.px(x,y,INK) for x,y in([(0,-3),(-2,-4),(2,-2),(-1,-1)] if k==0 else [(-1,-4),(1,-3),(-2,-2),(1,-1)])]; cv.px(1,-1,C('white',2)); cv.outline(); return cv
# --- the stadium, full ------------------------------------------------------------------------------------------------
def lleno(state):
    """The same crater with somebody in every seat. state 0: still filling up; 1 sitting; 2 getting up; 3 up, arms and all: the wave."""
    up_=[0,0,2,5][state]
    where=lambda x,y:(lambda i,o:i/(i+o) if i>0 and o>0 else 0 if i<=0 else 1)(hypot(x/IN[0],y/IN[1])-1,1-hypot(x/OUT_[0],y/OUT_[1]))
    def who(x,y):
        t=where(x,y)
        if not .05<t<.74: return None
        k=int(t/.74*13); a=np.arctan2(y,x)*24/np.pi; n=int(np.floor(a*4.4+k*.5)); u=(a*4.4+k*.5)%1
        if state==0 and rnd(n,k,2)>.5: return None
        return n,k,u,(t/.74*13)%1
    side=lambda x,y,n,k:'gold' if (x<0)!=(rnd(n,k,5)<.07) else 'leaf'
    return who,up_,side,where
def estadio_lleno(state):
    import relieve
    who,up_,side,where=lleno(state); keep=relieve.relief; empty=lambda x,y:C('stone',4 if int(where(x,y)/.74*13)%2 else 3)
    def full(tiles,height,top,wall,tall,anchor):
        def h2(x,y):
            h=height(x,y); w=who(x,y); return h+(up_+(rnd(w[0],w[1],8)<.4) if w and .12<w[2]<.88 else 0)+(2 if w else 0)
        def top2(x,y,h):
            w=who(x,y)
            if not w: return top(x,y,height(x,y)) if state or not .05<where(x,y)<.74 else empty(x,y)
            if not .12<w[2]<.88: return empty(x,y) if state==0 else C('stone',1)
            n,k,u,v=w; r=rnd(n,k,3)
            if state==3 and v<.45 and (u<.34 or u>.66): return C('skin',4 if r<.5 else 3)           # hands in the air
            if v>.5: return C('wood',0) if r<.6 else C('ink',1) if r<.8 else C('gold',3)
            return C('skin',3 if r<.7 else 2)
        def wall2(x,y,z):
            w=who(x,y)
            if not w or h2(x,y)-z>5: return wall(x,y,z)
            n,k,u,v=w; r=rnd(n,k,4); c=side(x,y,n,k)
            if not .12<u<.88: return C('stone',1)
            if r<.16: return C('white',3)
            return C(c,(3 if c=='gold' else 3)-(u>.6)-(r>.8))
        return keep(tiles,h2,top2,wall2,tall+8,anchor)
    relieve.relief=full
    try: return relieve.estadio()
    finally: relieve.relief=keep
# --- the school bus --------------------------------------------------------------------------------------------------
from vida import Face,itext,glass,flipcv,truck as _truck
def bus(axis='a',dr=1):
    cv=Cv(160,130,80,90); L_,W_=78,26; hl,hw=L_//2,W_//2; A=axis=='a'
    def bx(l,z,dl,h,ramp,lv,dw=W_):
        l0=l if dr>0 else -l-dl
        cv.box(l0,-dw//2,z,dl,dw,h,ramp,lv) if A else cv.box(-dw//2,l0,z,dw,dl,h,ramp,lv)
    def side(l,dl,h,z,fn):
        f=Face(dl,h,'l' if A else 'r'); fn(f); l0=l if dr>0 else -l-dl
        cv.left(f,l0,hw,z) if A else cv.right(f,hw,l0+dl,z)
    def end(l,h,z,fn):
        f=Face(W_,h,'r' if A else 'l'); fn(f); cv.right(f,l,hw,z) if A else cv.left(f,-hw,l,z)
    def body(f):
        f.rect(0,0,60,30,f.c('gold',2)); f.h_(0,0,60,f.c('gold',3)); f.rect(0,15,60,2,f.c('ink',1)); f.rect(0,20,60,1,f.c('ink',1)); f.rect(0,28,60,2,f.c('road',1))
        for q in range(5): glass(f,3+q*11,4,9,9); f.rect(5+q*11,9,4,4,f.c('skin',3 if q%2 else 2)); f.h_(5+q*11,8,4,f.c('ink',1))       # they wave at everybody
    def nose(f): f.rect(0,0,18,17,f.c('gold',2)); f.h_(0,0,18,f.c('gold',3)); f.rect(0,15,18,2,f.c('road',1)); f.h_(3,5,9,f.c('ink',1))
    parts=[lambda:(bx(-hl,4,60,30,'gold',(4,3,2)),side(-hl,60,30,34,body)),lambda:(bx(hl-18,4,18,17,'gold',(4,3,2)),side(hl-18,18,17,21,nose))]
    for q in (parts if dr>0 else parts[::-1]): q()
    if dr>0:
        end(hl,17,21,lambda f:(f.rect(0,0,W_,17,f.c('gold',2)),f.h_(0,0,W_,f.c('gold',3)),f.rect(6,3,W_-12,7,INK),[f.h_(6,y,W_-12,f.c('white',2)) for y in(4,6,8)],f.rect(1,4,4,4,C('lamp',1)),f.rect(W_-5,4,4,4,C('lamp',1)),f.rect(0,12,W_,3,f.c('white',2)),f.h_(0,16,W_,INK)))
        end(hl-18,13,34,lambda f:(f.rect(0,0,W_,13,f.c('gold',2)),f.rect(1,0,W_-2,3,f.c('gold',3)),glass(f,2,4,W_-4,8),f.rect(3,1,2,2,C('red',3)),f.rect(W_-5,1,2,2,C('red',3))))
    else: end(hl,30,34,lambda f:(f.rect(0,0,W_,30,f.c('gold',2)),glass(f,3,4,8,8),glass(f,W_-11,4,8,8),f.rect(W_//2-1,3,2,24,f.c('gold',1)),f.rect(0,18,W_,2,f.c('ink',1)),[f.rect(x,22,3,3,C('red',2)) for x in(1,W_-4)],f.rect(0,28,W_,2,f.c('road',1))))
    for l in(-hl+13,hl-12):
        x,y=P(l*dr,hw) if A else P(hw,l*dr); y-=2; cv.ell(x+.5,y,4.4,5.4,INK); cv.ell(x+.5,y,2.2,2.8,C('gold',3)); cv.px(x,y,C('white',4))
    cv.outline(); return cv
def busside(dr=1):
    cv=Cv(130,84,65,74); h=46; g=lambda l:C('gold',l)
    cv.rect(-h,-46,70,41,g(2)); cv.rect(-h,-47,70,4,g(4)); cv.rect(24,-26,22,21,g(2)); cv.h_(24,-26,22,g(4)); cv.rect(-h,-23,92,2,C('ink',1)); cv.rect(-h,-17,92,1,C('ink',1)); cv.rect(-h,-8,92,3,C('road',1))
    for q in range(5):
        f=Face(10,11,'l'); glass(f,0,0,10,11); cv.blit(f,-h+4+q*13,-40); cv.rect(-h+7+q*13,-34,5,5,C('skin',3 if q%2 else 2)); cv.h_(-h+7+q*13,-35,5,C('ink',1))
    cv.rect(43,-19,3,5,C('lamp',1)); cv.rect(-h,-15,2,4,C('red',2))
    for x in(-h+16,h-15): cv.ell(x+.5,-5,6,6,INK); cv.ell(x+.5,-5,3,3,g(3)); cv.px(x,-6,WHITE4)
    cv.outline(); return cv if dr>0 else flipcv(cv)
def busfront(to=1):
    cv=Cv(70,96,35,78); h=17; W_=34; g=lambda l:C('gold',l)
    for x in(-h+1,h-7): cv.rect(x,-5,6,7,INK)
    cv.rect(-h,-54,W_,49,g(2)); cv.rect(-h,-55,W_,4,g(4)); cv.v_(-h,-52,46,g(3)); cv.v_(h-1,-52,46,g(1))
    f=Face(W_-8,13,'l'); glass(f,0,0,W_-8,13); cv.blit(f,-h+4,-46)
    for x in(-h+2,h-5): cv.rect(x,-51,3,3,C('red',3))
    if to>0: cv.rect(-h,-30,W_,25,g(3)); cv.h_(-h,-30,W_,g(4)); cv.rect(-9,-24,18,9,INK); [cv.h_(-9,y,18,C('white',2)) for y in(-22,-19,-16)]; [cv.rect(x,-22,4,5,C('lamp',1)) for x in(-h+2,h-6)]
    else: cv.rect(-1,-50,2,42,g(1)); cv.rect(-h,-28,W_,2,C('ink',1)); [cv.rect(x,-16,4,4,C('red',2)) for x in(-h+2,h-6)]
    cv.h_(-h,-9,W_,C('white',2)); cv.rect(-h,-8,W_,3,C('road',1)); cv.outline(); return cv
def catalogue_events():
    from juego import TRUCK
    o={}
    for k in range(4): f,n=estadio_lleno(k); o['prop_stadium_%d'%k]=(f,n,0,'pieces')
    for v in range(4): o['prop_hinchas_%d'%v]=([hinchas(v,k) for k in range(4)],['f%d'%k for k in range(4)],0)
    o['prop_balon']=([balon(0),balon(1)],['f0','f1'],3)
    for way,(ax,d) in TRUCK.items(): o['prop_truck_escuela_'+way]=([bus(ax,d)],None,0)
    for way,c in dict(e=busside(1),w=busside(-1),s=busfront(1),n=busfront(-1)).items(): o['prop_truck_escuela_'+way]=([c],None,0)
    return o
if __name__=='__main__':
    big=Cv(1240,900,0,0); y=44
    for w in NEW:
        x=26
        for act in elenco.acts(w)[0]:
            for s in(('SE','N') if act in('walk',) else ('SE',)):
                for c,_ in elenco.frames(w,act,s)[::2]: big.blit(c,x,y); x+=34
        y+=48
    x=40
    for v in range(4): big.blit(hinchas(v,0),x,y+60); big.blit(hinchas(v,2),x+52,y+60); x+=120
    big.blit(balon(0),x,y+60)
    x=70
    for i,c in enumerate((bus('a',1),bus('a',-1),bus('b',1),bus('b',-1),busside(1),busside(-1),busfront(1),busfront(-1))): big.blit(c,x+i*130,y+170)
    save(big,sys.argv[1],1,bg=(98,155,60))
    for k in(range(4) if len(sys.argv)>2 else ()):
        b=Cv(480,340,210,170); f,n=estadio_lleno(k)
        for q,w_ in sorted(zip(f,n),key=lambda t:sum(map(int,t[1].split('_')))): x,y=map(int,w_.split('_')); b.blit(q,(x-y)*24,(x+y)*12+0)
        save(b,sys.argv[2]+'%d.png'%k,1,bg=(98,155,60))
