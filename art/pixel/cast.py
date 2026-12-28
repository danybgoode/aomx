"""The cast. Heads are hand-placed pixels; bodies are posed frame by frame on a tiny skeleton.
Origin = between the feet. Everyone faces right; the game mirrors. ~32 px tall, head a third of it."""
from px import *
from math import sin,cos,pi
K={'O':INK,'o':C('ink',1),'z':C('skin',0),'a':C('skin',1),'b':C('skin',2),'c':C('skin',3),'d':C('skin',4),'w':C('white',4),'W':C('white',3),'v':C('white',2),'V':C('white',1),
   'r':C('red',1),'R':C('red',2),'Q':C('red',3),'q':C('red',0),'g':C('gold',1),'G':C('gold',2),'Y':C('gold',3),'y':C('gold',4),'p':C('pink',1),'P':C('pink',2),'L':C('pink',3),'l':C('pink',4),
   'm':C('wood',0),'n':C('wood',1),'N':C('wood',2),'M':C('wood',3),'k':C('club',1),'t':C('teal',1),'T':C('teal',2),'U':C('teal',3),'j':C('jaca',1),'J':C('jaca',2),'h':C('road',0),'H':C('road',1),'i':C('road',3),'I':C('blue',3),'B':C('blue',2),'f':C('leaf',1),'F':C('leaf',2)}
HEAD={
'taquero':(["....rrRRRr.....","..rRRQQQRRr....",".rRRQQRRRRRr...",".rRRRRwwRRRr...",".rrRRRwwRRRrrr.",".qrrrrrrrrRRRRRr",".mmbbbbbbbbbb..",".mmccddccddcb..",".mbcdwOcdwOc...",".bbcdwOcdwOcc..",".bbccccccbacc..","..bcmmmmmmmmmc.","..bmmnmmmmmmm..","...bmcaaacmb...","....bbccccb...."],-7),
'tortero':(["....vvwwwv.....","..vwwwwwwwv....",".vwwwwwwwwwv...",".vwwwwwwwwwv...",".vvwwwwwwwwvvv.",".Vvvvvvvvvwwwwwv",".mmbbbbbbbbbb..",".mmccddccddcb..",".mbcdwOcdwOc...",".bbcdwOcdwOcc..",".bbccccccbacc..","..bcmmmmmmmmmc.","..bmmnmmmmmmm..","...bmcaaacmb...","....bbccccb...."],-7),
'godin':(["....mmmmmmm....","..mmmnnnnmmm...",".mmnnnNnnnnmmm.",".mmnnnnnnnnnmm.",".mmmdddmmmmmm..",".mmdddddddddd..",".mmcOOOOcOOOO..",".mbcOwOIOOwOI..",".bbcOwOIcOwOI..",".bbccOOccbOOc..","..bcccccccacc..","..bbcccccccc...","...bbcaaaacb...","....bbccccb...."],-7),
'asamblea':(["...mmmnmmmm....","..mmnmmnnmmmm..",".mnnmnnmmnnmmm.","mmnmmmnnmmnmmnm","mnmRRRRRRRRRmmm","mmRRQQRRRRRRRmm","mmmrccccccccmmm","mnmbccccccccbmm","mmmbdwOccdwOcm.","mnmbdwOccdwOcm.","mmmbccccccaccm.",".mnmbcccccccb..",".mmmbbcwwwcb...","..mm.bbcccb...."],-8),
'barista':(["....gGGGGg.....","..gGGYYYGGg....",".gGGYYGGGGGg...",".gGYGGGGGGGgg..",".ggGgGgGgGgGg..",".gggggggggggg..",".mmcccccccccb..",".mmcOOOccOOOc..",".mbOwOvOOwOvO..",".mbcOOOccOOOc..",".mmcccccccaccc.",".mmmcmmmmmmcm..","..mnmmcaacmmm..","..mmnnmmmmnm...","....mnnnnmm...."],-7),
'mirrey':(["......nnnnnn...","...nnnNMNNnnn..","..nnNMMNNNNnnn.",".nnNMNNNNnnnnn.",".nnNNNnnnnnddn.",".nnnnnddddddd..",".nnncddddddddb.",".nbYYYYYYYYYYY.",".bbYttUYdYttUY.",".bbcYttYcYttY..",".bbccYYccaYYc..","..bccccccccac..","..bbcccwwwwwc..","...bbccccwwb...","....bbccccb...."],-7),
'influencero':(["....mmmmmmm....","..mmnnNNnnmm...",".mmnNNNnnnnmm..",".mnNNnnnnnnnm..",".mmmmnnnnnnmm..","..aammmmmmmm...","..abcdddddddb..",".babcccccccccb.",".gabcwOccwOcc..","..aacwOccwOcc..","..aabccccccac..","..maabccccccm..","...mmbcRRcmm...","....mmmmmmm....","....bbccccb...."],-7),
'campanero':(["....gGGGGg.....","...gGGYYYGg....","..gGGYYGGGGg...","..grrrrrrrrg...","ggGGGGYYYGGGGgg",".gggggggggggggg","..iibccccccb...",".iibcddccddcb..",".iibcwOccwOc...",".ibbcwOccwOcc..",".bbbccccccacc..","..bbcVvvvvvc...","..bbccccccccb..","...bbcaaacb....","....bbccccb...."],-7),
'marchanta':(["......iii......",".....ihiii.....","....hiiiiih....","...hiivviiiih..","..hiiviiiiiihh.","..hiiiiiiiiihh.","..hibbccccccbh.","..hbccddccddcb.","..hbccOOccOOc..","..pbccccccccc..","..bbccccccacc..","..bLLcccccccL..","..bbccRRRRcb...","...bbbccccb....","....bbccccb...."],-7),
'influencer':(["....gGGGGGg....","...gGYYYYGGg...","..gGGYGGGGGGg..","..gLLLLLLLLLg..","gGGYYYYGGGGGGGg","ggggggggggggggg",".nMbddddddddn..",".NMddddddddddM.",".NMdOwOddOwOdM.",".NNdOOOddOOOdM.",".NMlLddddddLlM.",".NNMdddddbddMM.",".NMNbddPPPdbNM.",".nNMNbdddddNMn.","..NN..bbdd..Nn."],-8),
}
CAST={
 # body ramp+level, legs ramp+level, shoe, skin tone offset, hair for the back view
 'tortero':dict(top=('white',4),leg=('road',2),shoe=('ink',1),sleeve=1,back='mn',tone=0),
 'taquero':dict(top=('white',4),leg=('blue',1),shoe=('ink',1),sleeve=1,back='mn',tone=0),
 'godin':dict(top=('white',4),leg=('road',2),shoe=('wood',1),sleeve=2,back='mn',tone=0),
 'asamblea':dict(top=('leaf',2),leg=('jaca',1),shoe=('red',2),sleeve=2,back='mn',tone=0),
 'barista':dict(top=('ink',1),leg=('road',3),shoe=('wood',3),sleeve=1,back='mn',tone=0),
 'mirrey':dict(top=('pink',3),leg=('white',4),shoe=('wood',3),sleeve=2,back='nN',tone=0),
 'influencero':dict(top=('jaca',4),leg=('white',4),shoe=('gold',2),sleeve=1,back='mn',tone=0),
 'campanero':dict(top=('gold',2),leg=('blue',1),shoe=('ink',1),sleeve=2,back='ih',tone=0),
 'marchanta':dict(top=('pink',2),leg=('jaca',1),shoe=('wood',1),sleeve=1,back='ih',tone=0),
 'influencer':dict(top=('teal',3),leg=('teal',2),shoe=('white',4),sleeve=1,back='NM',tone=0),
}
def limb(cv,x0,y0,x1,y1,c,cl,t=3):
    n=max(abs(x1-x0),abs(y1-y0),1)
    for i in range(int(n)+1):
        x=round(x0+(x1-x0)*i/n); y=round(y0+(y1-y0)*i/n)
        for q in range(t):
            cv.px(x+q,y,cl if q==0 else c)
            if abs(x1-x0)>abs(y1-y0) and y+q<=max(y0,y1)+1: cv.px(x,y+q,cl if q==0 else c)
