"""The rest of the crew, on the Taquero's turning body: seven trades, five drawn sides each.
python elenco.py OUT/ [who ...] writes a sheet per character to look at. No letters on props: the game mirrors them."""
from taquero import *
from taquero import EYES,BODY,WHITE4,WHITE2
T=lambda l:C('tela',l)
FACE={
'S':[".mccccccccccm.",".mccddccddccm.","bbcwOccccOwcbb","abcwOccccOwcba","abccccddccccba",".bccccccccccb.",".bbccccccccbb.","..bbcaaaacbb..","...bbccccbb..."],
'SE':[".mmcccccccccc...",".mmccddccddcb...",".mbcdwOcdwOc....",".abcdwOcdwOcc...",".abccccccddcc...","..bcccccccccb...","..bbccccccccb...","...bbcaaacbb....","....bbccccb....."],
'E':[".mmmmbbccccc....",".mmmbbccccddb...",".mmbabcccdwOc...",".mbbaacccdwOc...",".mbbbbccccccdd..","..bbbcccccccc...","...bbcccccccc...","...bbbcccaaac...","....bbbccccb...."],
'NE':["..mmmmmmmmmbbc..","..mnmmnmmmmbccb.","..mmnmmnmmabcdb.","..mmmmmmmmaabcc.","..bmmnmmmmbbccc.","...bmmmmmbbccc..","...bbmmmbbbccc..","....bbbbbbbbb...","....abbbbbbb...."],
'N':[".mmmmmmmmmmmm.",".mmmmmmmmmmmm.","bmnmmnmmnmmmmb","abmnmmnmmnmmba","abmmmmmmmmmmba",".bmnmmnmmnmmb.","..bmmmmmmmmb..","...bbbccbbb...","....abbbba...."]}
OX={'S':-7,'SE':-7,'E':-7,'NE':-8,'N':-7}
# hair and hats: (first row, rows), row 6 is the brow
MESSY={
'S':(-1,["......mm......","....mmnnmm....","..mnnNNnnnmm..",".mnNNnnnnnnmm.",".mnnnnnnnnnnm.",".mnnmnnnmnnmm.",".mnmcmnmccnmm.",".mmccccmccccm."]),
'SE':(-1,[".......mm.......","....mmnnmm......","..mmnnNNnnmm....",".mnnNNnnnnnm....",".mnnnnnnnnnnm...",".mmnnnnmnnnmm...",".mmnnmncmnccm...",".mmmmcccccccb..."]),
'E':(-1,[".......mm.......","....mmnnnm......","..mmnnNNnnm.....",".mnnNNnnnnnm....",".mnnnnnnnnnnm...",".mmnnnnnnnmnm...",".mmmnnmnnccmc...",".mmmmmmbccccc..."]),
'NE':(-1,["........mm......","....mmmnnmm.....","...mnnNNnnnmm...","..mnnNNnnnnnm...","..mnnnnnnnnnnm..","..mmnnnnnnnnnm..","..mmnnmnnnmnm..."]),
'N':(-1,["......mm......","....mmnnmm....","..mmnnNNnnmm..",".mnnNNnnnnnnm.",".mnnnnnnnnnnm.",".mmnnnmnnnnmm.",".mnmnnnnmnnmm."])}
PARTED={
'S':(0,["....mmmmmm....","..mmnnnnnnmm..",".mnnnNNNnnnnm.",".mnbnnnnnnnnm.",".mmcbnnnnnnmm.",".mccccmmmmmcm.",".mccccccccccm."]),
'SE':(0,["....mmmmmm......","..mmnnnnnnmm....",".mnnnnNNNnnnm...",".mnnnbnnnnnnm...",".mmnnncbnnnnm...",".mmmccccccmmc...",".mmcccccccccc..."]),
'E':(0,["....mmmmmmm.....","..mmnnnnnnnm....",".mnnnNNNnnnnm...",".mnnnnnnnnnnmm..",".mmnnnnnnnnnnm..",".mmmmnnncccccc..",".mmmmbbccccc...."]),
'NE':(0,["....mmmmmmm.....","...mnnnnnnnmm...","..mnnnNNNnnnnm..","..mnnnnnnnnnnm..","..mmnnnnnnnnnm..","..mmnnnnnnmmc..."]),
'N':(0,["....mmmmmm....","..mmnnnnnnmm..",".mnnnNNNnnnnm.",".mnnnnnnnnnnm.",".mmnnnnnnnnmm.",".mmnnnnnnnnmm."])}
QUIFF={
'S':(-2,["......mnnnm...","....mnNMNNnm..","...mnNMMNNNnm.","..mnNMMNNNnnm.",".mnNMNNNnnnnm.",".mnnNnnnnnnmm.",".mmnnncddcnmm.",".mccddddddccm.",".mccccccccccm."]),
'SE':(-2,[".......mnnnnm...",".....mnNMNNnnm..","...mnnNMMNNNnm..","..mnnNMMNNNnnm..",".mnnNMNNNnnnm...",".mnnnnnnnnnm....",".mmnnncdddcb....",".mmcddddddcb....",".mmcccccccccc..."]),
'E':(-2,[".......mnnnnm...",".....mnNMNNnnm..","...mnnNMMNNNnnm.","..mnnNMMNNNnnnm.",".mnnNNNNnnnnnm..",".mnnnnnnnnnmm...",".mmnnnnncdddc...",".mmmmbbcddddc...",".mmmmbbccccc...."]),
'NE':(-2,[".......mnnnm....",".....mnNNNnnm...","....mnNNNNNnnm..","...mnnNNNnnnnm..","..mnnNNnnnnnnm..","..mnnnnnnnnnm...","..mmnnnnnnmmc..."]),
'N':(-2,["......nnnnm...","....mnNNNnnm..","...mnNNNNnnnm.","..mnnNNnnnnnm.",".mnnnnnnnnnnm.",".mnnnnnnnnnmm.",".mmnnnnnnnnmm."])}
SLICK={
'S':(0,["....mmmmmm....","..mmnNnnNnmm..",".mnnNnnNnnNnm.",".mnNnnNnnNnnm.",".mnnnnnnnnnnm.",".mVmcddddcmVm.",".VccccccccccV."]),
'SE':(0,["....mmmmmm......","..mmnnNnnNmm....",".mnnNnnNnnNnm...",".mnNnnNnnNnnm...",".mnnnnnnnnnmm...",".mmVmccddddcb...",".mmVcccccccccc.."]),
'E':(0,["....mmmmmm......","..mmnnnnNnmm....",".mnnnNNNnnnnm...",".mnNNnnnNNnnm...",".mmnnnNNnnnnm...",".mmmnnnnmcdddc..",".mmmVVbcccccc..."]),
'NE':(0,["....mmmmmmm.....","...mnnNnnnmm....","..mnnNnnNnnnm...","..mnNnnNnnNnm...","..mnnnNnnNnnm...","..mmnnnnnnnVc..."]),
'N':(0,["....mmmmmm....","..mmnNnnNnmm..",".mnnNnnNnnNnm.",".mnNnnNnnNnnm.",".mnnNnnNnnnnm.",".mmnnNnnNnnmm."])}
BEANIE={
'S':(-1,["......QQ......","....rRRRRr....","..rRRQQQRRrr..",".rRRQQRRRRRrr.",".rRRRRRRRRRrr.",".QRQRQRQRQRQr.",".rqrqrqrqrqrq.",".mccccccccccm."]),
'SE':(-1,[".....QQ.........","....rRRRRr......","..rRRQQQRRrr....",".rRRQQRRRRRrr...",".rRRRRRRRRRrr...",".QRQRQRQRQRQr...",".rqrqrqrqrqrq...",".mmcccccccccc..."]),
'E':(-1,["....QQ..........","...rRRRRRr......","..rRRQQQRRrr....",".rRRQQRRRRRrr...",".rRRRRRRRRRrr...",".QRQRQRQRQRQr...",".rqrqrqrqrqrq...",".mmmmbbccccc...."]),
'NE':(-1,["......QQ........",".....rRRRRr.....","...rRRQQQRRrr...","..rRRQQRRRRRrr..","..rRRRRRRRRRrr..","..QRQRQRQRQRQr..","..rqrqrqrqrqrq.."]),
'N':(-1,["......QQ......","....rRRRRr....","..rRRQQQRRrr..",".rRRQQRRRRRrr.",".rRRRRRRRRRrr.",".QRQRQRQRQRQr.",".rqrqrqrqrqrq."])}
STRAW={
'S':(0,["....gGGGGg....","..gGYYGYGGgg..","..GYGYGGGGGg..","..RQQRRRRRRr..","gGYYYYGYYGGGGg","ggGgGgGgGgGggg","zbbbbbbbbbbbbz"]),
'SE':(0,["....gGGGGg......","..gGYYGYGGgg....","..GYGYGGGGGg....","..RQQRRRRRRr....","gGYYYYGYYGGGGGgg","ggGgGgGgGgGgggg.",".zbbbbbbbbbbbz.."]),
'E':(0,["....gGGGGg......","..gGYYGYGGgg....","..GYGYGGGGGg....","..RQQRRRRRRr....","gGYYYYGYYGGGGGgg","ggGgGgGgGgGggggg",".mmmbbbbbbbbb..."]),
'NE':(0,[".....gGGGGg.....","...gGYYGYGGgg...","...GYGYGGGGGg...","...RQQRRRRRRr...",".gGYYYYGYYGGGGg.",".ggGgGgGgGgGggg."]),
'N':(0,["....gGGGGg....","..gGYYGYGGgg..","..GYGYGGGGGg..","..RQQRRRRRRr..","gGYYYYGYYGGGGg","ggGgGgGgGgGggg"])}
BRIM={
'S':(0,["....gGGGGg....","...GYYGGGGg...","...GYGGGGGg...","...RQQRRRRr...","gGYYYYGYYGGGGGg","GgGgGgGgGgGgGgg",".zzbbbbbbbbzz."]),
'SE':(0,["....gGGGGg......","...GYYGGGGg.....","...GYGGGGGg.....","...RQQRRRRr.....","gGYYYYGYYGGGGGGg","GgGgGgGgGgGgGggg",".mzbbbbbbbbbz..."]),
'E':(0,["....gGGGGg......","...GYYGGGGg.....","...GYGGGGGg.....","...RQQRRRRr.....","gGYYYYGYYGGGGGGg","ggGgGgGgGgGgGggg",".mmmbbbbbbbb...."]),
'NE':(0,[".....gGGGGg.....","....GYYGGGGg....","....GYGGGGGg....","....RQQRRRRr....",".gGYYYYGYYGGGGGg",".GgGgGgGgGgGgGgg"]),
'N':(0,["....gGGGGg....","...GYYGGGGg...","...GYGGGGGg...","...RQQRRRRr...","gGYYYYGYYGGGGGg","GgGgGgGgGgGgGgg"])}
HAIR=dict(wood=(('wood',0),('wood',1),('wood',2),('wood',3)),ink=(('ink',0),('ink',1),('road',1),('road',3)),fair=(('wood',1),('wood',2),('wood',3),('gold',3)),dark=(('ink',1),('wood',0),('wood',1),('wood',2)))
# --- 3D helpers, in body space ----------------------------------------------------------------------
def at(b,q): return b.xy(q)[:2]
def bar(b,cv,p,q,c,w=1): cv.line(*at(b,p),*at(b,q),c,w)
def face3(b,cv,pts,c): cv.poly([at(b,p) for p in pts],c)
def cube(b,cv,s0,s1,f0,f1,u0,u1,ramp,ls=(4,3,2,1)):
    """Lit from the upper left, like everything else in the city: top, left-facing, front, right-facing."""
    for (ns,nf),pts in(((1,0),[(s1,f0),(s1,f1)]),((-1,0),[(s0,f0),(s0,f1)]),((0,1),[(s0,f1),(s1,f1)]),((0,-1),[(s0,f0),(s1,f0)])):
        gx,_,gy=b.xy((ns,nf,0))
        if gy>.05: (p,q)=pts; face3(b,cv,[(*p,u0),(*q,u0),(*q,u1),(*p,u1)],C(ramp,ls[1] if gx<-.3 else ls[3] if gx>.3 else ls[2]))
    face3(b,cv,[(s0,f0,u1),(s1,f0,u1),(s1,f1,u1),(s0,f1,u1)],C(ramp,ls[0]))
