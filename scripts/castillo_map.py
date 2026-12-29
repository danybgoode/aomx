"""The Chapultepec Castle map: the hill, the monument at its foot, Paseo de la Reforma and the streets of Condesa.
python3 scripts/castillo_map.py            writes game/content/maps/castillo.json
python3 scripts/castillo_map.py --look     prints the board instead

Positions were read from OpenStreetMap (© OpenStreetMap contributors, ODbL) on 2026-12-29 and are kept here in metres
from the castle: n goes north (along the board's x), e goes east (along its y), so the hill is at the back and the city
in front. One tile is 20 metres. The hill and the monument moved 40 to 50 metres so both clubs walk the same, and
streets bend around each home. The board is ours: lots, houses and resources are invented."""
from real_map import Board
W,H=64,48; HX,HY=30,8
b=Board(W,H,lambda n,e:(n-60)/20+32,lambda n,e:(e+190)/20); AV='gsrp'
# --- walks in the woods, laid first so that streets win (n, e) ----------------------------------------------------
b.street([(150,-190),(180,-60),(200,20),(195,150),(130,230),(90,280)],'p',1,'g')                                  # Gran Avenida, around the hill
b.street([(-400,-190),(-335,-50),(-310,100),(-150,200),(-60,270),(30,290)],'p',1,'g')
b.street([(-190,-190),(-170,-40),(-170,150),(-150,200)],'p',1,'g')
b.street([(90,300),(160,340),(290,600)],'p',1,'g')                                                                # Juventud Heroica, out to Reforma
# --- the real streets -------------------------------------------------------------------------------------------
b.street([(-640,180),(-400,290),(-200,385),(-100,420),(250,425),(350,440),(620,470),(780,560)],'a',2,AV)          # Circuito Interior
b.street([(525,-190),(425,100),(385,300),(345,440),(335,600),(360,700),(400,790)],'a',2,AV)                       # Paseo de la Reforma
b.street([(-510,-190),(-440,0),(-420,100),(-250,200),(-50,300),(10,380),(30,500),(60,620),(80,790)],'a',1,AV)     # Constituyentes into Avenida Chapultepec
b.street([(-186,260),(-600,1031)]); b.street([(-60,330),(-275,737)])                                              # Juan de la Barrera, Agustín Melgar
b.street([(-19,543),(-300,790)],'a',1,AV); b.street([(-243,760),(-600,560)],'a',1,AV); b.street([(-163,666),(-600,430)])   # Avenida Veracruz, Avenida Mazatlán, Pachuca
b.street([(300,640),(150,790)])                                                  # Sonora
b.street([(400,170),(538,171),(640,130),(735,60)]); b.street([(400,400),(735,265)])                               # Gandhi, Mariano Escobedo
# --- the hill: a wall of rock and trees with the castle on it ----------------------------------------------------
from math import hypot
for y in range(H):
    for x in range(W):
        if hypot((x+.5-HX)/5.9,(y+.5-HY)/7.2)<1: b.g[y][x]='k'; b.blocked.add((x,y))
b.scenery.append(['castillo',HX,HY])
# --- the monument at its foot: six columns you can walk between ---------------------------------------------------
b.fill(28,20,35,27,'p','gsp')
b.stand('patria',31,23,2)
for x,y in((33,20),(34,21),(35,23)): b.pair('columna','columna',63-x,y)
b.fill(36,24,40,24,'p')
# --- the lake, a few blocks nearer than it is, and the baths of Moctezuma under the hill --------------------------
for x0,y0,x1,y1 in((42,6,50,10),(43,5,49,11)):
    for y in range(y0,y1+1):
        for x in range(x0,x1+1): b.g[y][x]='w'; b.blocked.add((x,y))
for k,(x,y) in enumerate(((44,7),(48,8),(45,10))): b.scenery.append(['lancha_%d'%k,x,y])
for x in(21,22): b.g[18][x]='w'; b.blocked.add((x,18))
b.sidewalks()
b.notches(skip=lambda x,y:b.g[y][x]=='p',kinds='sg')
b.stand('museo_0',43,19,2); b.stand('museo_1',59,9,2)
b.stand('leon',39,29); b.stand('leon',42,29); b.stand('estela',46,27)
b.stand('torre_0',52,24,2); b.stand('torre_1',52,30,2)
src=dict(comida=(14,36),materiales=(2,37),varos=(14,42),terrenos=(3,44))
exp=dict(comida=(21,39),materiales=(24,19),varos=(29,40),terrenos=(8,29))
dis=dict(comida=(12,4),materiales=(19,17),varos=(3,3),terrenos=(29,34))
lots=[(10,20),(18,33),(21,26)]; valets=[(12,20),(18,35),(23,26)]
keep=[p for t in(src,exp,dis) for p in t.values()]+[(11,15),(8,39),(8,41),(5,38),(7,42)]+lots+valets
b.houses(keep,lambda x,y,n:'house_%d'%([0,3,1,2,3,0,2,1][n%8]),lambda x,y:y>30 or x<6)
b.trees(keep,lambda x,y,k:['ahuehuete','tree','jacaranda','ahuehuete'][(x*5+y*3+k)%4],lambda x,y:y<30,4,2,False)
b.trees(keep,lambda x,y,k:['tree','jacaranda'][(x+y+k)%2],lambda x,y:y>=30,5)
# The school visit: a truce at the monument. In ticks of a tenth of a second; it sits in the gaps the city's own surprises leave.
b.happening=dict(id='school_visit',first=3700,every=2400,notice=200,ticks=450,pay_every=20,gates=[])
b.finish('castillo',(29,21,34,26),(5,38),(7,42),(8,39),(8,41),(11,15),lots,valets,src,exp,dis,(32,25))