def arm(cv,sx,sy,hx,hy,ch,far=False,bend=1):
    r,l=ch['top']; l-=1 if far else 0
    mx,my=(sx+hx)/2+(-1.6*bend if not far else 1.2*bend),(sy+hy)/2+1.2*bend
    sk=C('skin',2 if far else 3); skl=C('skin',3 if far else 4)
    limb(cv,sx,sy,mx,my,C(r,l-1),C(r,l),3 if not far else 2)
    if ch['sleeve']==2: limb(cv,mx,my,hx,hy,C(r,l-1),C(r,l),2)
    else: limb(cv,mx,my,hx,hy,sk,skl,2)
    cv.rect(round(hx),round(hy),3,3,sk); cv.h_(round(hx),round(hy),2,skl)
def fig(name,p,back=False):
    ch=CAST[name]; cv=Cv(84,72,36,60); g=p.get
    bx,by=g('bx',0),g('by',0); hx,hy=g('hx',0),g('hy',0)
    fn,ff=g('fn',(-3,0)),g('ff',(2,0)); nh=g('nh',(-7,-9)); fh=g('fh',(6,-9))
    if g('under'): g('under')(cv)
    HY=-8+by; hip=g('hip',0)
    S=lambda f,*a: f(cv,bx,by,*a)
    # far arm, far leg, near leg
    def leg(x,lift,hipx,far):
        r,l=ch['leg']; l-=far; y1=-2-lift
        limb(cv,hipx+bx+hip,HY-1,x,y1,C(r,l-1),C(r,l),4 if not far else 3)
        rr,ll=ch['shoe']; cv.rect(x,y1+1,5,2,C(rr,ll-far)); cv.px(x+5,y1+2,C(rr,ll-far)); cv.h_(x,y1+1,2,C(rr,ll-far+1)); cv.h_(x,y1+2,6,C(rr,max(0,ll-1-far)))
    if fh and not back: arm(cv,4+bx,-15+by,fh[0]+bx,fh[1]+by,ch,True,g('fb',1))
    if g('farprop'): g('farprop')(cv,fh[0]+bx,fh[1]+by)
    leg(ff[0],ff[1],1,1); leg(fn[0],fn[1],-3,0)
    # torso
    r,l=ch['top']; W=[8,10,10,10,10,9,9,9,9]
    for j,w in enumerate(W):
        x0=-w//2+bx+round(hip*j/8); y=-17+by+j
        for i in range(w): cv.px(x0+i,y,C(r,l-(1 if i>=w-3 else 0)-(1 if j==len(W)-1 else 0)+(1 if i==0 and l<len(IDX[r])-1 else 0)))
    DRESS[name](cv,bx,by,back)
    rows,ox=HEAD[name]; H=len(rows); X=ox+bx+hx; Y=-16-H+1+by+hy
    if back:
        bk=ch['back']; out=[]
        for j,row in enumerate(rows):
            s=''
            for i,c in enumerate(row):
                if c in 'zabcdwOvIyUtl' or (c in 'YP' and name=='mirrey') or (name in('taquero','barista') and c in'mn') or (name=='influencer' and c in 'PL' and j>6): 
                    s+= bk[1] if (i in(3,4,5,8) and j%4!=3) else bk[0]
                else: s+=c
            out.append(s)
        if name in('taquero','godin','barista','mirrey'):
            out[-4]='..'+bk[0]*9+'...'; out[-3]='...'+bk[0]*7+'....'; out[-2]='....bbcccb....'; out[-1]='....abbbba....'
            if name=='taquero': out[5]='.qrrrrrrrrrr..'; out[3]='.rRRRRRRRRRr..'; out[4]='.rrRRRRRRRrr..'
        else: out[-1]=''.join('b' if c!='.' else '.' for c in out[-1])
        rows=out
    elif g('blink'):
        rows=[r for r in rows]; ey=[j for j,r in enumerate(rows) if 'wO' in r or 'Ow' in r]
        if name!='mirrey':
            for n,j in enumerate(ey): rows[j]=rows[j].replace('wO','aa' if n==len(ey)-1 else 'cc').replace('OaaI','OccI') 
    if g('swap') and not back: rows=g('swap')(rows)
    cv.art(X,Y,rows,K)
    if g('face') and not back: g('face')(cv,X,Y)
    if g('mid'): g('mid')(cv,bx,by)
    if nh: arm(cv,-6+bx,-15+by,nh[0]+bx,nh[1]+by,ch,False,g('nb',1))
    if g('prop'): g('prop')(cv,nh[0]+bx,nh[1]+by)
    cv.outline()
    if g('fx'): g('fx')(cv,bx,by)
    return cv