def along(h,u,a): return tuple(h[i]+u[i]*a for i in range(3))
def inked(b,cv,fn):
    t=Cv(cv.w,cv.h,cv.ox,cv.oy); fn(t); t.outline(INK,sel=False); cv.blit(t)
# --- tools: fn(b, hand, points-to, edge, canvas) ------------------------------------------------------
def hammer(b,h,u,w,cv):
    u,w=norm(u),norm(w); bar(b,cv,along(h,u,-2),along(h,u,8),C('wood',3),2); t=along(h,u,8); bar(b,cv,along(t,w,-3),along(t,w,3),C('road',3),3); bar(b,cv,along(t,w,-3),along(t,w,2),C('white',3))
def disc(b,cv,o,u,r,c):
    """A round thing seen from wherever we happen to stand."""
    u=norm(u); e1=norm((u[1],-u[0],0)) if abs(u[2])<.95 else (1,0,0); e2=(e1[1]*u[2]-e1[2]*u[1],e1[2]*u[0]-e1[0]*u[2],e1[0]*u[1]-e1[1]*u[0]); P_=[at(b,tuple(o[i]+(e1[i]*cos(a)+e2[i]*sin(a))*r for i in range(3))) for a in [k*pi/8 for k in range(16)]]
    cv.poly(P_,c); [cv.line(*P_[k],*P_[(k+1)%16],c) for k in range(16)]
def mega(b,h,u,w,cv):
    u=norm(u); near=b.xy(u)[2]>-.1; Q=[(i*.5,1.3 if i<8 else 1.3+(i-8)*.32) for i in range(17)]
    for a,r in (Q if near else Q[::-1]): disc(b,cv,along(h,u,a),u,r,WHITE4 if a<3 else C('white',2) if a<3.6 else WHITE4 if a>7.6 else T(3 if a<5 else 2))
    if near: disc(b,cv,along(h,u,8.2),u,2.4,T(0)); x,y=at(b,along(h,u,8.4)); cv.px(round(x),round(y),WHITE4)
def plane(b,h,u,w,cv):
    u=norm(u); n=along(h,u,8); k=along(h,u,-3); face3(b,cv,[n,(k[0]+3.5,k[1],k[2]+1.5),k],WHITE4); face3(b,cv,[n,(k[0]-3.5,k[1],k[2]+1.5),k],WHITE4); bar(b,cv,n,(k[0]-3.5,k[1],k[2]+1.5),C('white',3)); face3(b,cv,[n,k,(k[0],k[1],k[2]-2.5)],C('white',2)); bar(b,cv,n,k,C('white',1)); x,y=at(b,along(h,u,1)); cv.px(round(x),round(y),T(2))
def card(b,h,u,w,cv):
    u,w=norm(u),norm(w); q=lambda a,c:tuple(h[i]+u[i]*a+w[i]*c for i in range(3)); P4=[q(1,-2.5),q(8,-2.5),q(8,2.5),q(1,2.5)]; A=[at(b,p) for p in P4]
    if abs(sum(A[i][0]*A[(i+1)%4][1]-A[(i+1)%4][0]*A[i][1] for i in range(4)))/2<9: bar(b,cv,q(1,0),q(8,0),C('gold',3),2); return
    face3(b,cv,P4,C('gold',3)); bar(b,cv,q(1,1.4),q(7.5,1.4),C('wood',2)); bar(b,cv,q(1,-2.4),q(8,-2.4),C('gold',4)); x,y=at(b,q(3,-.8)); cv.px(round(x),round(y),C('gold',1))
def phone(b,h,u,w,cv):
    x,y=map(round,at(b,h)); cv.rect(x-1,y-7,5,8,INK); front=b.fy>-.3
    cv.rect(x,y-6,3,5,C('blue',4) if not front else C('road',1)); front and cv.px(x,y-6,C('white',4))
def pitcher(b,h,u,w,cv):
    x,y=map(round,at(b,h)); tip=u[1]>.5; cv.rect(x-1,y-6,6,6,C('white',2)); cv.v_(x-1,y-6,6,WHITE4); cv.v_(x+4,y-6,6,C('white',1)); cv.h_(x-1,y-7,6,WHITE4); cv.px(x+5,y-6,WHITE4); cv.px(x-2,y-7,C('white',3))
def keys(b,h,u,w,cv):
    x,y=map(round,at(b,along(h,norm(u),4))); cv.ell(x+.5,y-2,2.4,2.4,C('gold',3)); cv.px(x,y-2,INK); cv.rect(x-2,y+1,2,5,C('gold',3)); cv.rect(x+1,y+1,2,4,C('white',3)); cv.px(x-3,y+4,C('gold',2)); cv.px(x+3,y+3,C('white',2))
def papers(b,h,u,w,cv):
    x,y=map(round,at(b,along(h,norm(u),3))); cv.rect(x-3,y-4,7,8,WHITE4); cv.h_(x-2,y-2,4,C('road',3)); cv.h_(x-2,y,5,C('road',3)); cv.rect(x+1,y+1,2,2,C('brick',2)); cv.v_(x+3,y-4,8,C('white',2))
