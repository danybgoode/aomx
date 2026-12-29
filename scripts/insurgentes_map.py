"""The Insurgentes map: the real streets of Roma Norte around the Glorieta de los Insurgentes, on the board's grid.
python3 scripts/insurgentes_map.py            writes game/content/maps/insurgentes.json
python3 scripts/insurgentes_map.py --look     prints the board instead

Street positions were read from OpenStreetMap (© OpenStreetMap contributors, ODbL) on 2026-12-28 and are kept here in
metres from the middle of the roundabout, turned 13 degrees so the Roma grid runs along the board: u goes east along
Durango, v goes south along Orizaba. One tile is 20 metres. The board is ours: lots, houses and resources are invented."""
import json,sys,os
from collections import deque
W,H,M=64,48,20
X=lambda u:u/M+32
Y=lambda v:v/M+14
g=[['g']*W for _ in range(H)]
def put(x,y,c,over='gs'):
    if 0<=x<W and 0<=y<H and g[y][x] in over: g[y][x]=c
def street(pts,c='r',wide=1,over='gs'):
    """A line through real points, one tile wide or more, always joined side to side so people and trucks can follow it."""
    last=None
    for (a,b),(d,e) in zip(pts,pts[1:]):
        x0,y0,x1,y1=X(a),Y(b),X(d),Y(e); n=int(max(abs(x1-x0),abs(y1-y0))*8)+1
        for i in range(n+1):
            x,y=int((x0+(x1-x0)*i/n)//1),int((y0+(y1-y0)*i/n)//1)
            cells=[(x,y)]+([(last[0],y)] if last and x!=last[0] and y!=last[1] else [])
            for p,q in cells:
                for k in range(wide):
                    # Wide avenues grow across the way they run.
                    put(*((p+k,q) if abs(y1-y0)>abs(x1-x0) else (p,q+k)),c,over)
            last=(x,y)
# --- the real grid, west to east and north to south (metres) -----------------------------------------------------
NS=dict(valladolid=(-621,-20,700),medellin=(-440,0,700),monterrey=(-275,0,700),tonala=(-111,185,700),jalapa=(63,60,700),orizaba=(205,0,700),cordoba=(330,0,700),merida=(449,0,700),frontera=(612,0,700))
EW=dict(puebla=(109,-640,640),sinaloa=(184,-640,-70),durango=(303,-640,640),colima=(449,-640,640),tabasco=(541,-640,640))
for u,a,b in NS.values(): street([(u,a),(u,b)])
for v,a,b in EW.values(): street([(a,v),(b,v)])
# Juárez, north of Chapultepec, has its own grid, turned another 13 degrees.
street([(-765,-76),(537,-387)]); street([(-293,-77),(705,-315)])                                      # Londres, Liverpool
street([(-124,-20),(-228,-493)]); street([(201,-20),(101,-442)]); street([(330,-20),(265,-300)]); street([(450,-20),(385,-300)])
street([(-470,-20),(-560,-300)])
AV='gsr'
street([(-282,-20),(-374,-445)],'a',2,AV)                                                             # Florencia
street([(-275,0),(-275,700)],'a',1,AV)                                                                # Monterrey
street([(-640,-20),(639,-20)],'a',2,AV)                                                               # Chapultepec
street([(-53,20),(-425,290),(-700,455)],'a',2,AV)                                                     # Oaxaca, through Cibeles
street([(-35,60),(-355,620),(-400,700)],'a',2,AV)                                                     # Insurgentes Sur
street([(49,-60),(205,-300)],'a',2,AV)                                                                # Insurgentes Centro
for y in(44,46):
    for x in range(W): put(x,y,'a',AV)
for x in range(W):
    if g[45][x] in 'gs': g[45][x]='m'                                                                 # the promenade of Álvaro Obregón
    elif g[45][x]=='r': g[45][x]='a'
for x in range(31,33):                                                                                # Génova, for walking only
    for y in range(0,10): put(x,y,'s','g')
def ring(cx,cy,r,road):
    """A roundabout: island of radius r, road around it."""
    for y in range(H):
        for x in range(W):
            d=((x+.5-cx)**2+(y+.5-cy)**2)**.5
            if d<r: g[y][x]='p'
            elif d<road: g[y][x]='a'
ring(32,14,3.2,4.75)                                                                                  # Glorieta de los Insurgentes
ring(11,29,1.6,3.3)                                                                                   # Cibeles
for y in range(26,33):                                                                                # Plaza Río de Janeiro
    for x in range(39,46): g[y][x]='r' if x in(39,45) or y in(26,32) else 's' if x==42 or y==29 else 'k'
# sidewalks along every street
for y in range(H):
    for x in range(W):
        if g[y][x]=='g' and any(0<=x+a<W and 0<=y+b<H and g[y+b][x+a] in 'ar' for a,b in((1,0),(-1,0),(0,1),(0,-1))): g[y][x]='s'
road=lambda x,y:0<=x<W and 0<=y<H and g[y][x] in 'ar'
# Slanted avenues and roundabouts: a notch between two road tiles is half road. side: 0 +x+y, 1 +y-x, 2 -x-y, 3 -y+x
D=((1,0),(0,1),(-1,0),(0,-1)); halves=[]
near_square=lambda x,y:any(((x+.5-cx)**2+(y+.5-cy)**2)**.5<r for cx,cy,r in((32,14,6.2),(11,29,4.6)))
def slanted(x,y,s):
    # Two steps of the same staircase, one on each side of this notch.
    (a,b),(c,d)=D[s],D[(s+1)%4]
    return not road(x+a-c,y+b-d) or not road(x+c-a,y+d-b)
for y in range(H):
    for x in range(W):
        if g[y][x] in 'sgp':
            sides=[s for s in range(4) if road(x+D[s][0],y+D[s][1]) and road(x+D[(s+1)%4][0],y+D[(s+1)%4][1])]
            avenue=[s for s in sides if g[y+D[s][1]][x+D[s][0]]=='a' and g[y+D[(s+1)%4][1]][x+D[(s+1)%4][0]]=='a']
            if len(sides)==1 and avenue and not(g[y][x]=='p' and x<20) and (slanted(x,y,sides[0]) or near_square(x,y)): halves.append([x,y,sides[0]])
# --- the game on top, the same distance from both homes ----------------------------------------------------------
mir=lambda p:[W-1-p[0],p[1]]; mir2=lambda p:[W-2-p[0],p[1]]; two=lambda p:[p,mir(p)]; two2=lambda p:[p,mir2(p)]
scenery=[['station',31,13],['cibeles',10,28],['brujas',46,27]]
blocked=set()
for _,x,y in scenery: blocked|={(x+i,y+j) for i in(0,1) for j in(0,1)}
scenery.append(['statue',42,29]); blocked.add((42,29))
for x in(2,4,6,8,12,14,20,22,24,28,30):
    for q in(x,W-1-x):
        if g[45][q]=='m': scenery.append([['tree','jacaranda','jacaranda'][x//2%3],q,45]); blocked.add((q,45))
for q in((40,27),(44,27),(40,31),(44,31),(41,30),(43,28)): scenery.append([['tree','jacaranda'][(q[0]+q[1])%2],*q]); blocked.add(q)
src=dict(comida=(13,38),materiales=(4,34),varos=(13,42),terrenos=(4,30))
exp=dict(comida=(24,37),materiales=(22,17),varos=(29,42),terrenos=(5,16))
dis=dict(comida=(8,8),materiales=(21,10),varos=(7,3),terrenos=(29,26))
lots=[(13,17),(22,34),(29,21)]; valets=[(15,17),(22,36),(29,23)]
# Closed houses fill the blocks where both halves of the city have room, and leave a way round.
keep=[tuple(p) for t in(src,exp,dis) for p in t.values()]+[(3,12),(8,39),(8,41)]+lots+valets
def room(x,y):
    q=[(x+a,y+b) for a in(-1,0,1,2) for b in(-1,0,1,2)]; inner=[(x+a,y+b) for a in(0,1) for b in(0,1)]
    return all(0<=a<W and 0<=b<H and (a,b) not in blocked for a,b in q) and all(g[b][a] in 'gs' for a,b in inner) and sum(g[b][a]=='g' for a,b in inner)>=2
for y in range(1,H-2):
    for x in range(1,W//2-2):
        if room(x,y) and room(W-2-x,y) and (y<34 or x>14) and all(max(abs(x-a),abs(y-b))>3 for a,b in keep) and not any(n.startswith('house') and abs(x-a)<5 and abs(y-b)<4 for n,a,b in scenery):
            for k,a in enumerate((x,W-2-x)): scenery.append(['house_%d'%([0,3,1,2,3,0,2,1][(len(scenery)//2*3+k)%8]),a,y]); blocked|={(a+i,y+j) for i in(0,1) for j in(0,1)}
# Roma is a leafy place: single trees where a block still has a free corner.
for y in range(1,H-1):
    for x in range(1,W//2-1):
        near=lambda a,b:all((a+i,b+j) not in blocked and g[b+j][a+i]!='a' for i in(-1,0,1) for j in(-1,0,1)) and g[b][a]=='g' and any(g[b+j][a+i]=='s' for i,j in D)
        if near(x,y) and near(W-1-x,y) and all(max(abs(x-a),abs(y-b))>2 for a,b in keep) and (y<34 or x>11) and not any(n in('tree','jacaranda') and abs(x-a)<5 and abs(y-b)<5 for n,a,b in scenery):
            for k,a in enumerate((x,W-1-x)): scenery.append([['jacaranda','tree'][(x+y+k)%2],a,y]); blocked.add((a,y))
m=dict(width=W,height=H,ground=[''.join(r) for r in g],halves=halves,scenery=scenery,blocked_tiles=sorted(map(list,blocked)),elevated_tiles=[],cliff_tiles=[],
    metro_stations=two([3,12]),lots=[q for p in lots for q in two2(list(p))],valet_spots=[q for p in valets for q in two(list(p))],
    district_min=[29,11],district_max=[34,16],resource_positions=two(list(src['varos'])),resource_amount=80,
    command_posts=two2([5,38]),workers=two([8,39]),scouts=two([8,41]),barracks_positions=two2([7,42]),ai_district_target=[31,16],
    discovery_sources={k:two(list(p)) for k,p in dis.items()})
# Emos against punks, 2008: both crowds came to this roundabout for a fight and the singers from the Metro ended it.
m['happening']=dict(id='emos_punks',first=3700,every=2400,notice=200,ticks=450,pay_every=20,gates=[])
bici=json.load(open(os.path.join(os.path.dirname(__file__),'../game/content/maps/la_roma_medium.json')))['units']
out=dict(id='insurgentes',map=m,sources={k:two(list(p)) for k,p in src.items()},expansion_sources={k:two(list(p)) for k,p in exp.items()},units=bici)
# --- is it fair, and does everything stand where it can? ----------------------------------------------------------
bad=[]
def say(ok,t):
    if not ok: bad.append(t)
taken={}
def stand(p,what,roads=False):
    p=tuple(p); say(p not in blocked,f'{what} {p} is on a wall'); say(p not in taken,f'{what} {p} is on {taken.get(p)}'); say(roads or g[p[1]][p[0]] not in 'ar',f'{what} {p} is on the street'); taken[p]=what
for i,(_,x,y) in enumerate(scenery):
    if scenery[i][0].startswith(('house','brujas')):
        for a in(0,1):
            for b in(0,1): say(g[y+b][x+a] not in 'ar',f'{scenery[i]} is on the street at {x+a},{y+b}')
square=lambda p:[(p[0]+a,p[1]+b) for a in(0,1) for b in(0,1)]
for p in m['command_posts']+m['barracks_positions']:
    for q in square(p): stand(q,'building',p in m['barracks_positions'])
for p in m['lots']:
    for q in square(p): stand(q,'lot')
for n,t in(('source',out['sources']),('expansion',out['expansion_sources']),('discovery',m['discovery_sources'])):
    for k,ps in t.items():
        for p in ps: stand(p,n+' '+k)
for p in m['metro_stations']: stand(p,'metro')
for p in m['workers']+m['scouts']+m['valet_spots']: stand(p,'person',True)
solid=blocked|{tuple(p) for t in(out['sources'],out['expansion_sources'],m['discovery_sources']) for ps in t.values() for p in ps}|{tuple(p) for p in m['metro_stations']}|{q for p in m['lots']+m['command_posts'] for q in square(p)}
def walk(a):
    d={tuple(a):0}; f=deque(d)
    while f:
        x,y=f.popleft()
        for i,j in D:
            n=(x+i,y+j)
            if 0<=n[0]<W and 0<=n[1]<H and n not in solid and n not in d: d[n]=d[x,y]+1; f.append(n)
    return d
far=[walk(p) for p in m['workers']]; beside=lambda d,p:min((d.get((p[0]+i,p[1]+j),999) for i,j in D))
for n,t in(('start',out['sources']),('expansion',out['expansion_sources']),('discovery',m['discovery_sources'])):
    for k,ps in t.items():
        a,b=beside(far[0],ps[0]),beside(far[1],ps[1]); print(n,k,a,b); say(abs(a-b)<=1,f'{n} {k} is unfair: {a} against {b}')
a,b=[min(d.get((x,y),999) for x in range(29,35) for y in range(11,17)) for d in far]; print('roundabout',a,b); say(abs(a-b)<=1,'the roundabout is unfair')
say(all(len(d)==W*H-len(solid) for d in far),'someone is walled in: %d of %d'%(len(far[0]),W*H-len(solid)))
if '--look' in sys.argv:
    s=[r[:] for r in g]
    for x,y in blocked: s[y][x]='#'
    for p in taken: s[p[1]][p[0]]={'s':'$','e':'E','d':'D','l':'L','m':'M','b':'B','p':'o'}[taken[p][0]]
    print('\n'.join(''.join(r).translate(str.maketrans('gsarkmp','  =-,;:')) for r in s)); print(len(halves),'halves')
print('\n'.join('BAD '+b for b in bad) or 'fair')
if bad: sys.exit(1)
if '--look' not in sys.argv: json.dump(out,open(os.path.join(os.path.dirname(__file__),'../game/content/maps/insurgentes.json'),'w'),separators=(',',':'))