# --- wardrobe ------------------------------------------------------------------------------------
def d_taq(cv,x,y,back):
    if back: cv.line(x-4,y-16,x+3,y-9,C('red',2)); cv.line(x+3,y-16,x-4,y-9,C('red',2)); return
    cv.rect(x-3,y-14,8,8,C('red',2)); cv.rect(x+3,y-14,2,8,C('red',1)); cv.v_(x-3,y-14,8,C('red',3)); cv.rect(x-1,y-10,4,3,C('red',1)); cv.h_(x-1,y-10,4,C('red',3)); cv.px(x-2,y-16,C('red',2)); cv.px(x+3,y-16,C('red',2)); cv.h_(x-3,y-6,8,C('red',1))
def d_god(cv,x,y,back):
    cv.h_(x-4,y-9,9,C('wood',0)); 
    if back: return
    cv.rect(x+0,y-16,3,2,C('club',2)); cv.rect(x+1,y-14,2,5,C('club',2)); cv.v_(x+2,y-14,5,C('club',1)); cv.px(x+1,y-10,C('club',3)); cv.px(x+1,y-9,C('gold',3))
    cv.rect(x-4,y-12,3,4,C('white',4)); cv.h_(x-4,y-12,3,C('club',2)); cv.px(x-3,y-10,C('skin',2)); cv.line(x-2,y-16,x-3,y-13,C('club',1))
def d_asa(cv,x,y,back):
    if back: cv.rect(x-4,y-16,9,9,C('gold',1)); cv.rect(x-3,y-15,7,6,C('gold',2)); cv.rect(x-2,y-11,5,3,C('gold',1)); return
    cv.rect(x-1,y-16,4,9,C('white',4)); cv.v_(x+2,y-16,9,C('white',3)); cv.rect(x-1,y-13,3,3,C('red',2)); cv.v_(x-4,y-16,7,C('gold',2)); cv.v_(x+4,y-16,7,C('gold',1)); cv.px(x-2,y-14,C('gold',3)); cv.px(x-3,y-11,C('pink',3))
def d_bar(cv,x,y,back):
    if back: cv.line(x-4,y-16,x+3,y-9,C('wood',2)); cv.line(x+3,y-16,x-4,y-9,C('wood',2)); return
    cv.rect(x-3,y-15,8,9,C('club',2)); cv.v_(x-3,y-15,9,C('club',3)); cv.rect(x+3,y-15,2,9,C('club',1)); cv.rect(x-1,y-11,5,3,C('club',1)); cv.h_(x-1,y-11,5,C('wood',3)); cv.v_(x-3,y-17,2,C('wood',3)); cv.v_(x+3,y-17,2,C('wood',3)); cv.px(x,y-14,C('gold',3))
def d_mir(cv,x,y,back):
    # the sweater, worn as a cape. It has never been cold.
    cv.rect(x-6,y-17,12,3,C('club',2)); cv.h_(x-6,y-17,12,C('club',3)); cv.h_(x-5,y-14,10,C('club',1))
    if back: cv.rect(x-4,y-14,8,6,C('club',2)); cv.h_(x-4,y-8,8,C('club',1)); return
    cv.rect(x,y-15,3,4,C('club',2)); cv.px(x+2,y-12,C('club',1)); cv.rect(x-1,y-13,2,5,C('club',3)); cv.poly([(x+2,y-14),(x+5,y-14),(x+3,y-10)],C('skin',3)); cv.px(x+3,y-12,C('gold',3))
    cv.h_(x-4,y-9,9,C('wood',2)); cv.px(x+1,y-9,C('gold',3))
def d_inf(cv,x,y,back):
    cv.h_(x-4,y-10,9,C('gold',2)); cv.px(x+1,y-10,C('gold',4))
    if back: cv.rect(x-4,y-17,8,6,C('wood',2)); return
    cv.px(x+1,y-16,C('gold',3)); cv.px(x+2,y-15,C('gold',3)); cv.v_(x-3,y-15,4,C('teal',4))
def d_ino(cv,x,y,back):
    if back: return
    cv.rect(x-1,y-16,4,8,C('white',4)); cv.v_(x+2,y-16,8,C('white',3)); cv.px(x+1,y-14,C('gold',3)); cv.px(x+2,y-13,C('gold',3)); cv.h_(x-4,y-9,9,C('ink',1)); cv.px(x+1,y-9,C('gold',3))
    for q in ((-4,-14),(-3,-11),(4,-15),(4,-11)): cv.px(x+q[0],y+q[1],C('pink',3))
