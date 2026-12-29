"""The interface in pixel art: icons (16 px), what you gather, crests and salsas (32 px).
Every picture carries its own dark outline, so it reads on cream, on yellow and on the dark bars."""
import sys
from math import cos,sin,pi
from px import *
from street import *
from city import tree
from places import vecindad
LAMPS=[(-86,-86),(28,126),(126,28),(-126,30),(30,-126),(176,176)]

K={'.':None,'k':INK}
for ch,(r,l) in dict(w=('white',4),W=('white',3),s=('white',2),S=('white',1),n=('white',0),p=('red',3),r=('red',2),R=('red',1),D=('red',0),h=('gold',4),g=('gold',3),G=('gold',2),d=('gold',1),
  C=('blue',4),c=('blue',3),b=('blue',2),B=('blue',1),N=('blue',0),H=('leaf',4),l=('leaf',3),L=('leaf',2),m=('leaf',1),u=('teal',3),t=('teal',2),T=('teal',1),q=('brick',4),o=('brick',3),O=('brick',2),Q=('brick',1),
  x=('wood',4),f=('wood',3),e=('wood',2),E=('wood',1),F=('wood',0),a=('skin',4),A=('skin',3),z=('skin',2),j=('pink',3),i=('pink',2),I=('pink',1),v=('jaca',3),V=('jaca',2),M=('jaca',1),y=('road',3),Y=('road',1),Z=('road',0)).items(): K[ch]=C(r,l)