def fist(b,h,u,w,cv): pass
def handset(b,o,cv,lit=0,wide=0):
    """A telephone held up at o. Whoever stands behind it sees the picture; everybody else gets three lenses."""
    x,y=map(round,at(b,o)); w,t=((8,5) if wide else (4,7)); w=w if abs(b.fx)<.9 else 2; x-=w//2; y-=t//2
    if b.fy<-.3: cv.rect(x,y,w,t,C('glass',3)); cv.rect(x,y+t//2,w,t-t//2,C('leaf',3)); cv.rect(x+w//2-1,y+t//2-1,2,3,C('pink',3)); cv.px(x+w-1,y,C('red',2))
    else:
        cv.rect(x,y,w,t,C('pink',3)); cv.v_(x,y,t,C('pink',4)); cv.v_(x+w-1,y,t,C('pink',2)); w>2 and (cv.rect(x,y,2,3,INK),cv.px(x,y,C('glass',3)),cv.px(x,y+2,C('glass',3)))
        lit and cv.rect(x+(w>2),y,2,2,C('lamp',1))
def stick(b,h,u,w,cv):
    """The arm they were not born with."""
    u=norm(u); n=13; bar(b,cv,along(h,u,2),along(h,u,n),C('white',3)); bar(b,cv,along(h,u,-3),along(h,u,2),C('road',2),2); handset(b,along(h,u,n+2),cv)
def snap_(b,h,u,w,cv): stick(b,h,u,w,cv); handset(b,along(h,norm(u),15),cv,1)
def filming(b,h,u,w,cv): handset(b,(0,h[1]+2,h[2]+1),cv,0,1)
def ladle(b,h,u,w,cv):
    """Wooden, longer than her arm, and it has raised four generations."""
    u=norm(u); bar(b,cv,along(h,u,-3),along(h,u,9),C('wood',4)); x,y=map(round,at(b,along(h,u,10.5))); cv.rect(x-1,y-1,4,3,C('wood',3)); cv.h_(x-1,y-1,4,C('wood',4)); cv.h_(x,y,2,C('brick',2))
TOOL=dict(ladle=ladle,hammer=hammer,mega=mega,plane=plane,card=card,phone=phone,pitcher=pitcher,keys=keys,papers=papers,stick=stick,snap=snap_,filming=filming)
def cup(b,h,cv):
    x,y=map(round,at(b,h)); cv.rect(x-2,y-4,6,4,WHITE4); cv.v_(x+3,y-4,4,C('white',2)); cv.h_(x-1,y-4,4,C('wood',2)); cv.h_(x-3,y,8,C('white',2)); cv.px(x+4,y-3,C('white',3))
def laptop(b,h,cv):
    h=(0,h[1]+1,h[2]); cube(b,cv,-5,5,h[1]-2,h[1]+3.5,h[2],h[2]+1,'road',(4,3,3,2)); q=[(-5,h[1]+3.5,h[2]),(5,h[1]+3.5,h[2]),(5,h[1]+6,h[2]+7),(-5,h[1]+6,h[2]+7)]; face3(b,cv,q,C('white',2) if b.fy>-.3 else C('blue',4))
    if b.fy>.3: x,y=at(b,(0,h[1]+5,h[2]+4)); cv.rect(round(x)-1,round(y),2,2,T(2))
def sale(b,h,cv):
    """His sign: a post, a board in the club's colour and a little house."""
    cv.line(*at(b,(h[0],h[1],0)),*at(b,(h[0],h[1],16)),C('wood',2),2); x,y=map(round,at(b,(h[0],h[1],20))); w=5 if abs(b.fx)<.9 else 3
    cv.rect(x-w,y-6,2*w+2,11,T(2)); cv.h_(x-w,y-6,2*w+2,T(3)); cv.v_(x+w+1,y-6,11,T(1)); cv.h_(x-w,y+5,2*w+2,T(0))
    if w>4: cv.poly([(x-3,y-1),(x+4,y-1),(x+1,y-4),(x,y-4)],WHITE4); cv.rect(x-2,y,6,4,WHITE4); cv.rect(x,y+1,2,3,T(1))
    else: cv.v_(x,y-3,6,WHITE4); cv.v_(x+1,y-3,6,WHITE4)
def placard(b,h,cv):
    cv.line(*at(b,(h[0],h[1],h[2]-7)),*at(b,(h[0],h[1],h[2]+12)),C('wood',3),2); x,y=map(round,at(b,(h[0],h[1],h[2]+17))); cv.rect(x-6,y-5,13,10,WHITE4); cv.v_(x+6,y-5,10,C('white',2)); cv.h_(x-6,y+4,13,C('white',2)); cv.rect(x,y-4,2,5,T(2)); cv.rect(x,y+2,2,2,T(2))
def crate(b,h,cv): cube(b,cv,-6,6,h[1]-3,h[1]+5,h[2]-1,h[2]+8,'wood',(4,3,3,2)); bar(b,cv,(0,h[1]-3,h[2]+8),(0,h[1]+5,h[2]+8),C('gold',3)); b.fy>.3 and bar(b,cv,(0,h[1]+5,h[2]),(0,h[1]+5,h[2]+7),C('gold',3))
def drawing(b,h,cv):
    """The render. In it there are trees, and balloons."""
    x,y=map(round,at(b,(0,h[1]+2,h[2]+6))); w=9 if abs(b.fx)<.9 else 4; cv.rect(x-w,y-7,2*w+1,14,C('gold',2)); cv.rect(x-w+1,y-6,2*w-1,12,C('blue',4) if b.fy>-.3 else C('wood',2))
    if b.fy<=-.3: return
    cv.rect(x-w+1,y+2,2*w-1,4,C('leaf',3)); cv.rect(x-2,y-4,4,9,WHITE4); cv.v_(x+2,y-4,9,C('white',2)); [cv.px(x-1,y-3+k*2,C('blue',2)) for k in range(3)]
    if w>4: cv.rect(x-7,y,3,3,C('leaf',2)); cv.rect(x+5,y+1,3,3,C('leaf',2)); cv.rect(x+5,y-5,2,2,C('pink',3)); cv.px(x-5,y-4,C('red',3))
def cazuela(b,h,cv):
    """The clay pot. Whatever hurts, it is in there."""
    x,y=map(round,at(b,h)); y+=3; cv.ell(x+.5,y-2.5,4.4,3.4,C('brick',2)); cv.ell(x-.4,y-3,2.8,2,C('brick',3)); cv.h_(x-4,y-5,10,C('brick',3)); cv.h_(x-3,y-6,8,C('brick',1)); cv.px(x-1,y-6,C('brick',0)); cv.px(x+2,y-6,C('white',4)); cv.px(x-5,y-4,C('brick',1)); cv.px(x+6,y-4,C('brick',1)); [cv.px(x-2+i*3,y-3,C('gold',3)) for i in range(2)]
HOLD=dict(cazuela=cazuela,cup=cup,laptop=laptop,sale=sale,placard=placard,crate=crate,drawing=drawing)
# --- who wears what --------------------------------------------------------------------------------
def d_foraneo(b,cv,x,y,s):
    if s in('N','NE'): X=x-(5 if s=='N' else 5); cv.rect(X,y-9,9,9,C('gold',2)); cv.rect(X+1,y-9,7,3,C('gold',3)); cv.rect(X+2,y-4,5,3,C('gold',1)); cv.v_(X+8,y-9,9,C('gold',0)); return
    if s=='E': cv.rect(x-7,y-9,4,9,C('gold',2)); cv.v_(x-7,y-9,9,C('gold',3)); cv.v_(x-2,y-9,6,C('gold',1)); cv.h_(x,y-3,5,T(1)); return
    c=x+(2 if s=='SE' else 0); cv.v_(c-3,y-9,7,C('gold',2)); cv.v_(c+3,y-9,7,C('gold',1)); cv.px(c-1,y-8,WHITE4); cv.px(c-1,y-7,WHITE4); cv.px(c+1,y-8,WHITE4); cv.px(c+1,y-6,WHITE4); cv.h_(c-3,y-4,7,T(1)); cv.px(c-4,y-3,T(1)); cv.px(c+4,y-3,T(1))
def d_asamblea(b,cv,x,y,s):
    if s in('N','NE'): cv.rect(x-3,y-8,6,5,C('leaf',1)); cv.rect(x-1,y-7,3,3,T(2)); return
    c=x+dict(S=0,SE=2,E=3)[s]; w=4 if s!='E' else 2; cv.rect(c-2,y-9,w,9,WHITE4); cv.v_(c-3,y-9,9,C('leaf',1)); s!='E' and cv.v_(c+2,y-9,9,C('leaf',1)); cv.rect(c-1,y-6,2,2,T(2)); s!='E' and cv.px(c-4,y-6,C('gold',3))
def d_godin(b,cv,x,y,s):
    """The knitted vest the office gave everybody in December."""
    cv.h_(x-5,y,9 if s!='E' else 8,C('wood',0))
    if s in('N','NE'): cv.rect(x-3,y-9,7,9,T(2)); cv.v_(x-3,y-9,9,T(3)); cv.v_(x+3,y-9,9,T(1)); cv.h_(x-3,y-1,7,T(1)); return
    c=x+dict(S=0,SE=1,E=2)[s]; w=dict(S=4,SE=4,E=3)[s]; cv.rect(c-w,y-8,2*w,8,T(2)); cv.v_(c-w,y-8,8,T(3)); cv.v_(c+w-1,y-8,8,T(1)); cv.h_(c-w,y-1,2*w,T(1)); c+=dict(S=0,SE=1,E=2)[s]
    for j in range(4): k=2-j//2; cv.h_(c-k,y-9+j,2*k,WHITE4)
    cv.rect(c-1,y-9,1+(s!='E'),5,INK); cv.px(c-1,y-9,C('road',2)); s!='E' and (cv.rect(c-4,y-4,2,2,WHITE4),)
def d_mirrey(b,cv,x,y,s):
    cv.h_(x-5,y,9 if s!='E' else 8,C('wood',2)); cv.rect(x-6,y-10,11 if s!='E' else 9,3,T(2)); cv.h_(x-6,y-10,11 if s!='E' else 9,T(3)); cv.h_(x-5,y-7,9 if s!='E' else 6,T(1))
    if s in('N','NE'): cv.rect(x-4,y-7,8,5,T(2)); cv.h_(x-4,y-2,8,T(1)); return
    c=x+dict(S=0,SE=2,E=3)[s]; cv.rect(c-1,y-8,2,2,T(3)); cv.rect(c-2,y-6,2,4,T(2)); s!='E' and cv.rect(c+1,y-6,2,3,T(1)); cv.px(c,y-5,C('gold',3))
def d_broker(b,cv,x,y,s):
    if s in('N','NE'): cv.v_(x-(s=='N'),y-3,4,C('ink',0)); return
    c=x+dict(S=0,SE=2,E=4)[s]; w=2 if s!='E' else 1
    for j in range(5): k=max(0,w-j//2); cv.h_(c-k,y-9+j,2*k+1,WHITE4)
    cv.rect(c-(s!='E'),y-9,1+(s!='E'),6,T(2)); cv.px(c,y-9,T(3)); cv.px(c,y-2,C('gold',3)); s!='E' and cv.h_(c+3,y-7,2,T(3))
def d_barista(b,cv,x,y,s):
    if s in('N','NE'): cv.line(x-4,y-9,x+2,y-3,T(2)); cv.line(x+3,y-9,x-3,y-3,T(2)); cv.h_(x-5,y-2,10,T(1)); cv.rect(x-1,y-2,2,3,T(2)); return
    c=x+dict(S=0,SE=2,E=3)[s]; w=dict(S=4,SE=4,E=2)[s]; cv.rect(c-w,y-7,2*w,9,T(2)); cv.v_(c-w,y-7,9,T(3)); cv.v_(c+w-1,y-7,9,T(1)); cv.h_(c-w,y+2,2*w,T(0)); cv.px(c-w,y-8,T(2)); cv.px(c+w-1,y-8,T(2)); cv.rect(c-w+2,y-3,w,2,T(1)); s!='E' and (cv.rect(c-1,y-6,2,2,WHITE4),)
def d_cocinera(b,cv,x,y,s):
    """Embroidered blouse, skirt to the ankle and the club's apron over all of it."""
    w=11 if s!='E' else 9; x0=x-6 if s!='E' else x-5
    for j in range(7): k=min(2,j//2); cv.rect(x0-k+(s=='E'),y-1+j,w+2*k-(s=='E'),1,C('jaca',2)); cv.px(x0-k+(s=='E'),y-1+j,C('jaca',3)); cv.rect(x0+w+k-2,y-1+j,2,1,C('jaca',1))
    cv.h_(x0-2+(s=='E'),y+4,w+4-(s=='E'),C('gold',3)); [cv.px(x0-1+i*3,y+4,C('pink',3)) for i in range(5)]
    if s in('N','NE'): cv.h_(x-5,y-1,10,T(2)); cv.rect(x-2,y-2,4,3,T(3)); cv.v_(x-2,y+1,4,T(2)); cv.v_(x+1,y+1,3,T(1)); return
    c=x+dict(S=0,SE=2,E=3)[s]; w=dict(S=4,SE=4,E=2)[s]; cv.h_(c-w,y-8,2*w,C('pink',2)); [cv.px(c-w+1+i*2,y-8,C(('leaf','gold')[i%2],3)) for i in range(w)]
    cv.rect(c-w,y-5,2*w,9,T(2)); cv.v_(c-w,y-5,9,T(3)); cv.v_(c+w-1,y-5,9,T(1)); cv.h_(c-w,y+3,2*w,WHITE4); cv.rect(c-w+2,y-1,w,2,T(1)); cv.px(c-1,y-3,WHITE4)
def d_bici(b,cv,x,y,s):
    if s in('N','NE'): cv.h_(x-5,y-5,10,WHITE4); return
    cv.h_(x-5,y-5,10 if s!='E' else 9,WHITE4); s!='E' and cv.v_(x+(2 if s=='SE' else 0),y-9,10,T(1))
def d_ella(b,cv,x,y,s):
    """Linen set, thin gold belt, one tiny bag that fits the charger."""
    w=9 if s!='E' else 8; cv.h_(x-5,y-2,w,C('gold',2)); cv.px(x+1,y-2,C('gold',4))
    if s in('N','NE'): cv.line(x-4,y-9,x+4,y-3,C('pink',2)); return
    c=x+dict(S=0,SE=2,E=3)[s]; cv.h_(c-2,y-9,4 if s!='E' else 2,C('skin',3)); cv.px(c-1,y-8,C('gold',3)); s!='E' and cv.px(c,y-8,C('gold',4)); cv.line(c+3,y-8,c-3,y-3,C('pink',2)); cv.rect(c-5,y-2,4,4,C('pink',3)); cv.h_(c-5,y-2,4,C('pink',4)); cv.px(c-4,y,C('gold',3))
def d_el(b,cv,x,y,s):
    """Holiday shirt, open one button more than the weather asked for."""
    F=[(-4,-8),(-3,-4),(3,-6),(4,-2),(0,-3)] if s in('N','NE') else [(-4,-8),(-4,-4),(4,-7),(4,-3)]
    for i,j in F: cv.px(x+i,y+j,C('pink',4)); cv.px(x+i+1,y+j,C('pink',3)); cv.px(x+i,y+j+1,C('pink',3))
    if s in('N','NE'): return
    c=x+dict(S=0,SE=2,E=3)[s]; w=dict(S=3,SE=3,E=2)[s]; cv.rect(c-1,y-9,w,9,WHITE4); cv.v_(c+w-2,y-8,8,C('white',3)); cv.h_(c-1,y-9,w,C('skin',3)); cv.px(c,y-7,C('gold',3)); cv.px(c-1,y-8,C('gold',2)); cv.h_(c-1,y-1,w,C('ink',1)); cv.px(c,y-1,C('gold',3))
sh=lambda r,a,b_,c,d:(C(r,a),C(r,b_),C(r,c),C(r,d))
WHO=dict(
 foraneo=dict(hair='wood',top=MESSY,shirt=sh('tela',3,2,1,0),arm='tela',long=1,leg=('blue',1),shoe=('white',4),dress=d_foraneo,tone=0),
 asambleista=dict(hair='dark',top=None,shirt=sh('leaf',3,2,1,0),arm='leaf',long=1,leg=('blue',2),shoe=('red',2),dress=d_asamblea,tone=0),
 godin=dict(hair='wood',top=PARTED,shirt=sh('white',4,4,3,2),arm='white',long=1,leg=('road',2),shoe=('wood',1),dress=d_godin,glasses=1,tone=0),
 mirrey=dict(hair='fair',top=QUIFF,shirt=sh('pink',4,3,2,1),arm='pink',long=1,leg=('white',4),shoe=('wood',3),dress=d_mirrey,shades=1,tone=0),
 broker=dict(hair='ink',top=SLICK,shirt=sh('road',3,2,1,0),arm='road',al=2,long=1,leg=('road',2),shoe=('wood',1),dress=d_broker,grin=1,tone=0),
 barista=dict(hair='wood',top=BEANIE,shirt=sh('ink',1,1,0,0),arm='ink',al=1,long=0,leg=('road',3),shoe=('wood',2),dress=d_barista,beard=1,glasses=1,tone=0),
 cocinera=dict(hair='wood',top=PARTED,braids=1,shirt=sh('white',4,4,3,2),arm='white',long=0,leg=('wood',2),shoe=('red',2),dress=d_cocinera,tone=0),
 ella=dict(hair='fair',top=BRIM,keys=dict(R=('pink',3),r=('pink',2),Q=('pink',4)),mane=1,shirt=sh('teal',4,3,2,1),arm='teal',al=3,long=0,leg=('teal',3),shoe=('white',4),dress=d_ella,tone=0),
 el=dict(hair='dark',top=PARTED,knot=1,shirt=sh('jaca',4,3,2,1),arm='jaca',al=3,long=0,leg=('white',4),shoe=('gold',2),dress=d_el,tone=0),
 bicitaxista=dict(hair='dark',top=STRAW,shirt=sh('tela',3,2,1,0),arm='tela',long=0,leg=('road',2),shoe=('white',4),dress=d_bici,tone=0))
def curls(cv,X,Y,side):
    cx,cy={'S':(6.5,6),'SE':(6,6),'E':(5.4,6),'NE':(7.4,6),'N':(6.5,6)}[side]
    def col(i,j):
        k=(i*5+j*9+(i*j)%4)%7; l=(1 if k<4 else 2 if k<6 else 0)+(1 if j<2 and i<cx+1 else 0)-(1 if i>cx+5 or j>10 else 0); return C(*HAIR['dark'][max(0,min(3,l+1))])
    open_={'S':lambda i,j:5<j and 2<=i<=11,'SE':lambda i,j:5<j and i>=4,'E':lambda i,j:5<j and i>=7,'NE':lambda i,j:6<j and i>=12,'N':lambda i,j:False}[side]
    for j in range(-3,15):
        for i in range(-3,17):
            d=((i-cx)/8.6)**2+((j-cy)/8.4)**2
            if d<1+.09*((i*3+j*5)%3-1) and not open_(i,j): cv.px(X+i,Y+j,col(i,j))
    for i in range(-2,16):
        if abs(i-cx)<8 and (side in('S','SE','E') or i<13): cv.px(X+i,Y+4,T(3 if i<cx else 2)); cv.px(X+i,Y+5,T(2 if i<cx+4 else 1))
    if side in('N','NE'): k=round(cx); cv.rect(X+k-1,Y+4,3,3,T(3)); cv.line(X+k-1,Y+7,X+k-3,Y+10,T(2),2); cv.line(X+k+1,Y+7,X+k+3,Y+10,T(1),2)
def mane(cv,X,Y,side,k,front=0):
    """Loose hair to the shoulder blades: behind the neck first, then what falls over the shoulders."""
    W=dict(S=(1,12,18),SE=(0,9,18),E=(0,6,19),NE=(1,11,19),N=(1,12,19))[side]
    if not front or side in('N','NE'):
        for j in range(6,W[2]):
            a,b=W[0]-(j>11),W[1]+(j>11)-(j>16)
            for i in range(a+(j>16),b+1):
                if side in('S','SE','E') and j>12 and dict(S=2,SE=3,E=4)[side]<i<dict(S=11,SE=20,E=20)[side]: continue   # behind the neck, not under the chin
                cv.px(X+i,Y+j,k['N'] if (i*3+j)%11==0 and j<14 else k['m'] if i in(a,b) or (i+j//3)%4==0 or j==W[2]-1 else k['n'])
        return
    for i,w in dict(S=((0,2),(12,2)),SE=((0,3),),E=((0,4),))[side]:
        for j in range(6,W[2]-1): [cv.px(X+i+q,Y+j,k['N'] if q==0 and 8<j<12 else k['m'] if q==w-1 else k['n']) for q in range(w)]
def draw_head(cv,X,Y,side,c,mood):
    k=dict(K); [k.__setitem__(q,C(*v)) for q,v in zip('mnNM',HAIR[c['hair']])]
    [k.__setitem__(q,C(*v)) for q,v in c.get('keys',{}).items()]
    base=FACE[side]; rows=['.'*len(base[0])]*6+base
    if c.get('mane') and side!='N' and side!='NE': mane(cv,X,Y,side,k)
    if c['top'] is None: curls(cv,X,Y,side)
    cv.art(X,Y,rows,k); 
    if c['top'] is None: curls(cv,X,Y,side)
    if c.get('beard'):
        B={'S':[(9,1,1),(9,12,1),(10,1,2),(10,11,2),(11,1,12),(12,1,12),(13,2,10),(14,3,8)],'SE':[(9,2,1),(10,2,2),(11,2,11),(12,2,11),(13,3,9),(14,4,6)],'E':[(9,4,2),(10,4,3),(11,3,10),(12,4,9),(13,4,9),(14,5,6)],'NE':[(10,12,1),(11,12,2),(12,11,3),(13,10,3)],'N':[]}[side]
        for j,i,n in B: cv.h_(X+i,Y+j,n,k['m']); [cv.px(X+q,Y+j,k['n']) for q in range(i,i+n) if (q+j*2)%4==0]
        if side in MOUTH: mx,my,mw=MOUTH[side]; cv.h_(X+mx+(side=='S'),Y+12,2,C('skin',1))
    if c.get('mane'): mane(cv,X,Y,side,k,1)
    if c['top']: r0,rs=c['top'][side]; cv.art(X,Y+r0,rs,k)
    if c.get('braids'):
        # a crown of braid with ribbon through it, two flowers, and what is left over the shoulders
        w0,w1={'S':(1,12),'SE':(1,12),'E':(1,12),'NE':(2,13),'N':(1,12)}[side]
        for i in range(w0+1,w1): h=1 if i in(w0+1,w0+2,w1-1,w1-2) else 0; cv.px(X+i,Y-1+h,k['m']); cv.px(X+i,Y+h,T(3 if i%3==0 else 2) if i%3!=1 else k['n']); cv.px(X+i,Y+1+h,k['m'] if i%3 else T(1))
        fx_={'S':10,'SE':3,'E':3,'NE':11,'N':3}[side]; cv.rect(X+fx_-1,Y-1,3,3,C('pink',3)); cv.px(X+fx_,Y,C('gold',4)); cv.px(X+fx_+2,Y+1,C('leaf',3)); cv.px(X+fx_-1,Y-1,C('pink',4))
        for i in {'S':(1,11),'SE':(3,),'E':(3,),'NE':(4,11),'N':(3,9)}[side]:
            for j in range(9 if side not in('N','NE') else 11,21): cv.rect(X+i-(j%3==0),Y+j,2+(j%3==0),1,k['n'] if j%3 else k['m']); cv.px(X+i+1,Y+j,k['m'])
            cv.rect(X+i-1,Y+19,3,2,T(3)); cv.px(X+i-1,Y+21,T(2)); cv.px(X+i+1,Y+21,T(1))
        if side in('S','SE','E'):
            for ex,ey in EYES[side]: cv.px(X+ex+(1 if side!='S' or ex>6 else 0)+(1 if side!='S' or ex>6 else -1),Y+ey-1,INK)
            mx,my,mw=MOUTH[side]
            if mood not in('shout','joy','ouch'): cv.h_(X+mx+(side!='E'),Y+12,2,C('red',2))
    if c.get('knot'):
        i=dict(S=7,SE=5,E=3,NE=6,N=7)[side]; cv.ell(X+i,Y-1,3.4,3,k['m']); cv.ell(X+i-.4,Y-1.4,2.3,2,k['n']); cv.px(X+i-1,Y-3,k['N']); cv.h_(X+i-2,Y+1,4,C('pink',3))
        if side in MOUTH: mx,my,mw=MOUTH[side]; cv.h_(X+mx-1,Y+11,mw+(side!='E')*2,k['n']); cv.h_(X+mx,Y+14,mw,k['n']); cv.px(X+mx+1,Y+14,k['m'])
    if c.get('mane') and side in MOUTH and mood not in('shout','joy','ouch'): mx,my,mw=MOUTH[side]; cv.h_(X+mx+1,Y+12,2,C('red',2)); cv.px(X+mx+1,Y+13,C('red',1))
    if mood=='kiss' and side in MOUTH: mx,my,mw=MOUTH[side]; cv.rect(X+mx+1,Y+12,2,2,C('red',2)); cv.px(X+mx+1,Y+12,C('red',3)); cv.h_(X+mx,Y+11,1,C('skin',2))
    if mood=='wink' and side in EYES and EYES[side]: ex,ey=EYES[side][-1]; cv.rect(X+ex,Y+ey,2,2,C('skin',3)); cv.h_(X+ex,Y+ey+1,2,INK)
    if not c.get('shades'): face(cv,X,Y,side,mood)
    elif side in MOUTH and mood in('shout','joy','ouch'): face(cv,X,Y,side,mood)
    if side in EYES and EYES[side]:
        E=EYES[side]
        if c.get('shades'):
            x0=X+E[0][0]-1-(side=='E'); x1=X+E[-1][0]+3-(side=='E')*0; cv.h_(x0-(side!='S')*3,Y+7,x1-x0+(side!='S')*3,C('gold',3))
            for ex,ey in E: cv.rect(X+ex-1,Y+ey,4 if side!='E' else 3,3,C('teal',1)); cv.h_(X+ex-1,Y+ey,2,C('teal',3)); cv.h_(X+ex-1,Y+ey+2,3,C('gold',2))
            if mood not in('shout','ouch','joy') and side!='E': mx,my,mw=MOUTH[side]; cv.h_(X+mx,Y+my-1,mw,C('skin',1)); cv.px(X+mx+mw,Y+my-2,C('skin',1))
        if c.get('glasses'):
            blink=mood in('blink','joy','ouch','zz')
            for n,(ex,ey) in enumerate(E):
                x=X+ex-(0 if side=='S' and n else 1); cv.h_(x,Y+ey-1,3,INK); cv.h_(x,Y+ey+2,3,C('wood',0)); cv.v_(x-1,Y+ey,2,INK); side!='E' and cv.v_(x+3,Y+ey,2,INK)
                if not blink: cv.rect(x,Y+ey,3,2,WHITE4); cv.v_(x+(0 if side=='S' and n else 2),Y+ey,2,INK)
            if side=='S': cv.h_(X+6,Y+8,2,INK)
            if side=='SE': cv.h_(X+2,Y+8,2,INK)
            if side=='E': cv.h_(X+5,Y+8,4,INK)
        if c.get('grin') and mood not in('shout','ouch','blink'): mx,my,mw=MOUTH[side]; cv.h_(X+mx,Y+my-1,mw+(side!='E'),WHITE4); cv.h_(X+mx,Y+my,mw,C('skin',1))
SKIN=('skin',3)
def person(who,side,b=None,**kw):
    c=WHO[who]; p={**BASE,**kw}; b=b or Body(side); p['cu']=p['cu'][side] if isinstance(p['cu'],dict) else p['cu']; z=-p['z']; root=(p['s'],p['f'],0); tw=p['twist']; T4=lambda v:(v[0]+root[0],v[1]+root[1],v[2]+z)
    def turn(v): return (v[0]*cos(tw)+v[1]*sin(tw),v[1]*cos(tw)-v[0]*sin(tw)+p['lean'],v[2])
    lr,ll=c['leg']; sr,sl=c['shoe']; up=len(IDX[lr])-1
    for nm,sg in(('fr',1),('fl',-1)):
        foot=p[nm]; hip=T4((2.4*sg,-p['sit'],8.5)); far=b.xy((sg,0,0))[2]<-.3
        def leg(cv,foot=foot,hip=hip,far=far):
            hx,hy,_=b.xy(hip); fx,fy,_=b.xy(foot); g=lambda d:C(lr,max(0,min(up,ll+d-far))); c0,cl,cd=g(-(ll==up)),g(1),g(-1-(ll==up)); q=1.2*(1+foot[2]*.25) if not p['ride'] else 3.5
            kx,ky=(hx+fx)/2+b.fx*q,(hy+fy-2)/2+(b.fy*q*.5 if p['ride'] else 0)
            tube(cv,hx,hy,kx,ky,4,c0,cl,cd); tube(cv,kx,ky,fx,fy-2,4 if not far else 3,c0,cl,cd)
            X,Y=round(fx),round(fy); a0,a1=C(sr,max(0,sl-far)),C(sr,max(0,sl-1-far)); so=C('white',2) if sr!='white' else C('road',3)
            if p['sit']: cv.rect(X-1,Y-4,4 if abs(b.fx)<.3 else 3,5,a0); cv.h_(X-1,Y-4,2,a1); cv.h_(X-1,Y,4,so) if abs(b.fx)<.3 else cv.v_(X-1+(3 if b.fx>.3 else 0),Y-4,5,so)
            elif abs(b.fx)<.3: cv.rect(X-2,Y-2,4,3 if b.fy>0 else 2,a0); cv.v_(X+1,Y-2,2,a1); cv.h_(X-2,Y+(1 if b.fy>0 else 0),4,so)
            else: cv.rect(X-2,Y-2,6,2,a0); cv.rect(X-2,Y-3,4,1,a0); cv.h_(X+1,Y-1,3,a1); cv.h_(X-2,Y,6,so)
        b.add(-20+b.xy((2.4*sg,foot[1]*.2,0))[2],leg)
    def torso(cv):
        rows,ox=BODY[side]; x,y,_=b.xy(T4((0,0,8))); lx=b.fx*p['lean']; n=len(rows); S4=dict(zip('Wwv',c['shirt'][:3])); S4['V']=c['shirt'][3]
        for j,r in enumerate(rows):
            k=(n-1-j)/(n-1); r=''.join(q if q in'.WwvV' else 'w' for q in r); r=r[:-2]+('v' if r[-2]!='.' else '.')+r[-1] if side!='E' else r
            cv.art(round(x+ox+lx*k),round(y+b.fy*p['lean']*.4*k)-n+j+1,[r],S4)
        c['dress'](b,cv,round(x+lx*.5),round(y),side)
    b.add(0,torso); hs=T4((p['head'][0],p['head'][1]+p['lean']*1.15,17+p['head'][2]))
    b.add(1,lambda cv:(lambda x,y:draw_head(cv,round(x)+OX[side],round(y)-13,side,c,p['face']))(*at(b,hs)))
    if p['item'] in('laptop','crate','drawing'): h=T4(turn((0,(p['L'][1]+p['R'][1])/2,(p['L'][2]+p['R'][2])/2))); b.add(4 if b.fy>-.3 else -6,lambda cv:inked(b,cv,lambda t:HOLD[p['item']](b,h,t)))
    ar,al=c['arm'],c.get('al',min(2,len(IDX[c['arm']])-2)); g=lambda d,m=len(IDX[ar])-1:C(ar,max(0,min(m,al+d)))
    if ar=='white': al=3
    for nm,sg in(('R',1),('L',-1)):
        s0=T4(turn((5*sg,0,15.5))); ha=T4(turn(p[nm])); d=b.xy(ha)[2]*.6+b.xy(s0)[2]*.4-b.xy(T4((0,p['lean'],0)))[2]
        if p['sit']: d+=4
        front=d>=-.6
        def arm(cv,s0=s0,ha=ha,sg=sg,front=front,nm=nm):
            m=lerp(s0,ha,.5); L=sum((a-q)**2 for a,q in zip(s0,ha))**.5; k=max(0,11.5-L)*.42; el=(m[0]+sg*(.8+k*.55),m[1]-k*.35,m[2]-k*.6); (x0,y0),(x1,y1),(x2,y2)=at(b,s0),at(b,el),at(b,ha); s=0 if front else 1
            if c['long']: tube(cv,x1,y1,x2,y2,3,g(-s),g(1-s),g(-1-s))
            else: tube(cv,x1,y1,x2,y2,3,C('skin',3-s),C('skin',4-s),C('skin',2-s))
            tube(cv,x0,y0,x1,y1,4 if front else 3,g(-s),g(1-s),g(-1-s))
            if nm=='R' and p['tool']: inked(b,cv,lambda t:TOOL[p['tool']](b,ha,turn0(p['cu'],tw),turn0(p['cw'],tw),t))
            X,Y=round(x2),round(y2)
            if nm=='L' and p['item'] in('sale','placard'): inked(b,cv,lambda t:HOLD[p['item']](b,ha,t))
            cv.rect(X-1,Y-1,3,3,C('skin',3-s)); cv.h_(X-1,Y-1,2,C('skin',4-s)); cv.px(X+1,Y+1,C('skin',2-s))
            if nm=='L' and p['item']=='cup': cup(b,(ha[0],ha[1],ha[2]+1),cv)
            if nm=='L' and p['item']=='cazuela': inked(b,cv,lambda t:cazuela(b,(ha[0],ha[1]+1,ha[2]+1),t))
            if nm=='L' and p['item']=='phone': phone(b,ha,0,0,cv)
        b.add((2+d*.01) if front else (-5+d*.01),arm)
    if p['more']: p['more'](b)
    b.flush(); b.cv.outline(); p['fx'] and p['fx'](b); return b.cv
BASE=dict(z=0,f=0,s=0,lean=0,twist=0,R=(7,2,8.5),L=(-7,2,8.5),fr=(3,0,0),fl=(-3,0,0),head=(0,0,0),face='',tool=None,item=None,cu=(0,.6,-.8),cw=(0,.8,.6),fx=None,sit=0,ride=0,more=None)
# --- how each one stands, walks and works ---------------------------------------------------------------
AIM=dict(S=(.85,.3,.6),SE=(-.9,.6,.85),E=(0,.8,.62),NE=(.3,.75,.6),N=(.5,.6,.6)); HIGH={k:(v[0]*.7,v[1]*.7,1) if k!="SE" else (-1,.6,1) for k,v in AIM.items()}      # past the face, never in front of it
STAND=dict(ella=dict(tool='stick',R=(8,5,14),cu=AIM),el=dict(tool='stick',R=(8,5,14),cu=AIM),foraneo=dict(),asambleista=dict(tool='mega',R=(8,3,11),cu=(.45,.1,.9)),godin=dict(item='laptop',R=(4,7,10),L=(-4,7,10)),mirrey=dict(item='phone',L=(-5,8,14),R=(8,-1,9)),broker=dict(item='sale',L=(-11,0,11),tool='keys',R=(8,2,11),cu=(0,.1,-1)),barista=dict(item='cup',L=(-6,7,11),tool='pitcher',R=(8,2,9),cu=(0,0,1)),cocinera=dict(item='cazuela',L=(-7,6,9.5),tool='ladle',R=(8.5,2,11),cu=(.45,.25,1)))
KEEP={'ella':('R',),'el':('R',),'godin':('R','L'),'mirrey':('L',),'barista':('L',),'cocinera':('L',),'broker':('L',)}
bz=[0,0,1,1,1,1,0,0]
def up(v,d): return (v[0],v[1],v[2]+d)
def loop_idle(w):
    st={**BASE,**STAND[w]}; o=[]
    for i in range(8):
        d=-(i in(3,4)); k=dict(STAND[w],z=bz[i],head=(0,0,-(i==3)),face='blink' if i==6 else '',R=up(st['R'],d),L=up(st['L'],d))
        if w=='godin': k['R']=up(st['R'],[0,1,0,1,0,1,0,0][i]+1); k['L']=up(st['L'],[1,0,1,0,1,0,0,0][i]+1); k['tool']=None
        o.append((k,[200,160,160,260,240,160,90,160][i]))
    return o
def loop_walk(w,ms=85,**more):
    st={**BASE,**STAND.get(w,{}),**more}; o=[]
    for i in range(8):
        sw=[-4,-3,0,3,4,3,0,-3][i]; k=dict(STAND.get(w,{}),**more); k.update(steps(i)); k.update(twist=sw*.035,head=(0,0,-(i%4==1)),lean=1)
        for n,sg in(('R',1),('L',-1)):
            if n in more or n in KEEP.get(w,()): k[n]=up(st[n],-(i%4==1))
            else: k[n]=(7.5*sg,1+sg*sw*.9,8.5+abs(sw)*.3)
        if w=='broker': k['L']=(-11,0,12+(i%4==1)); k['R']=up(k['R'],2)
        o.append((k,ms))
    return o
def ouch(w):
    s=STAND[w]; return [(dict(s,z=1,f=-3,lean=-3,face='ouch',R=(11,-3,14),L=(-10,1,15),cu=(.9,-.4,.4),fr=(3,1,0),fl=(-3,-1,0),item=None,fx=lambda b:spark(b,(0,8,14),3,('white',4))),70),(dict(s,z=2,f=-4,lean=-3,face='ouch',item=None,R=(11,-2,12),L=(-9,2,13),fr=(3,1,0),fl=(-3,-1,0)),90),(dict(s,z=1,f=-2,lean=-1,face='ouch'),110),(dict(s,z=0),90)]
def fall(w):
    sit=dict(sit=1,fr=(4.5,8,0),fl=(-4.5,8,0),R=(8,0,7),L=(-8,0,7)); o=[(dict(STAND[w],item=None,z=1,f=-3,lean=-3,face='ouch',R=(10,-2,15),L=(-10,1,17),cu=(.6,-.2,.8)),90),(dict(z=0,f=-4,lean=-2,face='ouch',R=(10,2,18),L=(-10,2,18)),90),(dict(z=2,f=-4,lean=1,face='ouch',R=(9,-1,16),L=(-9,-1,16),fr=(4,3,0),fl=(-4,2,0)),90),(dict(sit,z=5,f=-5,lean=-1,face='ouch'),80),(dict(sit,z=7,f=-5,lean=-1,face='zz',fx=lambda b:dust(b,0,(0,-5,0))),80),(dict(sit,z=6,f=-5,face='zz',fx=lambda b:dust(b,2,(0,-5,0))),80),(dict(sit,z=8,f=-5,face='blink',head=(0,0,-1),fx=lambda b:dust(b,3,(0,-5,0))),130)]
    for i in range(6):
        def st(b,i=i):
            for k in range(3): a=i*pi/9+k*2*pi/3; q=(cos(a)*11,-5+sin(a)*11,31); dot(b,q,C('gold',4),2,2); dot(b,up(q,-1),C('gold',2),2,1)
        o.append((dict(sit,z=7,f=-5,face='zz',fx=st),130))
    return o
def fiesta(w):
    o=[]
    for i in range(8):
        t=i/8; h=max(0,sin(t*2*pi))*7; k=dict(STAND[w],item=None if w!='broker' else 'sale',z=-h+(2 if i in(4,5) else 0),face='joy',R=(10,0,23 if i<5 else 20),L=(-8,3,22 if i<5 else 19),cu=(.3,.1,.9),fr=(3.5,0,h),fl=(-3.5,0,h*.8)); 
        k['fx']=lambda b,i=i:[dot(b,(cos(q*2.4)*13,sin(q*2.4)*13,34-((i*4+q*7)%34)),C(['pink','gold','teal','club','red'][q%5],3),2,1+(i+q)%2) for q in range(12)]; o.append((k,80))
    return o
def hail(w):
    s=STAND[w]; two=w in('godin',); a=dict(s) if not two else dict(s,R=(7,2,9)); r=(11,0,21); q=dict(a,R=r,cu=(0,.2,1)); return [(dict(a,z=1),90),(dict(q,z=-1,head=(0,0,1)),110),(dict(q,z=0,face='joy',fx=lambda b:spark(b,(12,0,31),2)),360),(dict(a,z=1),100)]
def rings(k,o=(0,20,18)):
    """Volume, drawn as what it is."""
    def f(b):
        for n in range(2):
            m=(k+n*2)%4; q=(o[0],o[1]+m*4.5,o[2]+m*.6); r=4+m*1.7
            for j in range(40):
                a=j*pi/20
                if (j+m)%5==4: continue
                dot(b,(q[0]+cos(a)*r,q[1],q[2]+sin(a)*r),C('gold',4 if m<2 else 3),2 if m<2 else 1,1)
    return f
SH=dict(tool='mega',R=(2,8,17),cu=(0,1,.12),L=(-9,-1,11))
def a_asambleista():
    return dict(chop=(300,[(dict(SH,z=1,f=-1,lean=-2,R=(4,5,14),cu=(0,.7,.5)),120),(dict(SH,z=2,f=-1,lean=-3,face='mad'),180)]+[(dict(SH,z=1,f=1,lean=2,face='shout',fr=(3,-3,0),fl=(-3,4,0),L=(-10,0,16-(k%2)*2),fx=rings(k)),70) for k in range(5)]+[(dict(STAND['asambleista'],z=1),120)]),
     serve=[(dict(sit=1,z=7,fr=(5,6,0),fl=(-5,6,0),item='placard',L=(-8,3,15+(k in(1,2))),R=(3,7,17) if k<4 else (8,3,9),tool='mega',cu=(0,1,.15) if k<4 else (.5,.1,.9),face='shout' if k in(0,1,2) else '',head=(0,0,k%2),fx=rings(k,(3,18,11)) if k<4 else None),190) for k in range(6)],
     flourish=[(dict(STAND['asambleista'],z=(k%2),L=(-7,2,22 if k%2 else 18),face='shout' if k%2 else ''),190) for k in range(6)])
def a_godin():
    g=lambda R,cu,**k:dict(tool='plane',R=R,cu=cu,L=(-6,4,10),**k); st=STAND['godin']
    def wake(b): [dot(b,(3,12+k*2,18+k*.15),WHITE4 if k%2 else C('white',3),2,1) for k in range(3,9)]
    return dict(chop=(330,[(g((5,6,13),(0,1,.1),z=1),110),(g((8,-3,19),(0,1,.35),z=2,lean=-2,f=-1,twist=.35),90),(g((8,-5,20),(0,1,.4),z=2,lean=-3,f=-1,twist=.45,face='mad'),130),(dict(R=(3,12,18),L=(-8,-2,10),z=0,lean=3,f=1,twist=-.4,face='shout',fr=(3,-3,0),fl=(-3,4,0),fx=wake),80),(dict(R=(1,12,14),L=(-8,-2,10),z=1,lean=3,f=1,twist=-.4,fr=(3,-3,0),fl=(-3,4,0)),150),(dict(st,z=1),120)]),
     serve=[(dict(st,z=k%2,L=(-5,8,14),R=(9,6,17+(k%2)*2) if k<4 else (4,8,14),face='shout' if k%2 else '',item='laptop'),170) for k in range(6)],
     flourish=[(dict(z=0,R=(8,2,9),L=(-6,7,11),item='cup'),240),(dict(z=0,R=(3,8,19),L=(-6,7,11),item='cup',face='blink'),260),(dict(z=0,R=(3,8,20),L=(-6,7,11),item='cup',fx=lambda b:spark(b,(3,8,21),1)),300),(dict(z=1,R=(8,1,9),L=(-2,8,17),item='cup',head=(0,-1,0),face='blink'),620),(dict(z=0,R=(8,1,9),L=(-6,7,11),item='cup',face='joy'),340)])
def a_mirrey():
    st=dict(STAND['mirrey']); sw=dict(tool='card',L=(-8,-1,11),item=None); h0,h1=(-5,8,15),(11,5,15); u0,u1=(-.9,.5,.1),(.8,.7,.1)
    return dict(chop=(300,[(dict(sw,R=(7,1,10),cu=(0,.5,.8),cw=(1,0,0),z=1),90),(dict(sw,R=(2,7,15),cu=(-.7,.6,.2),cw=(0,0,1),z=1,twist=.3),90),(dict(sw,R=h0,cu=u0,cw=(0,0,1),z=2,twist=.5,lean=-1),120),(dict(sw,R=lerp(h0,h1,.7),cu=slerp(u0,u1,.7),cw=(0,0,1),z=1,f=1,lean=2,twist=-.2,face='shout',fr=(3,4,0),fl=(-3,-3,0),fx=lambda b:smear(b,h0,h1,u0,u1,0,.7,(4,11))),60),(dict(sw,R=h1,cu=u1,cw=(0,0,1),z=1,f=1,lean=2,twist=-.4,face='joy',fr=(3,4,0),fl=(-3,-3,0),fx=lambda b:(smear(b,h0,h1,u0,u1,.45,1,(6,11)),spark(b,(12,11,17),3))),110),(dict(sw,R=(10,5,17),cu=(.2,.2,1),cw=(1,0,0),z=0,face='joy'),190),(dict(st,z=1),110)]),
     serve=[(dict(tool='card',R=(12,0,20+(k%2)),cu=(.1,0,1),cw=(1,0,0),L=(-4,7,16),item='phone',z=k%2,face='shout' if k%3==0 else 'joy' if k==4 else '',fx=(lambda b,k=k:spark(b,(13,0,30),k%3))),180) for k in range(6)],
     flourish=[(dict(L=(-6,9,20),R=(8,-1,9),item='phone',z=0),260),(dict(L=(-7,9,22),R=(6,3,24),item='phone',z=0,head=(0,0,1)),300),(dict(L=(-7,9,22),R=(4,3,25),item='phone',z=0,head=(0,0,1),face='joy',fx=lambda b:spark(b,(-7,10,30),4,('white',4))),130),(dict(L=(-7,9,22),R=(4,3,25),item='phone',z=0,head=(0,0,1),face='joy'),420),(dict(st,z=0),260)])
def a_broker():
    st=STAND['broker']; q=dict(item='sale',L=(-11,0,11),tool='papers')
    def fly(b): [dot(b,(3+sin(k)*2,12+k*2,17-k*.2),WHITE4 if k%2 else C('white',2),2,2) for k in range(2,8)]
    return dict(chop=(420,[(dict(q,R=(5,7,12),cu=(0,.6,.6),z=1),150),(dict(q,R=(9,-3,18),cu=(0,-.2,1),z=2,lean=-2,twist=.4),130),(dict(q,R=(9,-5,19),cu=(0,-.4,1),z=2,lean=-3,twist=.5,face='mad'),140),(dict(item='sale',L=(-11,0,11),R=(3,12,17),z=0,lean=3,f=1,twist=-.35,face='shout',fr=(3,-3,0),fl=(-3,4,0),fx=fly),90),(dict(item='sale',L=(-11,0,11),R=(2,12,14),z=1,lean=2,f=1,twist=-.3,face='',fr=(3,-3,0),fl=(-3,4,0)),190),(dict(st,z=1),140)]),
     serve=[(dict(item='drawing',R=(7,8,12+(k in(1,2))),L=(-7,8,12+(k in(1,2))),z=k%2,head=(0,0,k%2),face='joy' if k in(2,3) else 'blink' if k==5 else ''),220) for k in range(6)],
     flourish=[(dict(st,R=(8,6,15),cu=(sin(k*1.57),0,cos(k*1.57)),z=0,face='joy' if k>3 else ''),110) for k in range(8)]+[(dict(st,z=1),160)])
def a_barista():
    st=STAND['barista']
    def pour(k):
        def f(b): [dot(b,(5-j*.25,8+j*.06,23-j*.6),WHITE4 if (j+k)%3 else C('white',3),2,2) for j in range(18)]
        return f
    def plus(k):
        def f(b):
            for n,q in enumerate((-7,3,9)):
                x,y=map(round,at(b,(q,12,18+k*3+n*2))); cv=b.cv; cv.h_(x-1,y,3,C('leaf',4)); cv.v_(x,y-1,3,C('leaf',4)); cv.px(x,y,WHITE4)
        return f
    P_=dict(item='cup',tool='pitcher',cu=(0,1,0))
    return dict(chop=(480,[(dict(P_,R=(8,5,15),L=(-1,9,11),z=1),130),(dict(P_,R=(8,7,23),L=(0,9,10),z=0,head=(0,0,1),fx=pour(0)),110),(dict(P_,R=(8,7,25),L=(0,9,10),z=0,head=(0,0,1),fx=pour(1)),120),(dict(P_,R=(8,7,23),L=(0,9,10),z=0,face='blink',fx=pour(2)),120)]+[(dict(st,L=(-2,12,13),z=1,f=1,lean=2,face='joy',fl=(-3,3,0),fx=plus(k)),110) for k in range(4)]+[(dict(st,z=0),140)]),
     flourish=[(dict(st,z=0,L=(-3,8,15)),220),(dict(st,z=0,L=(-1,8,18),head=(0,-1,0),face='blink'),520),(dict(st,z=0,L=(-6,7,12),face='joy',fx=lambda b:spark(b,(-6,8,24),1)),420)])
def a_cocinera():
    """Fills the ladle, throws it, and whoever it lands on feels better. Asking for the recipe is an insult."""
    st=STAND['cocinera']; q=dict(item='cazuela',tool='ladle')
    def steam(k): return lambda b:[dot(b,(-7+sin(k+j)*1.5,9,20+j*3+(k%2)),WHITE4 if j%2 else C('white',3),2,1) for j in range(3)]
    def mole(k):
        def f(b): [dot(b,(3-j*.3,12+k*5+j*2,20+4*sin((k*5+j*2)*.17)-k*1.5),C('brick',(1,2,3)[j%3]),2,2) for j in range(5)]
        return f
    def plus(k):
        def f(b):
            for n,v in enumerate((-8,1,9)): x,y=map(round,at(b,(v,13,17+k*4+n*2))); cv=b.cv; cv.h_(x-1,y,3,C('leaf',4)); cv.v_(x,y-1,3,C('leaf',4)); cv.px(x,y,WHITE4)
        return f
    return dict(chop=(470,[(dict(q,L=(-4,8,11),R=(1,9,21),cu=(-.5,.1,-1),z=1,fx=steam(0)),130),(dict(q,L=(-4,8,11),R=(-1,9,19),cu=(-.4,.1,-1),z=2,head=(0,1,-1),fx=steam(1)),130),(dict(q,L=(-6,6,10),R=(9,-3,20),cu=(.1,-.6,1),z=1,lean=-2,twist=.35),130),(dict(q,L=(-6,5,10),R=(4,11,18),cu=(0,1,.35),z=0,lean=3,f=1,twist=-.3,face='shout',fr=(3,-3,0),fl=(-3,4,0),fx=mole(0)),80),(dict(q,L=(-6,5,10),R=(3,12,16),cu=(0,1,.1),z=0,lean=3,f=1,twist=-.3,face='joy',fr=(3,-3,0),fl=(-3,4,0),fx=mole(1)),90)]+[(dict(st,z=k%2,face='joy',fx=plus(k)),110) for k in range(3)]+[(dict(st,z=0),130)]),
     flourish=[(dict(q,L=(-4,8,12),R=(2,9,21),cu=(-.5,.1,-1),fx=steam(k)),170) for k in range(4)]+[(dict(q,L=(-6,6,11),R=(4,8,18),cu=(-.2,.3,1),head=(0,1,0),face='blink'),460),(dict(st,face='joy',z=0,fx=lambda b:spark(b,(4,8,30),2)),420)])
def a_foraneo():
    h=dict(tool='hammer',L=(-7,4,10)); a,b_=(8,-1,21),(4,10,7); u0,u1=(0,-.4,1),(0,.9,-.35)
    return dict(work=[(dict(h,R=(7,4,14),cu=(0,.4,.9),cw=(0,1,-.4),z=1),110),(dict(h,R=a,cu=u0,cw=(0,1,.3),z=0,lean=-2),170),(dict(h,R=b_,cu=u1,cw=(0,-.3,-1),z=2,lean=3,f=1,face='mad',fx=lambda b:(smear(b,a,b_,u0,u1,.35,1,(5,10)),spark(b,(4,17,4),2))),80),(dict(h,R=b_,cu=u1,cw=(0,-.3,-1),z=2,lean=3,f=1,fx=lambda b:bits(b,3,(4,17,3),4,6,('wood','stone','gold'))),90),(dict(h,R=(5,8,11),cu=(0,.8,.4),cw=(0,.4,-.8),z=1,lean=1,fx=lambda b:bits(b,6,(4,17,3),4,6,('wood','stone','gold'))),110)],
     carry=loop_walk('foraneo',75,item='crate',R=(5,6,10),L=(-5,6,10)),
     flourish=[(dict(item='phone',L=(-4,8,14),z=0),320),(dict(item='phone',L=(-4,8,15),z=0,face='joy',head=(0,1,0)),420),(dict(item='phone',L=(-4,8,15),z=0,face='ouch'),300),(dict(item='phone',L=(-5,7,12),z=2,lean=1,head=(0,1,-1),face='blink'),620),(dict(z=0),200)])
# --- the influencers: her and him ------------------------------------------------------------------------
def flash(h,u,r):
    def f(b):
        o=along(h,norm(u[b.side] if isinstance(u,dict) else u),15); x,y=map(round,at(b,o)); cv=b.cv
        for k in range(8): a=k*pi/4+.2; cv.line(x+cos(a)*r,y+sin(a)*r,x+cos(a)*(r+3+k%2*2),y+sin(a)*(r+3+k%2*2),C('lamp',1))
        if r<8: cv.ell(x+.5,y+.5,3.5,3.5,C('lamp',1))
    return f
def looks(*poses):
    """Wait for it, wait for it: hold still, flash, breathe out."""
    o=[]
    for q in poses:
        q=dict(q); ms=q.pop('ms',420); q.setdefault('tool','stick'); z=q.get('z',0); up_=dict(q,z=z+1,face='')
        o+=[(up_,100),(q,ms),(dict(q,tool='snap',fx=flash(q['R'],q['cu'],6)),70),(dict(q,tool='snap',fx=flash(q['R'],q['cu'],10)),80),(q,220)]
    return o
def likes(k):
    def f(b):
        for q in range(3): x,y=map(round,at(b,(6+q*5-(k+q)%2,6,24+(k*4+q*5)%14))); b.cv.art(x-2,y-2,['PP.PP','PPPPP','.PPP.','..P..'],{'P':C('pink',3)})
    return f
def record(w):
    q=dict(tool='filming',R=(3,9,17),L=(-3,9,17)); return [(dict(q,z=k%2,head=((k//2)%2,1,0),face='joy' if k in(4,5) else ''),150) for k in range(8)]
def scroll(w):
    q=dict(item='phone',L=(-3,8,14),R=(8,-1,9),fl=(-4,1,0)); return [(dict(q,head=(0,1,-1)),420),(dict(q,R=(1,8,16),head=(0,1,-1)),160),(dict(q,R=(1,8,13),head=(0,1,-1)),160),(dict(q,R=(1,8,16),head=(0,1,-1)),160),(dict(q,head=(0,1,-1),face='ouch'),520),(dict(q,R=(1,8,14),head=(0,1,-1)),300)]+[(dict(q,face='joy',z=k%2,fx=likes(k)),150) for k in range(5)]
def a_ella():
    up1=dict(R=(8,7,19),cu=AIM); hip=dict(L=(-8,0,8.5),fr=(4,-1,0),fl=(-5,3,0),s=2,lean=-1,head=(-1.5,0,0)); behind=dict(L=(-7,-3,23),fr=(2,1,0),fl=(-6,2,0),s=1,twist=-.3,head=(1.5,0,0)); kick=dict(L=(-9,-2,19),fl=(-3,-7,6),fr=(1,0,0),lean=1,twist=.25,head=(-1,1,0)); low=dict(R=(8,6,21),cu=HIGH,L=(-4,6,19),z=4,fr=(5,-2,0),fl=(-4,5,0),head=(-1,1,0))
    return dict(pose=looks(dict(up1,**hip,face='kiss'),dict(up1,**behind,face='wink'),dict(up1,**kick,face='joy'),dict(low,face='kiss',ms=520)),film=record('ella'),check=scroll('ella'))
def a_el():
    up1=dict(R=(8,7,19),cu=AIM); sweep=dict(L=(-6,1,25),fr=(4,1,0),fl=(-5,-1,0),s=-1,lean=-2,twist=.25,head=(-1,0,0)); chin=dict(L=(-2,6,17),fr=(3,-2,0),fl=(-4,4,0),head=(1,1,0),twist=-.25); flex=dict(L=(-11,1,21),fr=(5,0,0),fl=(-5,0,0),head=(-1,0,1)); lunge=dict(R=(9,6,21),cu=HIGH,L=(-9,-1,9),z=3,fr=(4,-6,0),fl=(-3,8,0),lean=2)
    return dict(pose=looks(dict(up1,**chin,face='wink'),dict(up1,**sweep,face='blink'),dict(up1,**flex,face='kiss'),dict(lunge,face='joy',ms=520)),film=record('el'),check=scroll('el'))
# --- the bicitaxi ---------------------------------------------------------------------------------------
def wheel(b,cv,s,f,r,k):
    x,y=at(b,(s,f,r)); n=60
    for i in range(6): a=k+i*pi/3; bar(b,cv,(s,f,r),(s,f+cos(a)*(r-1),r+sin(a)*(r-1)),C('white',1))
    for i in range(n): a=i*2*pi/n; q=(s,f+cos(a)*r,r+sin(a)*r); X,Y=map(round,at(b,q)); cv.px(X,Y,INK); cv.px(X+1,Y,C('road',0)); q=(s,f+cos(a)*(r-1.3),r+sin(a)*(r-1.3)); X,Y=map(round,at(b,q)); cv.px(X,Y,C('white',3) if a>pi else C('white',2))
    dot(b,(s,f,r),C('gold',3),2,2)
def trike(side,k=0,load=0,bump=0,bell=0,riders=True,**kw):
    b=Body(side,132,112,66,84); out=b.cv; j=round(bump); L=[]
    def sub(fn):
        t=Cv(out.w,out.h,out.ox,out.oy); fn(t); t.outline(INK,sel=False); return t
    dep=lambda s,f:b.xy((s,f,0))[2]
    for s in(-9,9): L.append((dep(s,-13),lambda t,s=s:wheel(b,t,s,-13,6,k)))
    def body(t):
        cube(b,t,-7.5,7.5,-20,-6,5+j,8+j,'white',(4,4,3,2)); cube(b,t,-7.5,7.5,-20,-17,8+j,17+j,'tela',(3,3,2,1)); cube(b,t,-7,7,-17,-9,8+j,11+j,'gold',(3,3,2,1))
        if load: cube(b,t,-5,5,-16,-8,11+j,18+j,'wood',(4,3,3,2)); bar(b,t,(0,-16,18+j),(0,-8,18+j),C('gold',3))
    L.append((dep(0,-13)-(.1 if b.fy>=0 else -.1),body))
    def roof(t):
        for s,f in((-7,-20),(7,-20),(-7,-6),(7,-6)): bar(b,t,(s,f,8+j),(s,f,30+j),C('white',2 if dep(s,f)<dep(0,-13) else 3))
        cube(b,t,-9,9,-22,-4,29+j,32+j,'tela',(3,3,2,1))
        for f in(-19,-13,-7): bar(b,t,(-9,f,32+j),(9,f,32+j),WHITE4)
        for s0,f0,s1,f1 in((-9,-4,9,-4),(9,-22,9,-4),(-9,-22,-9,-4),(-9,-22,9,-22)):
            if dep((s0+s1)/2,(f0+f1)/2+0)-dep(0,-13)>.5:
                for i in range(0,19,1): q=i/18; X,Y=map(round,at(b,(s0+(s1-s0)*q,f0+(f1-f0)*q,29+j))); t.px(X,Y+1,WHITE4 if (i//3)%2 else T(1)); (i//3)%2 and t.px(X,Y+2,C('white',2))
    L.append((dep(0,-13)+(6 if b.fy>=0 else 14),roof))
    def front(t):
        wheel(b,t,0,15,6,k); bar(b,t,(0,-6,6+j),(0,6,8+j),T(2),2); bar(b,t,(0,6,8+j),(0,13,15+j),T(2),2); bar(b,t,(0,15,6),(0,12,17+j),C('white',2),2); bar(b,t,(-6,11,17+j),(6,11,17+j),C('road',2),2); bar(b,t,(0,2,7),(0,1,13+j),C('road',2),2)
        dot(b,(-3,12,19+j),C('gold',4 if bell else 3),2,2)
    L.append((dep(0,11) if b.fy>0 else dep(0,11)-3,front))
    def rider(t):
        a=k; R=dict(ride=1,z=-5-j,fr=(3.4,5+cos(a)*3,3.5+sin(a)*3),fl=(-3.4,5-cos(a)*3,3.5-sin(a)*3),R=(5,10,12.5),L=(-5,10,12.5),lean=2); R.update(kw); fx=R.pop('fx',None)
        b2=Body(side,132,112,66,84); t.blit(person('bicitaxista',side,b2,**R))
    if riders: L.append((dep(0,2)+(.5 if b.fy<=0 else -.2),rider))
    for d,fn in sorted(L,key=lambda q:q[0]): out.blit(sub(fn))
    if kw.get('fx'): kw['fx'](b)
    return out
def a_bici():
    ride=lambda n,ms,**q:[(dict(q,k=-i*2*pi/n/1.0*1,bump=(i%4==1)*1),ms) for i in range(n)]
    I=[(dict(k=0,bump=0,z=-5-bz[i]*-1 if 0 else -5+bz[i]*.6,fr=(3.4,3,0) ,fl=(-3.4,6,5),R=(5,10,12.5),L=(-5,10,12.5),face='blink' if i==6 else '',head=(0,0,-(i==3))),[200,160,160,260,240,160,90,160][i]) for i in range(8)]
    still=dict(fr=(3.4,3,0),fl=(-3.4,6,5)); ring=lambda k:(lambda b:[dot(b,(-3+cos(a)*(3+k*2),12,20+sin(a)*(3+k*2)),C('gold',4),1,1) for a in[q*.45 for q in range(14)]])
    return dict(idle=I,walk=ride(8,70),carry=ride(8,85,load=1),steal=[(dict(still,k=0,load=i%2,R=(8,-6+i*2,15),face='joy',fx=(lambda b,i=i:bits(b,2+i,(0,-10,18),2,5,('wood','gold'))) if i<3 else None),110) for i in range(4)],
     salute=[(dict(still,z=-5),90),(dict(still,R=(7,4,21),z=-6,bell=1,fx=ring(0)),120),(dict(still,R=(7,4,22),face='joy',bell=1,fx=ring(1)),340),(dict(still),100)],
     flourish=[(dict(still,bell=1,fx=ring(k%2),L=(-4,10,16+k%2),face='joy' if k>1 else ''),150) for k in range(6)],
     hurt=[(dict(still,k=.3,lean=-3,face='ouch',R=(9,-1,18),bump=1,fx=lambda b:spark(b,(0,12,22),3,('white',4))),80),(dict(still,k=.6,lean=-2,face='ouch',R=(9,2,17)),100),(dict(still,lean=0),110)],
     party=[(dict(k=-i*.8,bump=i%2,R=(8,2,23),L=(-8,2,23) if i%4<2 else (-5,10,15),face='joy',fx=lambda b,i=i:[dot(b,(cos(q*2.4)*17,sin(q*2.4)*17,38-((i*4+q*7)%38)),C(['pink','gold','teal','club','red'][q%5],3),2,1+(i+q)%2) for q in range(14)]),90) for i in range(8)],
     defeat=[(dict(still,lean=-3,face='ouch',R=(10,0,20),L=(-10,0,20),k=.3,bump=1),100),(dict(still,lean=-3,face='ouch',R=(10,0,22),L=(-10,0,22),k=.6,bump=2),90),(dict(still,lean=4,face='ouch',z=-3,bump=-2,R=(7,9,12),L=(-7,9,12),fx=lambda b:dust(b,0,(0,-10,0))),100),(dict(still,lean=5,face='zz',z=-2,bump=-3,R=(6,10,11),L=(-6,10,11),head=(0,2,-3),fx=lambda b:dust(b,2,(0,-10,0))),130)]+[(dict(still,lean=5,face='zz',z=-2,bump=-3,R=(6,10,11),L=(-6,10,11),head=(0,2,-3),fx=lambda b,i=i:[dot(b,(cos(i*pi/9+q*2.09)*9,8+sin(i*pi/9+q*2.09)*9,34),C('gold',4),2,2) for q in range(3)]),130) for i in range(6)])
def acts(w):
    if w=='bicitaxista': return a_bici(),0
    d=globals()['a_'+w](); hit=0
    if w in STREET: return {'idle':loop_idle(w),'walk':loop_walk(w),**d},0
    if 'chop' in d: hit,d['chop']=d['chop']
    return dict(dict(idle=loop_idle(w),walk=loop_walk(w),salute=hail(w),hurt=ouch(w),defeat=fall(w),party=fiesta(w)),**d),hit
def frames(w,act,side):
    f=trike if w=='bicitaxista' else (lambda sd_,**k:person(w,sd_,**k)); return [(f(side,**k),ms) for k,ms in acts(w)[0][act]]
STREET=('ella','el')               # they only pass by: no trade, no fight, no club
CREW=[w for w in WHO if w not in STREET]
def shot(what,side,k):
    """What flies: a paper plane with a deadline, or a notice nobody asked for."""
    b=Body(side); o=(0,0,18)
    if what=='avion': inked(b,b.cv,lambda t:plane(b,o,(0,1,.05*(k%2)),0,t)); [dot(b,(0,-6-q*2,18),C('white',3),1,1) for q in range(k%2,3)]
    else:
        a=k*pi/2+.4; u=(0,cos(a),sin(a)); v=(1,0,0); q=lambda i,j:tuple(o[n]+u[n]*i+v[n]*j for n in range(3))
        inked(b,b.cv,lambda t:(face3(b,t,[q(-4,-3),q(4,-3),q(4,3),q(-4,3)],WHITE4),bar(b,t,q(-2,-2),q(-2,2),C('road',3)),bar(b,t,q(0,-2),q(0,2),C('road',3)),bar(b,t,q(2,1),q(3,1),C('brick',2),2)))
    return b.cv
def sheet(a):
    w,out=a; A=acts(w)[0]; n=max(len(v) for v in A.values()); W,H=(80,66) if w=='bicitaxista' else (48,56); ks=[(k,s) for k in A for s in(('S','SE','E','NE','N') if k in('idle','walk','chop','work','pose') else ('SE','N') if k=='serve' else('SE',))]
    ks=[q for q in ks if not(q[0]=='idle' and 0)]; big=Cv(n*W,len(ks)*H)
    for j,(k,s) in enumerate(ks):
        for i,(c,_) in enumerate(frames(w,k,s)): big.blit(c,W//2-2+i*W,H-10+j*H)
    save(big,out+w+'.png',2,bg=(150,150,140))
if __name__=='__main__':
    import sys
    from multiprocessing import Pool
    ws=sys.argv[2:] or CREW
    with Pool(4) as pool: pool.map(sheet,[(w,sys.argv[1]) for w in ws])