def d_cam(cv,x,y,back):
    cv.h_(x-4,y-13,9,C('white',4)); cv.h_(x-4,y-10,9,C('white',4))
    if not back: cv.v_(x+1,y-16,8,C('gold',1)); cv.px(x,y-17,C('red',2)); cv.px(x+1,y-17,C('red',2))
def d_mar(cv,x,y,back):
    cv.rect(x-3,y-14,8,8,C('white',4)); 
    for j in range(8):
        for i in range(8):
            if (i//2+j//2)%2: cv.px(x-3+i,y-14+j,C('blue',3))
DRESS=dict(tortero=d_taq,taquero=d_taq,godin=d_god,asamblea=d_asa,barista=d_bar,mirrey=d_mir,influencer=d_inf,influencero=d_ino,campanero=d_cam,marchanta=d_mar)
# --- props ---------------------------------------------------------------------------------------
def cleaver(cv,x,y,ang=0):
    c,s=cos(ang),sin(ang)
    for i in range(3): cv.px(x+1+c*i,y+1+s*i,C('wood',2))
    for i in range(3,12):
        for q in range(-1,2 if i<11 else 1):
            cv.px(x+1+c*i-s*q,y+1+s*i+c*q,C('white',4 if q<1 else 2))
def taco(cv,x,y): cv.rect(x,y,5,2,C('gold',3)); cv.h_(x+1,y-1,3,C('brick',3)); cv.px(x+2,y-1,C('leaf',3)); cv.h_(x,y+2,5,C('gold',1)); cv.px(x+3,y-2,C('gold',4))
def plane(cv,x,y,fl=0):
    cv.poly([(x,y-2),(x+11,y+3+fl),(x+3,y+3)],C('white',4)); cv.poly([(x+2,y+3),(x+11,y+3+fl),(x+4,y+6)],C('white',2)); cv.line(x+2,y+3,x+10,y+3+fl,C('white',1)); cv.px(x+3,y,C('club',2)); cv.px(x+4,y+1,C('club',2))
def laptop(cv,x,y,op=True):
    cv.rect(x-1,y+1,9,2,C('road',3)); cv.h_(x-1,y+1,9,C('white',2))
    if op: cv.rect(x+5,y-6,2,7,C('road',3)); cv.rect(x+3,y-6,2,7,C('blue',4))
def mega(cv,x,y,d=0):
    cv.rect(x,y-2+d,4,4,C('white',3)); cv.rect(x+4,y-3+d,3,6,C('red',2)); cv.rect(x+7,y-5+d,2,10,C('red',3)); cv.v_(x+9,y-5+d,10,C('white',4)); cv.h_(x+4,y+2+d,3,C('red',1)); cv.rect(x+1,y+2+d,2,3,C('road',2))
def megarest(cv,x,y):       # hanging from the hand, bell down
    cv.rect(x-1,y+1,3,3,C('white',3)); cv.rect(x-2,y+4,5,2,C('red',2)); cv.rect(x-3,y+6,7,2,C('red',3)); cv.v_(x+1,y+1,3,C('white',1)); cv.px(x+3,y+6,C('red',1)); cv.px(x+3,y+7,C('red',1)); cv.h_(x-3,y+8,7,C('white',4))
def pitcher(cv,x,y,t=0):
    cv.rect(x,y-1,6,6,C('white',2)); cv.v_(x,y-1,6,C('white',4)); cv.v_(x+5,y-1,6,C('white',1)); cv.px(x+6,y-1 if not t else y+1,C('white',3)); cv.h_(x+1,y-2,4,C('white',4)); cv.v_(x-1,y,3,C('white',1))
def cup(cv,x,y): cv.rect(x,y,6,4,C('white',4)); cv.v_(x+5,y,4,C('white',2)); cv.h_(x+1,y,4,C('wood',2)); cv.h_(x+1,y+4,4,C('white',2)); cv.px(x+6,y+1,C('white',3)); cv.px(x+6,y+2,C('white',3))
def phone(cv,x,y,ring=0,flash=0):
    if ring:
        cv.v_(x+3,y-7,14,C('road',3))
        for t in range(26):
            a=t/26*2*pi; X,Y=x+3.5+5.5*cos(a),y-11+6*sin(a); cv.px(X,Y,C('lamp',1)); 
            X,Y=x+3.5+6.4*cos(a),y-11+6.9*sin(a); cv.px(X,Y,C('neon',1) if flash else C('white',3))
        y-=13
    cv.rect(x+2,y-1,4,7,INK); cv.rect(x+3,y,2,4,C('blue',4) if not flash else C('lamp',1))
def selfie(cv,x,y,ln=9,ang=-1.0,flash=0):
    """A stick, a phone, and the front camera pointed at the only person who matters."""
    ex,ey=x+1+cos(ang)*ln,y+sin(ang)*ln; cv.line(x+1,y+2,ex,ey,C('road',3)); cv.line(x+2,y+2,ex+1,ey,C('white',2)); cv.rect(x,y+1,3,3,INK); cv.px(x+1,y+2,C('red',2))
    X,Y=round(ex)-2,round(ey)-8
    for j in range(9):                                                 # leaning in, one pixel every three rows
        q=(8-j)//3; cv.rect(X-q,Y+j,6,1,INK); cv.px(X-q+5,Y+j,C('pink',2)); 
        if 0<j<8: cv.rect(X-q+1,Y+j,3,1,C('blue',4) if not flash else C('white',4))

    if not flash: cv.rect(X,Y+3,2,2,C('skin',4)); cv.h_(X,Y+2,2,C('wood',2)); cv.h_(X+1,Y+6,3,C('pink',2))
    else: cv.rect(X-1,Y-1,2,1,C('lamp',1))
def bell(cv,x,y,t=0):
    s=t; cv.line(x+1,y,x+1+s,y+3,C('wood',2),2); X,Y=x+1+s*2,y+4
    cv.rect(X-1,Y,4,2,C('gold',3)); cv.rect(X-2,Y+2,6,3,C('gold',3)); cv.rect(X-3,Y+5,8,2,C('gold',2)); cv.v_(X-1,Y+1,4,C('gold',4)); cv.v_(X+3,Y+2,3,C('gold',1)); cv.px(X+1-s,Y+7,INK); cv.px(X+2-s,Y+7,INK)
def card(cv,x,y): cv.rect(x+1,y-3,6,4,C('gold',3)); cv.h_(x+1,y-2,6,C('ink',0)); cv.px(x+2,y,C('gold',1)); cv.px(x+6,y-3,C('gold',4))
def star(cv,x,y,s,c=('gold',4)): 
    cv.px(x,y,C('white',4))
    for i in range(1,s+1):
        for dx,dy in((1,0),(-1,0),(0,1),(0,-1)): cv.px(x+dx*i,y+dy*i,C(*c) if i>1 else C('white',4))
def arc(cv,cx,cy,r0,r1,a0,a1,cols):
    """Smear: a tapering crescent, brightest at the leading edge."""
    for i in range(80):
        t=i/79; a=a0+(a1-a0)*t; th=min(r1-r0,6)*sin(pi*min(1,t*1.15)**1.6)
        for q in np.arange(0,th+.5,.6): cv.px(cx+cos(a)*(r1-q),cy+sin(a)*(r1-q)*.8,cols[min(len(cols)-1,int((1-t)*len(cols)))])
# --- performances --------------------------------------------------------------------------------
W8=[(6,0),(4,0),(1,0),(-2,0),(-5,0),(-5,2),(-1,4),(4,3)]          # one foot around the loop: x, lift
BOB=[1,0,-1,0,1,0,-1,0]
def walk(name,back=False):
    out=[]
    for i in range(8):
        n=W8[i]; f=W8[(i+4)%8]; sw=[5,3,0,-3,-5,-3,0,3][i]
        p=dict(by=BOB[i],hy=[0,1,0,0,0,1,0,0][i],fn=(n[0]-3,n[1]),ff=(f[0]-1,f[1]),nh=(-6-sw*.7,-8-abs(sw)*.3),fh=(6+sw*.8,-9-abs(sw)*.3))
        HOLD[name](p,i,'walk'); out.append((fig(name,p,back),90))
    return out
def idle(name):
    out=[]
    for i in range(8):
        b=[0,0,1,1,1,1,0,0][i]; p=dict(by=b,hy=[0,0,-1,0,0,0,1,0][i] ,blink=i==5)
        HOLD[name](p,i,'idle'); out.append((fig(name,p),[180,140,140,220,300,90,140,140][i]))
    return out
def h_taq(p,i,m):
    p['nh']=(-6,-9+(i%4==1)) if m=='idle' else p['nh']; p['fh']=(6,-10); p['farprop']=lambda cv,x,y:(cv.rect(x-1,y+2,9,2,C('white',3)),taco(cv,x+1,y)); 
    if m=='idle': p['prop']=lambda cv,x,y:cleaver(cv,x-1,y,1.2)
def h_god(p,i,m):
    p['fh']=(5,-10); p['farprop']=None; p['mid']=lambda cv,x,y:laptop(cv,x+4,y-11,m=='idle')
    if m=='idle': p['nh']=(-1+[0,1,0,2,0,1,0,2][i],-10)
def h_asa(p,i,m):
    p['nh']=(-6,-8) if m=='idle' else p['nh']; p['fh']=(7,-16-(i%4==2)) if m=='idle' else p['fh']
    if m=='idle': p['nh']=(-8,-10)
    p['prop']=lambda cv,x,y:megarest(cv,x,y)
def h_bar(p,i,m): p['fh']=(6,-10); p['farprop']=lambda cv,x,y:cup(cv,x,y-2); 
def h_mir(p,i,m):
    if m=='idle': p['nh']=(-5,-8); p['fh']=(7,-13); p['farprop']=lambda cv,x,y:phone(cv,x-1,y-3)
KISS=lambda rows:[r.replace('PPPd','cPPc').replace('ddPP','ddcP').replace('cRRc','bRRb') for r in rows]
def WINK(rows):
    k=[j for j,r in enumerate(rows) if 'wO' in r or 'OwO' in r or ('OOO' in r)]; out=list(rows)
    for n,j in enumerate(k):
        r=out[j]; h=len(r)//2+1; out[j]=r[:h]+r[h:].replace('O','d' if n<len(k)-1 else 'O').replace('w','d')
    return out
def h_inf(p,i,m):
    if m=='idle':      # checking the last forty takes, weight on one hip
        p['hip']=-1; p['fh']=(7,-13); p['nh']=(-9,-9) ; p['nb']=1.6; p['farprop']=lambda cv,x,y:selfie(cv,x,y,5,-.7); p['fn']=(-4,0); p['ff']=(3,0)
        if i in(2,3): p['nh']=(-8,-24); p['nb']=1.6; p['hy']=1
    else: p['fh']=(8,-14); p['farprop']=lambda cv,x,y:selfie(cv,x,y,6,-.9)
def h_cam(p,i,m):
    t=[-1,0,1,0][i%4]; p['nh']=(-8+t,-15); p['nb']=.6; p['prop']=lambda cv,x,y:bell(cv,x,y,t)
    p['fx']=lambda cv,x,y:[cv.px(x-10+cos(a)*r*(1 if t>=0 else -1),y-10+sin(a)*r,C('gold',4)) for r in(9,12) for a in np.arange(-.7,.71,.16)] if t else None
def h_mar(p,i,m):      # pat, pat, turn: the sound a tortilla makes
    d=[0,1,0,1,0,2,2,0][i]; p['nh']=(-1-(d==1),-11); p['fh']=(5+(d==1),-11); p['nb']=1.4; p['mid']=lambda cv,x,y:(cv.ell(x+3,y-10,4 if d!=2 else 5,3.4 if d!=2 else 1.8,C('stone',5)),cv.h_(x+1,y-9,5,C('stone',4)))
HOLD=dict(tortero=lambda p,i,m:p.update(nh=(-2,-11),fh=(6,-11)),taquero=h_taq,godin=h_god,asamblea=h_asa,barista=h_bar,mirrey=h_mir,influencer=h_inf,influencero=h_inf,campanero=h_cam,marchanta=h_mar)
G4=[C('gold',4),C('gold',3),C('gold',2)]; WH=[C('white',4),C('white',3),C('white',2)]
def act(name):
    o=[]
    def add(ms,**p): o.append((fig(name,p),ms))
    if name=='taquero':           # slice off the trompo, pineapple flies, taco lands behind the back
        t=lambda dx=0,dy=0,z=0:(lambda cv,x,y:(cv.rect(x-1,y+2,9,2,C('white',3)),taco(cv,x+1,y)) if z==0 else cv.rect(x-1,y+2,9,2,C('white',3)))
        add(160,by=1,nh=(-8,-10),fh=(6,-10),farprop=t(),prop=lambda cv,x,y:cleaver(cv,x,y,2.6))
        add(220,by=2,bx=-2,hy=1,nh=(-11,-15),fh=(7,-9),fn=(-6,0),ff=(3,0),farprop=t(z=1),prop=lambda cv,x,y:cleaver(cv,x,y,3.9))
        add(50,by=0,bx=2,hx=1,nh=(2,-21),fh=(5,-9),fn=(-6,0),ff=(5,0),prop=lambda cv,x,y:cleaver(cv,x,y,-.9),fx=lambda cv,x,y:arc(cv,x-1,y-13,1,19,3.7,5.9,G4))
        add(50,by=1,bx=5,hx=1,nh=(9,-12),fh=(3,-9),fn=(-5,0),ff=(8,0),prop=lambda cv,x,y:cleaver(cv,x,y,.5),fx=lambda cv,x,y:arc(cv,x-1,y-12,1,23,4.6,6.9,G4))
        def bits(k):
            def f(cv,x,y):
                for q,(vx,vy,c) in enumerate([(3,-9,'gold'),(6,-7,'brick'),(1,-11,'brick'),(8,-4,'leaf'),(5,-11,'gold')]):
                    X=x+12+vx*k*.7; Y=y-14+vy*k*.6+k*k*.9; cv.rect(X,Y,2,2,C(c,3)); cv.px(X+1,Y+1,C(c,1))
            return f
        add(140,by=2,bx=6,hy=1,nh=(8,-4),fh=(0,-9),fn=(-5,0),ff=(8,0),prop=lambda cv,x,y:cleaver(cv,x,y,1.0),fx=bits(1))
        add(110,by=1,bx=4,nh=(6,-6),fh=(4,-13),fn=(-4,0),ff=(6,0),prop=lambda cv,x,y:cleaver(cv,x,y,.9),fx=bits(2.4))
        add(110,by=0,bx=2,nh=(-3,-8),fh=(8,-17),fn=(-3,0),ff=(4,0),farprop=t(z=1),prop=lambda cv,x,y:cleaver(cv,x,y,1.3),fx=bits(4))
        add(260,by=1,nh=(-7,-9),fh=(8,-15),farprop=t(),blink=True,prop=lambda cv,x,y:cleaver(cv,x,y,1.4),fx=lambda cv,x,y:star(cv,x+13,y-20,2))
    if name=='godin':             # final_v7 becomes a paper plane
        L=lambda cv,x,y:laptop(cv,x+4,y-11,False)
        add(160,by=1,nh=(-2,-12),fh=(4,-11),mid=lambda cv,x,y:cv.rect(x+3,y-15,6,7,C('white',4)))
        add(90,by=1,nh=(1,-13),fh=(5,-13),mid=lambda cv,x,y:cv.poly([(x+3,y-14),(x+10,y-11),(x+3,y-9)],C('white',4)))
        add(240,by=2,bx=-2,nh=(-10,-19),fh=(7,-12),fn=(-6,0),ff=(3,0),hy=0,prop=lambda cv,x,y:plane(cv,x-2,y-3))
        add(50,by=0,bx=3,nh=(6,-19),fh=(-1,-9),fn=(-6,0),ff=(7,0),fx=lambda cv,x,y:(arc(cv,x-1,y-15,0,14,3.6,6.1,WH),plane(cv,x+12,y-23)))
        add(60,by=1,bx=4,hx=1,nh=(9,-13),fh=(-2,-9),fn=(-6,0),ff=(8,0),fx=lambda cv,x,y:(plane(cv,x+24,y-22,-1),[cv.h_(x+12+q*3,y-19-q,5,C('white',2+q)) for q in range(3)]))
        add(200,by=2,bx=4,hx=1,nh=(8,-7),fh=(-2,-8),fn=(-6,0),ff=(8,0),fx=lambda cv,x,y:plane(cv,x+34,y-24,-1))
        add(110,by=1,bx=2,nh=(2,-9),fh=(4,-10),fn=(-4,0),ff=(5,0))
        add(260,by=0,nh=(3,-19),fh=(5,-10),nb=.4,mid=L,fx=lambda cv,x,y:star(cv,x+7,y-24,2,('blue',4)))
    if name=='asamblea':          # the megaphone: breath in, city out
        def wv(k):
            def f(cv,x,y):
                for q in range(3):
                    r=9+((k*4+q*8)%22); c=C('gold',4-min(3,r//7)) 
                    for t in np.linspace(-.62,.62,22): 
                        if r<30: cv.px(x+12+cos(t)*r*1.0,y-19+sin(t)*r,c); cv.px(x+13+cos(t)*r,y-19+sin(t)*r,c)
            return f
        shout=lambda cv,X,Y:(cv.rect(X+7,Y+11,4,3,INK),cv.rect(X+8,Y+13,2,1,C('red',2)))
        add(180,by=1,nh=(-8,-10),fh=(6,-9),prop=megarest)
        add(260,by=-1,bx=-2,hy=0,nh=(-2,-15),fh=(-1,-10),fn=(-5,0),ff=(2,0),blink=True,prop=lambda cv,x,y:mega(cv,x,y-1))
        for k in range(5): add(80,by=1+(k%2),bx=2+(k%2),hx=1,nh=(7+(k%2),-17),fh=(4,-26 if k%2 else -24),fb=.2,fn=(-6,0),ff=(6,0),face=shout,prop=lambda cv,x,y:mega(cv,x+1,y),fx=wv(k))
        add(240,by=1,nh=(-8,-10),fh=(8,-22),fb=.2,prop=megarest)
    if name=='barista':           # the long pour
        def st(k):
            def f(cv,x,y):
                for q in range(3):
                    for j in range(9):
                        X=x+9+q*3+round(sin((j+k*1.5)*.9+q*2)*1.4); Y=y-15-j*2-((k+q)%2); 
                        if (j+q+k)%3: cv.px(X,Y,C('white',4 if j<4 else 3 if j<7 else 2)); cv.px(X,Y-1,C('white',4 if j<3 else 2))
            return f
        cu=lambda cv,x,y:cup(cv,x,y-2)
        add(180,by=1,nh=(-3,-11),fh=(7,-9),farprop=cu,prop=lambda cv,x,y:pitcher(cv,x,y))
        add(140,by=0,nh=(3,-19),fh=(7,-8),farprop=cu,nb=.5,prop=lambda cv,x,y:pitcher(cv,x+1,y-2,1))
        for k in range(4):
            h=[21,24,26,22][k]
            add(120,by=0 if k<3 else 1,hy=0,nh=(4,-h),fh=(8,-7),farprop=cu,nb=.3,prop=lambda cv,x,y:pitcher(cv,x+1,y-1,1),fx=lambda cv,x,y,k=k,h=h:([cv.px(x+11,y-q,C('white',4)) for q in range(9,h)],[cv.px(x+12,y-q,C('white',3)) for q in range(9,h-1) if (q+k)%4],st(k)(cv,x+2,y) if k>1 else 0))
        add(130,by=1,nh=(-4,-10),fh=(9,-13),farprop=cu,prop=lambda cv,x,y:pitcher(cv,x,y),fx=st(5))
        add(280,by=0,nh=(-6,-9),fh=(9,-16),farprop=cu,blink=True,prop=lambda cv,x,y:pitcher(cv,x,y),fx=lambda cv,x,y:(st(6)(cv,x+3,y-3),cv.art(x+10,y-34,['.R.R.','RQRRR','RRRRR','.RRR.','..R..'],K)))
    if name=='mirrey':            # hair flick, card out, everything is on him
        def bills(k):
            def f(cv,x,y):
                for q in range(6):
                    X=x+10+(q*5+k*3)%26; Y=y-26+k*4+(q*7)%15+round(sin(k+q)*2); fl=(k+q)%3
                    if Y<0: cv.rect(X,Y,[5,3,5][fl],[3,3,2][fl],C('leaf',4 if fl!=1 else 3)); cv.px(X+2 if fl!=1 else X+1,Y+1,C('leaf',2))
            return f
        add(170,by=1,nh=(-6,-9),fh=(6,-9))
        add(120,by=0,bx=-1,nh=(-9,-20),nb=.3,fh=(5,-9),hx=-1)
        add(200,by=0,bx=-2,nh=(-6,-29),nb=-.6,fh=(5,-9),hx=-1,fx=lambda cv,x,y:star(cv,x+5,y-22,3))
        add(50,by=1,bx=2,nh=(5,-18),fh=(3,-8),hx=0,fn=(-5,0),ff=(6,0),fx=lambda cv,x,y:arc(cv,x-2,y-14,0,17,3.9,6.4,G4))
        add(260,by=1,bx=3,nh=(9,-17),nb=.2,fh=(1,-8),fn=(-5,0),ff=(7,0),prop=card,fx=lambda cv,x,y:star(cv,x+17,y-19,3))
        for k in range(3): add(110,by=1+(k%2),bx=3,nh=(9,-16+(k%2)),nb=.2,fh=(1,-8),fn=(-5,0),ff=(7,0),prop=card,fx=bills(k+1))
    if name in('influencer','influencero'):   # three looks, three flashes, zero doubts
        H=lambda k:(lambda cv,x,y:[cv.art(x+4+q*6+(k+q)%2,y-37-((k*3+q*4)%9),['P.P','PLP','.P.'],K) for q in range(3)])
        def pop(ln,ang,fh):
            X,Y=fh[0]+1+cos(ang)*ln,fh[1]+sin(ang)*ln-10
            return lambda r:(lambda cv,x,y:[cv.line(x+X+cos(a)*r,y+Y+sin(a)*r,x+X+cos(a)*(r+4),y+Y+sin(a)*(r+4),C('lamp',1)) for a in np.arange(.4,6.6,.785)])
        def look(hold,ln,ang,**p):
            fl=p.pop('flashface',None); f=pop(ln,ang,p['fh']); q=dict(p); q['by']=q.get('by',0)+1
            add(90,farprop=lambda cv,x,y:selfie(cv,x,y,ln-2,ang),**q)
            add(hold,farprop=lambda cv,x,y:selfie(cv,x,y,ln,ang),swap=fl,**p)
            add(50,farprop=lambda cv,x,y:selfie(cv,x,y,ln,ang,1),swap=fl,fx=f(8),**p)
            add(70,farprop=lambda cv,x,y:selfie(cv,x,y,ln,ang,1),swap=fl,fx=f(11),**p)
        look(300,9,-1.15,hip=-3,bx=1,hx=1,fh=(9,-16),fb=.2,nh=(-9,-8),nb=2.6,fn=(-6,0),ff=(4,0),flashface=KISS)               # hand on hip, hip to the moon
        look(300,10,-.95,hip=3,bx=-2,hx=-1,by=0,fh=(8,-17),fb=.2,nh=(-7,-27),nb=1.9,fn=(-4,0),ff=(6,0),flashface=WINK)   # arm behind the head
        look(300,10,-1.35,hip=-2,bx=-1,hx=1,hy=1,by=3,fh=(9,-14),fb=.4,nh=(3,-20),nb=1.8,fn=(-8,0),ff=(7,0),flashface=KISS)     # low, chin on hand
        for k in range(3): add(130,by=k%2,hip=-1,nh=(-9,-9),nb=1.6,fh=(6,-13),farprop=lambda cv,x,y:selfie(cv,x,y,5,-.7),fx=H(k))
    if name=='campanero':
        for i in range(8): p={'by':i%2}; h_cam(p,i,'idle'); add(110,**p)
    if name=='marchanta':
        for i in range(8): p={}; h_mar(p,i,'idle'); add(120,**p)
    return o
# --- Repartidor: rider and bike are one silhouette ------------------------------------------------
def moto(f=0,wheelie=0,bounce=0):
    cv=Cv(84,72,38,60); r,R_='red','brick'; b=-bounce
    def wheel(x,y):
        cv.ell(x+.5,y,5.6,5.6,INK); cv.ell(x+.5,y,3.6,3.6,C('road',3)); cv.ell(x+.5,y,1.5,1.5,C('white',4))
        for q in range(2): a=f*.8+q*pi/2; cv.line(x+cos(a)*3,y+sin(a)*3,x-cos(a)*3,y-sin(a)*3,C('white',2))
        cv.rect(x,y,1,1,C('white',4))
    w=wheelie; wheel(-12,-5); wheel(13,-5-w)
    s=w/25; Y=lambda x,y:round(y+b-(x+12)*s)
    L=lambda x0,y0,x1,y1,c,t=1:cv.line(x0,Y(x0,y0),x1,Y(x1,y1),c,t)
    L(13,-6,9,-17,C('white',2),2); L(9,-17,6,-19,C('road',1),2)                # fork, bars
    cv.poly([(-14,Y(-14,-11)),(-3,Y(-3,-11)),(3,Y(3,-7)),(8,Y(8,-15)),(11,Y(11,-13)),(6,Y(6,-3)),(-7,Y(-7,-3))],C(r,2))
    L(-14,-11,-4,-11,C(r,3)); L(7,-15,10,-13,C(r,3)); L(-7,-3,5,-3,C(r,0)); L(-5,-5,3,-5,C(r,1)); cv.rect(-14,Y(-14,-13),12,2,INK); L(-15,-4,-7,-4,C('white',3),2); cv.rect(10,Y(10,-18),4,4,C('lamp',1)); cv.px(-15,Y(-15,-11),C('gold',3))
    # box
    x0,y0=-21,Y(-14,-27); cv.rect(x0,y0,13,13,C('gold',2)); cv.rect(x0,y0,13,3,C('gold',3)); cv.rect(x0+9,y0+3,4,10,C('gold',1)); cv.h_(x0,y0,13,C('gold',4)); cv.art(x0+2,y0+5,['O..O','....','O..O','.OO.'],K)
    # rider
    bx=0; L(-3,-13,4,-9,C('blue',1),3); L(4,-9,2,-3,C('blue',1),3); cv.rect(2,Y(2,-3),5,2,C('white',4)); L(-3,-14,3,-10,C('blue',2),1)
    t=Y(-2,-23)
    for j in range(10):
        for i in range(8): cv.px(-6+i+j//5*0+(9-j)//4,t+j,C('club',3 if i==0 else 2 if i<5 else 1))
    cv.rect(-3,t+3,5,1,C('white',4)); cv.line(1,t+2,4,t+6,C('club',2),3); cv.line(4,t+6,7,Y(7,-19),C('skin',3),2)
    hx,hy=-7,t-12
    cv.art(hx,hy,["....rRRRRr....","..rRRQQQRRRr..",".rRRQQRRRRRRr.",".rRRQRRRRRRRr.","rRRRRRRrOOOOO.","rRRRRRrOIIiiO.","rRRRRRrOIiiiO.","rRRRRRrOOOOOO.",".rRRRRRddddc..",".rrRRRRcdOOc..","..qrRRrrccc...","....qqrrr....."],K)
    cv.outline(); return cv
def rep(kind):
    if kind=='idle': return [(moto(0,0,b),d) for b,d in((0,90),(1,90),(0,90),(1,90))]
    if kind=='walk': return [(moto(i,0,[0,0,1,0][i]),60) for i in range(4)]
    o=[]
    for i,w in enumerate([0,0,4,10,14,14,10,3]): 
        m=moto(i,w,[0,-1,1,0,0,1,0,-1][i])
        if i>1:
            for q in range(5): X=-22-q*4-(i%3)*2; Y=-3-((q*3+i*2)%6); m.blob(X,Y,3-q*.4,3-q*.4,'white',1,3)
        o.append((m,[140,160,60,60,120,120,80,140][i]))
    return o
NAMES6=['taquero','godin','asamblea','barista','mirrey','influencer','influencero','campanero','marchanta']
def anims(n):
    if n=='repartidor': return dict(idle=rep('idle'),walk=rep('walk'),act=rep('act'))
    return dict(idle=idle(n),walk=walk(n),back=walk(n,True),act=act(n))
