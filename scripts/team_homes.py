"""2 v 2 on the maps of real streets: a second pair of homes, at the top of the city, for the friend and the other rival.
They live in game/content/maps/team_homes.json, apart from the maps, so matches of two keep their saves.
python3 scripts/team_homes.py writes it; --look draws where everything went."""
import json,os,sys
from collections import deque
HERE=os.path.dirname(os.path.abspath(__file__))+'/../game/content/maps/'; D=((1,0),(0,1),(-1,0),(0,-1)); KINDS=('comida','materiales','varos','terrenos')
sq=lambda p:[(p[0]+a,p[1]+b) for a in(0,1) for b in(0,1)]
far=lambda a,b:max(abs(a[0]-b[0]),abs(a[1]-b[1]))
def homes(name):
    d=json.load(open(HERE+name+'.json')); m=d['map']; W,H,g=m['width'],m['height'],m['ground']; T=lambda ps:[tuple(p) for p in ps]
    solid={tuple(p) for p in m['blocked_tiles']+m['metro_stations']}|{q for p in m['lots']+m['command_posts'] for q in sq(p)}
    solid|={tuple(p) for t in(d['sources'],d['expansion_sources']) for ps in t.values() for p in ps}
    loose={(p[0]+a,p[1]+b) for ps in m['discovery_sources'].values() for p in ps for a,b in D+((0,0),)}       # these move a step from match to match
    taken=solid|loose|{tuple(p) for p in m['valet_spots']}|{tuple(p) for p in m.get('happening',{}).get('gates',[])}
    x0,y0=m['district_min']; x1,y1=m['district_max']; near=lambda p:x0-3<=p[0]<=x1+3 and y0-3<=p[1]<=y1+3
    mir=lambda p:(W-1-p[0],p[1]); mir2=lambda p:(W-2-p[0],p[1])
    inside=lambda p:1<=p[0]<W-1 and 1<=p[1]<H-1
    free=lambda p,t:inside(p) and p not in t and mir(p) not in t and not near(p)
    street=lambda p:g[p[1]][p[0]] in 'ar'
    def walk(a,s):
        o={a:0}; f=deque(o)
        while f:
            x,y=f.popleft()
            for i,j in D:
                n=(x+i,y+j)
                if 0<=n[0]<W and 0<=n[1]<H and n not in s and n not in o: o[n]=o[x,y]+1; f.append(n)
        return o
    beside=lambda o,p:min(o.get((p[0]+i,p[1]+j),999) for i,j in D)
    base=walk(tuple(m['workers'][0]),solid); want={k:beside(base,d['sources'][k][0]) for k in KINDS}; want2={k:min(24,beside(base,d['expansion_sources'][k][0])) for k in KINDS}
    # Room to live in: with walls or the edge of the map at the door, a cantina and two houses shut the new workers in.
    open_=lambda x,y:sum((a,b) not in solid and inside((a,b)) for a in range(x-6,x+8) for b in range(y-6,y+8)); room0=open_(*m['command_posts'][0])
    best=None
    for y in range(2,16):
        for x in range(2,W//2-9):
            if not all(free(q,taken) and not street(q) for q in sq((x,y))): continue
            ring=[(x+a,y+b) for a in range(-3,5) for b in range(-3,5) if (x+a,y+b) not in sq((x,y))]
            if sum(q in solid or not inside(q) for q in ring)>1 or any(not free(q,taken) for q in ring if far(q,(x,y))<2) or open_(x,y)<room0*.93: continue
            worker,scout=(x+3,y+2),(x+2,y+3)
            if not(free(worker,taken) and free(scout,taken)): continue
            room=[(a,b) for a in range(x-7,x+9) for b in range(y-7,y+9) if all(free(q,taken) for q in sq((a,b)))]
            yard=[p for p in room if 3<=far(p,(x,y))<=5 and far(p,worker)>1 and not set(sq(p))&{worker,scout}]
            if len(room)<46 or not yard: continue
            for barracks in sorted(yard,key=lambda p:(abs(far(p,(x,y))-4),-p[1],p[0]))[:3]:
                t=taken|set(sq((x,y)))|{q for p in[barracks] for q in sq(p)}; s=solid|set(sq((x,y))); s|=set(sq(mir2((x,y)))); o=walk(worker,s); o2=walk(mir(worker),s); put={}; cost=0
                for what,goal in[(('s',k),want[k]) for k in KINDS]+[(('e',k),want2[k]) for k in KINDS]:
                    c=[(abs(beside(o,p)-goal)+.3*(p[1]>24),p) for p in o if free(p,t) and not street(p) and abs(beside(o,p)-beside(o2,mir(p)))<=(0 if what[0]=='s' else 1) and far(p,worker)>2 and min(far(p,q) for q in sq(barracks))>3 and p[0]<W//2-1 and all(far(p,q)>(3 if what[0]=='s' else 4) for q in put.values()) and sum((p[0]+i,p[1]+j) in o for i,j in D)>=3]
                    if not c: cost+=99; break
                    k,p=min(c); put[what]=p; cost+=k*(3 if what[0]=='s' else 1)
                if len(put)<8: continue
                cost+=abs(far((x,y),(0,0))-6)*.2-len(room)*.02
                if best is None or cost<best[0]: best=(cost,(x,y),barracks,worker,scout,put)
    assert best,name+': nowhere to live'
    cost,post,barracks,worker,scout,put=best; two=lambda p:[list(p),list(mir(p))]; two2=lambda p:[list(p),list(mir2(p))]
    out=dict(command_posts=two2(post),barracks_positions=two2(barracks),workers=two(worker),scouts=two(scout),sources={k:two(put['s',k]) for k in KINDS},expansion_sources={k:two(put['e',k]) for k in KINDS})
    # --- the same promises the map makes to the first pair ---
    new={tuple(p) for t in(out['sources'],out['expansion_sources']) for ps in t.values() for p in ps}|{q for p in out['command_posts'] for q in sq(p)}
    assert not new&taken and len(new)==24; s=solid|new; o=[walk(tuple(p),s) for p in out['workers']]
    was=len(walk(tuple(m['workers'][0]),solid)); assert all(len(q)==was-16-8 for q in o),(name,'someone is walled in',was,[len(q) for q in o])
    for t in('sources','expansion_sources'):
        for k,(a,b) in out[t].items(): u,v=beside(o[0],a),beside(o[1],b); print(name,t,k,u,v,'(first home',(want if t=='sources' else want2)[k],')'); assert abs(u-v)<=1
    foe=[beside(o[0],p) for p in(m['command_posts'][1],out['command_posts'][1])]; print(name,'post',post,'open ground',open_(*post),'first home',room0,'to the rivals',foe,'to the friend',beside(o[0],m['command_posts'][0]))
    if '--look' in sys.argv:
        t=[[{'g':' ','s':'-','a':'=','r':'=','p':':'}.get(c,'.') for c in r] for r in g]
        for q in solid: t[q[1]][q[0]]='#'
        for ch,ps in(('B',[q for p in out['command_posts'] for q in sq(p)]),('b',[q for p in out['barracks_positions'] for q in sq(p)]),('o',out['workers']+out['scouts']),('$',[p for v in out['sources'].values() for p in v]),('E',[p for v in out['expansion_sources'].values() for p in v])):
            for q in ps: t[q[1]][q[0]]=ch
        print('\n'.join('%2d '%y+''.join(r) for y,r in enumerate(t[:32])))
    return out
if __name__=='__main__':
    o={n:homes(n) for n in('insurgentes','estadio','castillo','xochimilco')}
    if '--look' not in sys.argv: json.dump(o,open(HERE+'team_homes.json','w'),separators=(',',':'))
