"""The Xochimilco map: the docks of Nativitas between two canals, the chinampas behind them and the streets in front.
python3 scripts/xochimilco_map.py            writes game/content/maps/xochimilco.json
python3 scripts/xochimilco_map.py --look     prints the board instead

The shape was read from OpenStreetMap (© OpenStreetMap contributors, ODbL) on 2026-12-31: the canals that meet above the
Nativitas docks, the two that run down either side of them, and the avenue in front. North is up and a tile is about 20
metres. The canals were straightened so that both clubs walk the same. The bridges, lots, houses and resources are ours.
Everybody crosses on the bridges. Only the Veracruzanos' trajinera takes the water, so every canal tile touches land:
whoever is not afloat can always reach her."""
from real_map import Board,D
W,H=64,48; b=Board(W,H,lambda x,y:x,lambda x,y:y); mir=lambda p:(W-1-p[0],p[1])
def both(pts,c,wide=1,over='gs'):
    """The left half of the city, and the same seen in a mirror."""
    before=[r[:] for r in b.g]; b.street(pts,c,wide,over)
    for y in range(H):
        for x in range(W):
            if b.g[y][x]!=before[y][x] and x<W//2: b.put(W-1-x,y,c,over)
def fill(x0,y0,x1,y1,c,over='gs'): b.fill(x0,y0,x1,y1,c,over); b.fill(W-1-x1,y0,W-1-x0,y1,c,over)
# --- the canals, two tiles wide ----------------------------------------------------------------------------------
both([(0,15),(9,18),(18,20),(24,22),(31.9,25)],'w',2)                          # Canal de Nativitas, and Apatlaco across from it
both([(24.2,22),(24.2,41.9)],'w',2)                                            # down either side of the docks
both([(28,23),(26,12),(21,0)],'w',2)                                           # north, into the chinampas
# --- the bridges ---------------------------------------------------------------------------------------------------
fill(8,12,9,24,'b','w'); fill(18,17,19,25,'b','w'); fill(19,7,30,8,'b','w'); fill(24,31,25,32,'b','w'); b.fill(31,22,32,28,'b','w')
# --- the streets in front --------------------------------------------------------------------------------------------
b.street([(0,44),(63.9,44)],'a',2)                                             # Avenida Nuevo León
both([(0,31),(23,31)],'r'); both([(15,23),(15,43)],'r'); both([(4,24),(5,31)],'r')
b.fill(28,28,35,35,'p'); b.fill(31,36,32,43,'p'); b.fill(26,31,37,32,'p')      # the landing stage and the walk down to it
# --- moored boats: along the docks, which leaves one lane open ------------------------------------------------------------
bays=[]
for y in(28,36,39):
    for x in(25,W-1-25):                                                       # the same lane seen in the mirror, or one club sails closer to home
        for j in(0,1): b.g[y+j][x]='w'; bays.append((x,y+j))
        b.scenery.append(['trajinera_%d'%((y+x)%3),x,y+1])
b.blocked|=set(bays)
b.sidewalks()
canals={(x,y) for y in range(H) for x in range(W) if b.g[y][x]=='w'}-set(bays)
# Where canals meet there is a tile in the middle that no one could reach from land: that one is full of water lilies.
land=lambda x,y:0<=x<W and 0<=y<H and (x,y) not in canals and (x,y) not in b.blocked
while True:
    far=sorted(p for p in canals if not any(land(p[0]+i,p[1]+j) for i,j in D))
    if not far: break
    p=far[0]
    for q in{p,mir(p)}: canals.discard(q); b.stand('lirio_%d'%((q[0]+q[1])%2),*q)
b.blocked|=canals
src=dict(comida=(12,34),materiales=(2,33),varos=(12,41),terrenos=(2,42))
exp=dict(comida=(20,28),materiales=(4,20),varos=(20,41),terrenos=(12,13))
dis=dict(comida=(5,6),materiales=(17,14),varos=(29,15),terrenos=(29,38))
lots=[(10,27),(20,34),(14,8)]; valets=[(12,27),(22,34),(16,8)]
home=dict(post=(5,37),barracks=(9,38),workers=(8,36),scouts=(7,40),metro=(19,43))
keep=[p for t in(src,exp,dis) for p in t.values()]+list(home.values())+lots+valets
# --- chinampas: beds of cempasúchil and poinsettias, two rows each and a path between -----------------------------------
for y in range(1,23):
    for x in range(W//2):
        if b.g[y][x]=='g' and y%4 in(1,2) and x%7<5 and b.g[y][W-1-x]=='g' and not any(max(abs(x-p[0]),abs(y-p[1]))<2 for p in keep) and not any(b.g[y+j][x+i] in 'wb' for i in(-1,0,1) for j in(-1,0,1) if 0<=x+i<W): b.g[y][x]=b.g[y][W-1-x]='c'
wet=lambda x,y:any(0<=x+i<W and 0<=y+j<H and b.g[y+j][x+i]=='w' for i,j in D)
b.trees(keep,lambda x,y,k:'ahuejote',lambda x,y:y<42 and not 26<=x<=37 and wet(x,y) and b.g[y][x]!='b' and not any(0<=y+j<H and b.g[y+j][x+i]=='b' for i in(-2,-1,0,1,2) for j in(-2,-1,0,1,2) if 0<=x+i<W),3,1,False)
b.houses(keep,lambda x,y,n:'house_%d'%([0,3,1,2,3,0,2,1][n%8]),lambda x,y:y>22 and x<23)
b.trees(keep,lambda x,y,k:['tree','jacaranda'][(x+y+k)%2],lambda x,y:y>=24 and x<23,5)
b.canals=sorted(map(list,canals))
# The giant axolotl is from here. It walks the strip between the canals, which is as far from one home as from the other.
b.happening=dict(id='axolotl',first=3700,every=2400,notice=200,ticks=48*7+160,step_ticks=7,dry_ticks=160,lane=[[31,0],[32,47]],gates=[])
b.finish('xochimilco',(29,29,34,34),home['post'],home['barracks'],home['workers'],home['scouts'],home['metro'],lots,valets,src,exp,dis,(32,33))