def ico(rows,n=16):
    """Drawn without its outline; the outline is added around it."""
    rows=[r for r in rows.strip('\n').split('\n')]; w=max(map(len,rows)); cv=Cv(n,n)
    assert w<=n-2 and len(rows)<=n-2,(w,len(rows),rows[0])
    cv.art((n-w)//2,(n-len(rows))//2,rows,K); cv.outline(INK); return cv

ICONS=dict(
play="""
www........www
wSww......wwSw
wSSww....wwSSw
.wSSww..wwSSw.
..wSSww.wSSw..
...wSSw.wSw...
....wSS.ww....
.....w..SSw...
.d..ww..wSSw.d
.gd.wSw..wSwdg
..gdwS....wdg.
..egd......dge
.ee.g......g.e
ee...........e""",
attack="""
.........www..
.......wwwWWw.
.....wwwWWWWWw
...wwwWWWWWWWs
..wwWWWWWkWWs.
..wWWWWWWWWs..
..wWWWWWWWs...
...SSsssss....
...eSSsss.....
..fee.S.......
.gfe..........
.fe...........
fee...........
ee............""",
campaign="""
ff............
frr....rrrr...
fprrrrrrrrrrr.
fpprrrrrrrrrr.
fpprrrrrrrrr..
fpprrrgrrrr...
fpprrgggrrr...
fpprrrgrrrrr..
fprrrrrrrrrrR.
fRRrrrrrRRRRR.
fe..RRRR......
fe............
fe............
fe............""",
online="""
..eee.........
.eeeee...FFF..
.eaaae..FFFFF.
.eaAae..FAAAF.
..aAa...FAzAF.
...A.....AzA..
.bcccb....z...
bccccbb.rpprr.
bcccccb.pppprr
bcccccb.pppprr
bcccccb.pppprr
bbcccbb.rppprr
.BBBBB..RRRRR.""",
howto="""
.wwww....wwww.
wwwwww..wwwwww
wSSSwWSSWwSSSw
wwwwwWSSWwwwww
wSSSwWSSWwSSSw
wwwwwWSSWwwwww
wSSwwWSSWwSSSw
wwwwwWSSWwwwww
wwwwwWSSWwwwww
LwwwwWSSWwwwwL
LLwwwWSSWwwwLL
.LLLLWSSWLLLL.
...LLLLLLLL...""",
settings="""
.....ssss.....
..s..swws..s..
.ssssWWWWssss.
..sWWWWWWWWs..
..sWWWSSWWWs..
sssWWSkkSWWsss
swWWSk..kSWWws
sWWWSk..kSWWWs
SssWWSkkSWWssS
..sWWWSSWWWs..
..sWWWWWWWWs..
.sSssWWWWssSs.
..S..sWWs..S..
.....SSSS.....""",
exit="""
eeeeeee.......
effffff.......
ef....f.......
ef....f..g....
ef....f..gg...
ef....f..ggg..
ef.gggggggggg.
ef.ggggggggggg
ef.dddddddddd.
ef....f..ddd..
ef....f..dd...
ef....f..d....
effffff.......
EEEEEEE.......""",
move="""
.......l......
.......ll.....
.......Hll....
.......HHll...
LllllllHHHll..
lHHHHHHHHHHll.
lHHHHHHHHHHHll
llllllllllllL.
LLLLLLLllllL..
.......lllL...
.......llL....
.......lL.....
.......L......""",
advance="""
.......p......
.......pp.....
.......ppp....
.......gppp...
pp.pp.pggppp..
gg.gg.gggggpp.
gg.gg.ggggggpp
rr.rr.rrrrrrR.
RR.RR.RrrrrR..
.......rrrR...
.......rrR....
.......rR.....
.......R......""",
stop="""
....rrrrrr....
...rpppppprr..
..rprrrrrrrrr.
.rprrrrrrrrrrr
.rrrrrrrrrrrrr
.rwwwwwwwwwwwr
.rwwwwwwwwwwwr
.rWWWWWWWWWWWr
.rrrrrrrrrrrrr
.rrrrrrrrrrrrR
..rrrrrrrrrrR.
...rrrrrrrrR..
....RRRRRRR...""",
hold="""
......gg......
...gggwwggg...
.gggwwwwwwggg.
.gccccccbbbbg.
.gcCccccbbbbg.
.gcCccccbbbbg.
.gcccccwwbbbg.
.gcccwwwwwwBg.
.gccccwwwwbBG.
..gcccwwwwBG..
..gccwwbbwwG..
...gcccbbBG...
....GGcBGG....
......GG......""",
gather="""
....IIIIII....
...Ii....iI...
..Ii......iI..
..I........I..
..I........I..
jijijijijijiji
ijijijijijijij
wjwjwjwjwjwjwj
ujujujujujujuj
.uwuwuwuwuwuw.
.tutututututu.
.iTiTiTiTiTiT.
..IiIiIiIiIi..
..IIIIIIIIII..""",
plant="""
HH..........HH
HHHH......HHHH
lHHHH....HHHHl
llHHHH..HHHHll
.llHHHl.HHHll.
..lllHl.HHll..
...LlllHll....
.....LlHL.....
......lH......
......lH......
...eee.leeee..
..eeeeeeeeeee.
.EEEEEEEEEEEE.""",
build="""
...ssssss.....
..sWWWWWWsss..
.sWWWWWWWWWWs.
.SWWWWWWWWWs..
.SSSSSSSSSS...
..S..xf...S...
.....xf.......
.....xf.......
.....xf.......
.....xf.......
.....xf.......
.....fe.......
.....fe.......
.....ee.......""",
repair="""
.........ww...
........wW....
.......sWW...w
.......sWW..Ww
.......sWWWWWs
......sWWWWWs.
.....sWWWWss..
....sWWWs.....
...sWWWs......
..sWWWs.......
.sWWWs........
sWkWs.........
sWWs..........
.ss...........""",
assist="""
..FFF....eee..
.FFFFF..eeeee.
.FaaaF..eAAAe.
..aAa....AzA..
...A......z...
.uuuut..grrrr.
.uuuuuaaggrrrr
.uuuutAAzggrrr
.uuuu.....rrrr
.uuuu.....rrrr
.tuuu.....RrrR
.tttt.....RRRR""",
steal="""
...eeee..eee..
...EeffeffE...
....EeeeeE....
.....gggg.....
....EeeeeE....
...EfffgffE...
..EfffggfffE..
..efffggfffe..
.Effffggggffe.
.efffffggfffe.
.eeffffgffffe.
.Eeefffgfffee.
..EeeeeeeeeE..
...EEEEEEEE...""",
metro="""
.gggggggggggg.
gGGGGGGGGGGGGd
GGwwGGGGGGwwGd
GGwwwGGGGwwwGd
GGwwwwGGwwwwGd
GGwwwwwwwwwwGd
GGwwdwwwwdwwGd
GGwwGdwwdGwwGd
GGwwGGddGGwwGd
GGwwGGGGGGwwGd
GGwwGGGGGGwwGd
GGddGGGGGGddGd
GGGGGGGGGGGGGd
.dddddddddddd.""",
research="""
.....gggg.....
...gghhhhgg...
..ghhhhhhhhg..
..ghwhhhhhhg..
..ghwhhhhhhg..
..ghhhGGhhhg..
..gghGhhGhgg..
...gghGGhgg...
....gGhhGg....
....gGhhGg....
.....ssss.....
.....SSSS.....
.....ssss.....
......nn......""",
age_up="""
......gg......
.....ghhg.....
....ghhhhg....
...ghhhhhhg...
..ghhhhhhhhg..
.gggghhhhgggg.
GGGGghhhhgGGGG
....ghhhhg....
....ghhhhg....
....GggggG....
....dddddd....
..............
....GggggG....
....dddddd....""",
meet="""
....jjjjjj....
...jjiiiiii...
..jjiiiiiiii..
..jiiwwwwiii..
..jiwwwwwwii..
..jiwwwwwwii..
..iiiwwwwiiI..
...iiiiiiiI...
...iiiiiiiI...
....iiiiiI....
....IiiiiI....
.....IiiI.....
......II......
......II......""",
replant="""
.....HHHHH....
...HHHlllHHH.l
..HHl.....HHll
.HHl.......lll
.Hl.......llll
.Hl...........
..............
..............
...........lL.
llll.......lL.
lll.......lL..
llLL.....lLL..
l.LLLlllLLL...
....LLLLL.....""",
cancel="""
.rr........rr.
rppr......rppr
rpppr....rpppr
.rpppr..rpppr.
..rppprrpppr..
...rpppppprr..
....rppppr....
....rrrrrr....
...rrrrrrrr...
..rrrrRRrrrr..
.rrrrR..Rrrrr.
rrrrR....Rrrrr
RrrR......RrrR
.RR........RR.""",
people="""
....eeeeee....
...eeeeeeee...
...eeaaaaee...
...eaaaaaae...
...eakaakae...
....aaaaaa....
....AaaaaA....
......AA......
...bcccccbb...
..bcccccccbb..
.bccccccccbbb.
.bccccccccbbb.
.bccccccccbbb.
.BBBBBBBBBBBB.""",
time="""
....GggggG....
..GgwwwwwwgG..
.GwwwwYwwwwwG.
.gwwwwYwwwwwg.
gwwwwwYwwwwwwg
gwwwwwYwwwwwwg
gwYwwwYwwwwYwg
gwwwwwYYYYwwwg
gwwwwwwwwwwwwg
gwwwwwwwwwwwwg
.gwwwwwwwwwwg.
.GwwwwYwwwwwG.
..GgwwwwwwgG..
....GggggG....""",
rent="""
......jj......
.....jiij.....
....jiiiij....
...jiiiiiij...
..jiiiiiiiij..
.jiiiiiiiiiij.
jiiwwwwwwwwiij
...wwwLLwww...
...wwLLLLww...
...wwLLwwww...
...wwwLLwww...
...wwwwLLww...
...wwLLLLww...
...WWWLLWWW...""",
payday="""
..............
LllllllllllllL
lHlHHHHHHHHlHl
llHHHmmmmHHHll
lHHHmaaaamHHHl
lHHHmaAAamHHHl
lHHHmaAAamHHHl
llHHHmmmmHHHll
lHlHHHHHHHHlHl
LllllllllllllL
.mmmmmmmmmmmm.
.LllllllllllL.
..mmmmmmmmmm..""",
rush="""
.....LLLL.....
...LlHHHHlL...
..LlCCCCCClL..
..lCCwCCCCCl..
..lCCCCCCCCl..
.LlllllllllllL
LlHHHHHHHHHHlL
lgglHHHHHHlggl
lgglHHHHHHlggl
LllllLLLLllllL
LsssssssssssSL
.LLLLLLLLLLLL.
.YYY......YYY.
.YYY......YYY.""",
goal="""
....rrrrrr....
..rrppppppr...
.rppwwwwwwppr.
.rpwwwwwwwwpr.
rpwwwrrrrwwwpr
rpwwrppppRwwpr
rpwwrpggprwwpr
rrwwrpggrrwwrr
rrwwRrrrrRwwrr
rrwwwRRRRwwwrR
.rrwwwwwwwwrR.
.rrrwwwwwwrrR.
..RrrrrrrrRR..
....RRRRRR....""",
idle="""
cccccccc......
CCCCCCCc......
bbbbCCcb......
...CCcb.......
..CCcb........
.CCcbbbb......
CCCCCCCc.ccccc
bbbbbbbb.CCCCc
..........CCcb
.........CCcb.
.........CCCCc
.........bbbbb""",
alert="""
.....rrrr.....
....rpppprr...
....rpppprr...
....rpppprr...
....rpppprr...
....rrppprr...
.....rpprr....
.....rpprr....
.....rrrrr....
......RRR.....
..............
.....rppr.....
....rpppprr...
.....RrrR.....""",
pause="""
.VVVV....VVVV.
.VvvV....VvvV.
.VvvV....VvvV.
.VvvV....VvvV.
.VvvV....VvvV.
.VvvV....VvvV.
.VvVV....VvVV.
.VvVV....VvVV.
.VVVV....VVVV.
.VVVV....VVVV.
.VVVM....VVVM.
.MMMM....MMMM.""",
resume="""
.ll...........
.lHll.........
.lHHHll.......
.lHHHHHll.....
.lHHHHHHHll...
.lHHHHHHHHHll.
.lHHHHHHHHHHHl
.llllllllllllL
.lllllllllLL..
.lllllllLL....
.lllllLL......
.lllLL........
.lLL..........""",
menu="""
vvvvvvvvvvvvvv
VVVVVVVVVVVVVV
MMMMMMMMMMMMMM
..............
..............
vvvvvvvvvvvvvv
VVVVVVVVVVVVVV
MMMMMMMMMMMMMM
..............
..............
vvvvvvvvvvvvvv
VVVVVVVVVVVVVV
MMMMMMMMMMMMMM""",
mole="""
...W...W...W..
..W...W...W...
...W...W...W..
..............
...FEEEEEEF...
.oFEEfEEEEEFo.
qoFEEEEEfEEFoo
o.oooooooooo.o
oooqoooooooooO
..oqooooooooO.
..oogggggggoO.
...ooooooooO..
....OOOOOOO...""",
bank="""
......LL......
......ll......
......ll......
...LLLllLLL...
....LllllL....
.....LllL.....
uuuuuuLLuuuuuu
uWWWuuuuuuWWWu
uWuuTTTTTTuuWu
uuuuTwTTwTuuuu
uuuuTTwwTTuuuu
uWuuTwTTwTuuWu
uWWWuuuuuuWWWu
tttttttttttttt""",
convert="""
......gg......
.....gggg.....
....gggggg....
...GGGggGGG...
......gg......
......gg......
uuuuuuGGuuuuuu
uWWWuuuuuuWWWu
uWuuTTTTTTuuWu
uuuuTwTTwTuuuu
uuuuTTwwTTuuuu
uWuuTwTTwTuuWu
uWWWuuuuuuWWWu
tttttttttttttt""",
junta="""
......FF......
.ee..FFFF..EE.
eeee.FaaF.EEEE
eaae.aAAa.EAAE
aAAa.ccccbzAAz
rppr.ccccbLllL
pppprccccblllL
pppprccccblllL
xxxxxxxxxxxxxx
ffwwffffffwwff
feeeeeeeeeeeef
ee..........ee
ee..........ee""",
planton="""
wwwwwwwwwwwwww
wrrwrrwrrwrrrw
wwwwwwwwwwwwww
wrrrwrrrwrrwww
wwwwwwwwwwwwww
ssssssffssssss
......ff......
......ff......
oowwooffwwooww
owwoowwoowwoow
wwoowwoowwoowo
.S...ff....S..
.S...ff....S..
SSS..ee...SSS.""",
tarjetazo="""
..............
.gggggggggggg.
ghhhhhhhhhhhgG
YYYYYYYYYYYYYY
ZZZZZZZZZZZZZZ
ggggggggggggGG
gwwggggggggggG
gwwgggggggrroG
ggggggggggrooG
gdddgdddggrroG
gggggggggggggG
.GGGGGGGGGGGG.""",
render="""
..........w...
..........w...
........wwhww.
..........w...
.cccccc...w...
.cCCCCb.......
.cwCwCb.c.c.c.
.cCCCCb.......
.cwCwCb.c...c.
.cCCCCb.......
.cwCwCb.c...c.
.cCCCCb.......
.cCYYCb.c.c.c.
.bbYYbb.......""",
lluvia="""
.....WWWW.....
...WWwwwwWW...
..WwwwwwwwWWW.
.WwwwwwwwwwwwW
WwwwwwwwwwwwwW
WWwwwwwwwwwwWs
sWWWWWWWWWWWss
.ssssssssssss.
..............
..cb..cb..cb..
.cb..cb..cb...
.b...b...b....
...cb..cb..cb.
...b...b...b..""",
obra_eterna="""
......oo......
......qo......
.....qqoo.....
.....qooo.....
.....wwwW.....
....wwwwWW....
....qqoooo....
....qooooo....
...wwwwwWWW...
...wwwwwWWW...
..qqooooooOO..
..qooooooooO..
.OOOOOOOOOOOO.
QQQQQQQQQQQQQQ""",
se_fue_la_luz="""
.rr...gggg....
rppr.ghhhg....
.rpprkhhg.....
..rpprkhg.....
..krpprkg.....
..gkrpprkggg..
..hhkrpprkhg..
..gggkrpprk...
.....gkrppr...
....ghkkrppr..
....ghg.krppr.
...ghg...krppr
...gg.....krr.
...g..........""",
reset="""
.c...ccccc....
.cc.cCCCCCcc..
.cCcCCcccCCCc.
.cCCCcb...cCCc
.cCCCCb....cCb
.ccccccb...cCb
...........cCb
...........cCb
.cb........cCb
.cCb......cCb.
..cCcb..ccCb..
..bcCCccCCb...
...bbccccb....
.....bbb......""",
sound="""
......s....g..
.....ss.g...g.
....sWs..g..g.
VvvsWWs..g...g
VvvWWWs...g..g
VvvWWWs...g..g
VvvWWWs...g..g
VvvWWWs...g..g
VvvWWWs...g..g
VVVsWWs..g...g
....SWs..g..g.
.....Ss.g...g.
......S....g..""",
comida="""
......lHl.....
....rlHwHrl...
...lHgggggHr..
..rHgxgggggxl.
..lgggggxgggg.
.rggxggggggggG
.lggggggggxggG
Hrgggxgggggggd
lggggggggggxGd
.GgxgggxggggGd
.GggggggggGGd.
..ddddddddddd.""",
materiales="""
....qqqqq.....
...qooooooO...
...ooooooOO...
...OOOOOOOQ...
.qqqqqqqqqqqq.
qoooooqoooooOO
ooooooooooooOQ
OOOOOOOOOOOOQQ
.WWWWWWWWWWWW.
qqqqqWqqqqqqqO
oooooWooooooOO
oooooWooooooOQ
OOOOOWOOOOOOQQ""",
varos="""
.....gggg.....
...gghhhhgg...
...GggggggG...
...dGGGGGGd...
...gghhhhgg...
...GggggggG...
.gggdGGGGdggg.
ghhhhgdgghhhhg
GggggGgGgggggG
dGGGGdGdGGGGGd
ghhhhgggghhhhg
GggggGgGgggggG
.dddd.d.ddddd.""",
terrenos="""
.........rr...
.........rrrr.
......ll.rrrrr
....lHHll.rr..
..lHHHHHHlfl..
lHHHHlHHHHfHll
lHlHHHHHHHfHHl
HHHHHHHlHHHHll
eHHHHHHHHHHlee
eeelHHHHHleeEE
EeeeelHleeeEE.
..EeeeeeeEE...
....EeeEE.....
......E.......""")
GOODS=('comida','materiales','varos','terrenos')

def crest(kind):
    cv=Cv(32,32); r={'regios':'blue','poblanos':'red','oaxaquenos':'jaca','veracruzanos':'teal'}[kind]; W,w=C('white',4),C('white',2)
    M,L,D=(C(r,2),C(r,3),C(r,1)) if r!='jaca' else (C(r,2),C(r,3),C(r,1))
    if kind=='regios':
        sh=lambda g:[(16-13+g,3+g),(16-6,3+g),(16,1+g),(16+6,3+g),(16+13-g,3+g),(29-g,17),(25-g,24-g//2),(16,31-g),(7+g,24-g//2),(3+g,17)]
        cv.poly(sh(0),INK); cv.poly(sh(1),W); cv.poly(sh(3),lambda x,y:L if y<10 else M)
        cv.poly([(6,20),(12,11),(14,14),(20,7),(26,20)],INK); cv.poly([(8,20),(12,13),(14,16),(20,9),(25,20)],W); cv.poly([(20,9),(25,20),(20,20),(19,14)],w); cv.rect(6,20,20,1,INK)
        for y,a,b in((21,7,18),(22,7,18),(23,8,16)): cv.h_(a,y,b,D)
        cv.h_(9,22,4,L); cv.h_(16,23,5,L)
    elif kind=='poblanos':
        o=lambda g:[(10,1+g),(22,1+g),(31-g,10),(31-g,22),(22,31-g),(10,31-g),(1+g,22),(1+g,10)]
        cv.poly(o(0),INK); cv.poly(o(1),W); cv.poly(o(3),lambda x,y:L if x+y<22 else M)
        for x in(7,20): cv.rect(x,8,5,17,INK); cv.rect(x+1,9,3,15,W); cv.rect(x+1,7,3,1,INK); cv.px(x+2,6,INK); cv.rect(x+2,12,1,3,D); cv.v_(x+3,9,15,w)
        cv.rect(11,14,10,11,INK); cv.rect(12,15,8,10,W); cv.poly([(12,15),(16,11),(20,15)],INK); cv.rect(15,13,2,2,W); cv.rect(14,19,4,6,D); cv.rect(15,18,2,1,D); cv.h_(7,24,18,INK)
    elif kind=='oaxaquenos':
        h=lambda g:[(16,0+g),(30-g,8),(30-g,24),(16,32-g),(2+g,24),(2+g,8)]
        cv.poly(h(0),INK); cv.poly(h(1),W); cv.poly(h(3),lambda x,y:L if y<13 else M)
        for n,c in((10,INK),(9,W),(6,INK),(5,L),(3,INK),(2,W)):
            for y in range(-n,n+1):
                k=n-abs(y); k=k if n<4 else (k//2)*2+1 if k else 1
                k=min(k,n); cv.rect(16-k,16+y-(0 if y<0 else 1),2*k,1,c) if not(y==0) else None
    else:
        cv.ell(16,16,15.5,15.5,INK); cv.ell(16,16,14.5,14.5,W); cv.ell(16,16,12.5,12.5,lambda x,y:D if y>20+(x//3)%2 else M if y>9 else L)
        def an(c,g):
            cv.ell(16,8,3+g,3+g,c); cv.rect(15-g,10,2+2*g,15,c); cv.rect(11-g,12-g,10+2*g,2+2*g,c)
            for i in range(0,41):
                t=pi*i/40; cv.rect(16+cos(t)*8-1-g,17+sin(t)*7-1-g,2+2*g,2+2*g,c)
            for s_ in(-1,1): cv.poly([(16+s_*8-4-g,19+g),(16+s_*8,13-g),(16+s_*8+4+g,19+g)],c)
        an(INK,1); an(W,0); cv.ell(16,8,1.2,1.2,M)
    return cv
def salsa(k):
    cv=Cv(32,32); r,a,b,steam=(('leaf',3,2,1),('red',2,1,2),('brick',4,3,3))[k]
    if k==2: r,a,b='gold',2,1
    cv.poly([(3,16),(29,16),(26,24),(21,28),(11,28),(6,24)],C('road',1)); cv.poly([(4,17),(9,17),(12,27),(8,25)],C('road',2)); cv.rect(11,28,10,2,C('road',0))
    cv.ell(16,16,13.5,4.6,C('road',3)); cv.ell(16,16,11.5,3.4,C(r,b)); cv.ell(16,16.6,10.5,2.6,C(r,a)); cv.h_(9,15,5,C(r,a+1)); cv.px(20,17,C(r,a+1)); cv.px(15,18,C(r,a+1)); cv.px(23,16,C('white',4))
    for i in range(steam):
        x=16+int((i-(steam-1)/2)*7); [cv.rect(x+(0,1,1,0,-1,-1,0,1)[j],3+j,2,1,C(r,a)) for j in range(8)]
    cv.outline(INK); return cv
def pictures():
    o={}
    for n,rows in ICONS.items(): o[('res_' if n in GOODS else 'icon_')+n]=ico(rows)
    for n in('regios','poblanos','oaxaquenos','veracruzanos'): o['crest_'+n]=crest(n)
    for i,n in enumerate(('verde','roja','habanero')): o['salsa_'+n]=salsa(i)
    return o
def home():
    """The home screen's square: Cibeles at 640x360, with nobody in it who isn't in the game. Alpha says what glows."""
    import scene as Q,taquero,elenco
    from extra import dog
    from vida import tortas,quesas
    from places import casona
    cv=Cv(Q.W,Q.H); cv.p=Q.ground().p.copy(); people=np.zeros((Q.H,Q.W),bool); L=[]
    add=lambda c,a,b,dy=0,d=None,who=False: L.append(((P(a,b)[1] if d is None else d)+Q.CY,len(L),c,P(a,b)[0]+Q.CX,P(a,b)[1]+Q.CY+dy,who))
    for b in Q.B: add(b[0],b[1],b[2],0,(b[1]-b[3]/2+b[2]-b[4]/2)/2)
    for i,(a,b,s,k) in enumerate(Q.TREES): add(tree('leaf' if i in(5,8) else 'jaca',k,s)[0],a,b)
    add(fountain(),0,0,0,6); add(puesto(),98,94); add(tarp('red','white'),98,94,-41,P(98,94)[1]+4); add(metro(),46,152)
    for c,ps in((jardinera(3,'pink'),[(134,60),(60,132),(-126,64)]),(banca(),[(120,112),(118,150)]),(lamp(),LAMPS)):
        for q in ps: add(c,*q)
    add(tortas(),-46,186); add(quesas(),184,-42); add(tarp('blue','teal',44,26),184,-42,-41,P(184,-42)[1]+4)
    for k,ax,d,a,b in(('taxi','a',1,-10,96),('taxi','b',1,-96,8),('pesero','b',-1,14,200),('vocho','a',1,190,-10),('auto','a',-1,-190,12)): add(car(ax,d,k),a,b)
    for w,act,side,k,a,b in(('taquero','idle','SE',0,120,84),('godin','walk','SE',2,56,124),('mirrey','idle','SE',0,150,-2),('barista','idle','S',0,-52,-128),('asambleista','idle','SE',0,-40,140),('foraneo','walk','E',3,196,124),('broker','idle','S',0,100,-62)):
        f=taquero.frames(act,side) if w=='taquero' else elenco.frames(w,act,side); add(f[k%len(f)][0],a,b,0,None,True)
    for d,_,c,x,y,who in sorted(L,key=lambda t:t[:2]):
        old=cv.p.copy(); cv.blit(c,round(x),round(y)); q=old!=cv.p; people[q]=who
    return np.dstack([np.array(PAL,np.uint8)[cv.p],np.where(people,248,tag(cv.p))]).astype(np.uint8)
def act(k):
    """The campaign in four hours of one day: a room on a roof, a pink house, the empty lot, the developer's tower."""
    from places import casona,deco,obra
    from vida import lote
    SKY=[(('gold',4),('gold',3),('brick',4),('pink',3)),(('blue',4),('blue',4),('blue',3),('blue',3)),(('brick',4),('pink',2),('jaca',2),('jaca',1)),(('jaca',2),('jaca',1),('blue',0),('blue',0))][k]
    cv=Cv(168,130)
    for y in range(130):
        t=(1-y/104)*3.2
        for x in range(168): i=max(0,min(3,int(t+((x+y)%2)*.35))); cv.px(x,y,C(*SKY[i]))
    r=random.Random(5+k); x=0
    if k==3: [cv.px(r.randrange(168),r.randrange(34),C('white',4)) for _ in range(26)]
    sx,sy=((146,22),(22,20),(26,40),(24,22))[k]; cv.ell(sx,sy,10,10,C('white',4) if k==3 else C('gold',4)); 
    if k==3: cv.ell(sx+4,sy-3,9,9,C('blue',0))
    while x<168:
        w=r.randrange(8,17); h=r.randrange(12,46); c=(('brick',3),('blue',2),('jaca',1),('ink',1))[k]; cv.rect(x,100-h,w,h,C(*c))
        for i in range(x+1,x+w-1,2):
            for j in range(102-h,96,3):
                if r.random()<(.5 if k>1 else .15): cv.px(i,j,C('gold',3))
        x+=w
    cv.rect(0,96,168,34,C('walk',3 if k<2 else 2 if k==2 else 1)); 
    for y in range(96,130):
        for x in range(168):
            if (x+2*(y-96))%20==0 or (x-2*(y-96))%20==0: cv.px(x,y,C('walk',2 if k<2 else 1 if k==2 else 0))
    b=[vecindad(4,62,56),casona(7,52,52,'pink',2,'white','cafe','jaca'),lote(),deco(2,46,46)][k].crop()
    y0=max(0,b.h-122); dst=Cv(168,130); X=84-b.w//2; Y=126-(b.h-y0); dst.p[Y:126,X:X+b.w]=b.p[y0:]
    cv.blit(dst); return cv
def write(game):
    """Everything is saved six times bigger, so it stays square at any size a button gives it."""
    from PIL import Image
    import os
    D=game+'/assets/render/menu/'; os.makedirs(D,exist_ok=True); lut=np.array(PAL,np.uint8)
    for n,cv in pictures().items(): Image.fromarray(np.dstack([lut[cv.p],np.where(cv.p>0,255,0).astype(np.uint8)])).resize((cv.w*6,cv.h*6),0).save(D+n+'.png',optimize=True)
    for k in range(4): c=act(k); Image.fromarray(lut[c.p]).resize((c.w*2,c.h*2),0).save(D+'act_%d.png'%(k+1),optimize=True)
    Image.fromarray(home(),'RGBA').save(D+'home.png',optimize=True)
def letters(ttf,out):
    """Jersey 15 drawn bigger in its box, so it takes the place of the old sign lettering at the same sizes."""
    from fontTools import subset; from fontTools.ttLib import TTFont
    f=TTFont(ttf); o=subset.Options(); o.flavor='woff2'; o.layout_features=['kern']; o.name_IDs=['*']; q=subset.Subsetter(o); q.populate(unicodes=[*range(32,127),*range(160,256),0x2013,0x2014,0x2018,0x2019,0x201c,0x201d,0x2022,0x2026,0x2212]); q.subset(f)
    cap=f['OS/2'].sCapHeight or f['glyf']['H'].yMax; em=f['head'].unitsPerEm=round(cap/.76)
    for t,a,b in((f['hhea'],'ascent','descent'),(f['OS/2'],'sTypoAscender','sTypoDescender'),(f['OS/2'],'usWinAscent','usWinDescent')): setattr(t,a,round(em*1.02)); setattr(t,b,round(em*(.24 if b=='usWinDescent' else -.24)))
    f['hhea'].lineGap=f['OS/2'].sTypoLineGap=0; f.flavor='woff2'; f.save(out)
if __name__=='__main__' and sys.argv[1]=='--letters': letters(*sys.argv[2:4])
elif __name__=='__main__' and sys.argv[1]!='--ver': write(sys.argv[1])
elif __name__=='__main__':
    from PIL import Image
    ps=pictures(); lut=np.array(PAL,np.uint8); k=5; W=12*(16*k+14); im=Image.new('RGB',(W,1000),(255,243,220)); x=y=8; H=0
    for i,(n,cv) in enumerate(ps.items()):
        s=cv.w*(k if cv.w==16 else 4); 
        if x+s>W: x=8; y+=H+12; H=0
        if (y//110)%2==1 and cv.w==16: im.paste((36,27,63),(x-6,y-6,x+s+6,y+s+6))
        a=np.dstack([lut[cv.p],np.where(cv.p>0,255,0).astype(np.uint8)]); p=Image.fromarray(a).resize((s,s),0); im.paste(p,(x,y),p); x+=s+14; H=max(H,s)
    im.crop((0,0,W,y+H+10)).save(sys.argv[2])
