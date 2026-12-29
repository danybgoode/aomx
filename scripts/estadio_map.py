"""The University Stadium map: the 1952 stadium, Avenida Insurgentes and the middle of Ciudad Universitaria.
python3 scripts/estadio_map.py            writes game/content/maps/estadio.json
python3 scripts/estadio_map.py --look     prints the board instead

Positions were read from OpenStreetMap (© OpenStreetMap contributors, ODbL) on 2026-12-29 and are kept here in metres
from the middle of the pitch: n goes north (along the board's x), e goes east (along its y), so the stadium is at the
back and the campus in front of it. One tile is 20 metres. The board is ours: lots, buildings and resources are invented."""
from real_map import Board
W,H=64,48; CX,CY=32,10
b=Board(W,H,lambda n,e:n/20+CX,lambda n,e:e/20+CY); AV='gsr'
# --- the real streets (n, e) ------------------------------------------------------------------------------------
b.street([(640,212),(420,222),(200,232),(0,262),(-200,280),(-400,322),(-640,362)],'a',2,AV)                       # Insurgentes Sur
b.street([(590,-210),(590,770)],'a',1,AV)                                                                         # Revolución and Universidad, on the way to Copilco
b.street([(-550,-210),(-550,230),(-490,420),(-520,500),(-640,540)],'a',1,AV)                                      # Circuito Zona Deportiva and Circuito Exterior
b.street([(640,-110),(350,-110)]); b.street([(350,-210),(350,0),(300,110),(240,200)])                             # the stadium's own ring road
b.street([(-290,-210),(-310,20),(-270,130),(-200,215),(-190,260)])
b.street([(300,300),(330,520),(360,770)]); b.street([(-165,300),(-150,520),(-165,770)])                           # Circuito Escolar, both arms
# --- the stadium: a bowl you can walk into by three tunnels ------------------------------------------------------
ring=[(x,y) for y in range(H) for x in range(W) if ((x+.5-CX)/8.4)**2+((y+.5-CY)/8.2)**2<1]
hole=lambda x,y:((x+.5-CX)/4.9)**2+((y+.5-CY)/4.4)**2<1
for x,y in ring:
    gate=(y in(CY-1,CY) and True) or (x in(CX-1,CX) and y>CY)
    b.g[y][x]=('v' if 28<=x<=35 and 7<=y<=12 else 't') if hole(x,y) else 'p' if gate else 'g'
    if not hole(x,y) and not gate: b.blocked.add((x,y))
b.scenery.append(['stadium',CX-6,CY-4])
b.fill(CX-2,19,CX+1,21,'p')                                                                                       # the esplanade, down to the avenue
# --- the campus ---------------------------------------------------------------------------------------------------
b.fill(27,29,41,34,'p'); b.fill(28,38,45,47,'k'); b.fill(36,37,36,47,'p','gk'); b.fill(28,43,45,43,'p','gk')                                                                  # the esplanade of Rectoría; Las Islas, the great lawn
b.sidewalks()
b.notches(skip=lambda x,y:b.g[y][x]=='p',kinds='sg')
b.stand('rectoria',33,30,2); b.stand('biblioteca',39,34,2); b.stand('facultad_1',27,32,2)                         # where they are; the last one is the art museum
for x in range(33,37): b.put(x,36,'w','gsp'); b.blocked.add((x,36))                                               # the mirror of water beside Rectoría
for y in(37,41,45): b.stand('facultad_%d'%(y//4%2),26,y,2); b.stand('facultad_%d'%((y//4+1)%2),44,y,2)
for y in range(44,46):
    for x in range(16,21): b.put(x,y,'w'); b.blocked.add((x,y))                                                   # the Olympic pool, one block nearer than it is
b.fill(15,43,21,46,'p'); b.fill(16,34,20,37,'v'); b.fill(9,21,14,23,'v','g')
src=dict(comida=(13,38),materiales=(4,34),varos=(13,42),terrenos=(4,30))
exp=dict(comida=(21,39),materiales=(22,17),varos=(30,42),terrenos=(5,16))
dis=dict(comida=(10,8),materiales=(20,9),varos=(3,3),terrenos=(29,26))
lots=[(12,16),(19,30),(22,18)]; valets=[(14,16),(19,32),(24,18)]
keep=[p for t in(src,exp,dis) for p in t.values()]+[(3,12),(8,39),(8,41),(5,38),(7,42)]+lots+valets
b.houses(keep,lambda x,y,n:'house_%d'%([0,3,1,2,3,0,2,1][n%8]) if x>47 or y<20 else 'facultad_%d'%(n//2%2),lambda x,y:x<21 and not 21<=y<=25 and (y<30 or x<10))
b.trees(keep,lambda x,y,k:['tree','jacaranda','roca'][(x*5+y*3+k)%3],lambda x,y:x<27 or y>36,5)
b.trees(keep,lambda x,y,k:['roca','roca','tree'][(x+y+k)%3],lambda x,y:x<27 or y>21,3,2,False)
for x,y in((31,40),(38,45),(40,39),(34,46),(29,46),(33,39),(42,41),(39,41),(33,44),(42,46),(29,41)): b.stand(['tree','jacaranda'][(x+y)%2],x,y)                   # Las Islas has shade
# Match day: the fans plug the middle of each tunnel. In ticks of a tenth of a second; it sits in the gaps the city's own surprises leave.
b.happening=dict(id='match_day',first=3700,every=2400,notice=200,ticks=450,pay_every=20,gates=[[25,9],[25,10],[38,9],[38,10],[31,15],[32,15]])
b.finish('estadio',(29,7,34,12),(5,38),(7,42),(8,39),(8,41),(3,12),lots,valets,src,exp,dis,(31,12))
