"""What every map of real streets shares: drawing streets on the grid, filling blocks, and refusing a board that isn't fair.
Used by estadio_map.py and later ones; insurgentes_map.py came first and keeps its own copy.
Street positions are read from OpenStreetMap (© OpenStreetMap contributors, ODbL). Lots, houses and resources are invented."""
import json,sys,os
from collections import deque
HERE=os.path.dirname(os.path.abspath(__file__)); D=((1,0),(0,1),(-1,0),(0,-1))
square=lambda p:[(p[0]+a,p[1]+b) for a in(0,1) for b in(0,1)]
class Board:
    """g: grass, s: sidewalk, a: avenue, r: side street, p: plaza, m: middle of a boulevard, k: garden, v: playing field, t: running track, w: water, b: bridge, c: flower beds."""
    def __init__(s,w,h,x,y):
        s.W,s.H,s.X,s.Y=w,h,x,y; s.g=[['g']*w for _ in range(h)]; s.blocked=set(); s.scenery=[]; s.halves=[]
    def put(s,x,y,c,over='gs'):
        if 0<=x<s.W and 0<=y<s.H and s.g[y][x] in over: s.g[y][x]=c
    def street(s,pts,c='r',wide=1,over='gs'):
        """A line through real points, one tile wide or more, always joined side to side so people and trucks can follow it."""
        last=None
        for p,q in zip(pts,pts[1:]):
            x0,y0,x1,y1=s.X(*p),s.Y(*p),s.X(*q),s.Y(*q); n=int(max(abs(x1-x0),abs(y1-y0))*8)+1
            for i in range(n+1):
                x,y=int((x0+(x1-x0)*i/n)//1),int((y0+(y1-y0)*i/n)//1)
                for u,v in [(x,y)]+([(last[0],y)] if last and x!=last[0] and y!=last[1] else []):
                    for k in range(wide): s.put(*((u+k,v) if abs(y1-y0)>abs(x1-x0) else (u,v+k)),c,over)
                last=(x,y)
    def fill(s,x0,y0,x1,y1,c,over='gs'): [s.put(x,y,c,over) for y in range(y0,y1+1) for x in range(x0,x1+1)]
    def road(s,x,y): return 0<=x<s.W and 0<=y<s.H and s.g[y][x] in 'ar'
    def sidewalks(s):
        for y in range(s.H):
            for x in range(s.W):
                if s.g[y][x]=='g' and any(s.road(x+a,y+b) for a,b in D): s.g[y][x]='s'
    def notches(s,skip=lambda x,y:False,kinds='sg'):
        """Slanted streets: a notch between two road tiles is half road. side: 0 +x+y, 1 +y-x, 2 -x-y, 3 -y+x"""
        for y in range(s.H):
            for x in range(s.W):
                if s.g[y][x] not in kinds or skip(x,y) or (x,y) in s.blocked: continue
                sides=[q for q in range(4) if s.road(x+D[q][0],y+D[q][1]) and s.road(x+D[(q+1)%4][0],y+D[(q+1)%4][1])]
                if len(sides)!=1: continue
                q=sides[0]; (a,b),(c,d)=D[q],D[(q+1)%4]
                if s.g[y+b][x+a]==s.g[y+d][x+c] and (not s.road(x+a-c,y+b-d) or not s.road(x+c-a,y+d-b)): s.halves.append([x,y,q])
    def stand(s,kind,x,y,wide=1):
        s.scenery.append([kind,x,y]); s.blocked|={(x+i,y+j) for i in range(wide) for j in range(wide)}
    def pair(s,left,right,x,y,wide=1): s.stand(left,x,y,wide); s.stand(right,s.W-wide-x,y,wide)
    def houses(s,keep,names,where=lambda x,y:True,apart=(5,4),far=3):
        """Closed houses fill the blocks where both halves of the city have room, and leave a way round."""
        def room(x,y):
            q=[(x+a,y+b) for a in(-1,0,1,2) for b in(-1,0,1,2)]
            return all(0<=a<s.W and 0<=b<s.H and (a,b) not in s.blocked for a,b in q) and all(s.g[b][a] in 'gsk' for a,b in square((x,y))) and sum(s.g[b][a] in 'gk' for a,b in square((x,y)))>=2
        n=0; put=[]
        for y in range(1,s.H-2):
            for x in range(1,s.W//2-2):
                if where(x,y) and room(x,y) and room(s.W-2-x,y) and all(max(abs(x-a),abs(y-b))>far for a,b in keep) and not any(abs(x-a)<apart[0] and abs(y-b)<apart[1] for a,b in put):
                    s.stand(names(x,y,n),x,y,2); s.stand(names(s.W-2-x,y,n+1),s.W-2-x,y,2); put.append((x,y)); n+=2
    def trees(s,keep,names,where=lambda x,y:True,apart=5,far=2,kerb=True):
        put=[]
        for y in range(1,s.H-1):
            for x in range(1,s.W//2-1):
                near=lambda a,b:all((a+i,b+j) not in s.blocked and s.g[b+j][a+i]!='a' for i in(-1,0,1) for j in(-1,0,1)) and s.g[b][a] in 'gk' and (not kerb or any(s.g[b+j][a+i]=='s' for i,j in D))
                if where(x,y) and near(x,y) and near(s.W-1-x,y) and all(max(abs(x-a),abs(y-b))>far for a,b in keep) and not any(abs(x-a)<apart and abs(y-b)<apart for a,b in put):
                    s.stand(names(x,y,0),x,y); s.stand(names(s.W-1-x,y,1),s.W-1-x,y); put.append((x,y))
    def finish(s,ident,district,post,barracks,workers,scouts,metro,lots,valets,start,expansion,discovery,target):
        """The game on top, the same distance from both homes; then the checks; then the file."""
        W,H,g=s.W,s.H,s.g; mir=lambda p:[W-1-p[0],p[1]]; mir2=lambda p:[W-2-p[0],p[1]]; two=lambda p:[list(p),mir(p)]; two2=lambda p:[list(p),mir2(p)]
        m=dict(width=W,height=H,ground=[''.join(r) for r in g],halves=s.halves,scenery=s.scenery,blocked_tiles=sorted(map(list,s.blocked)),elevated_tiles=[],cliff_tiles=[],
            metro_stations=two(metro),lots=[q for p in lots for q in two2(p)],valet_spots=[q for p in valets for q in two(p)],district_min=list(district[:2]),district_max=list(district[2:]),**({'happening':s.happening} if getattr(s,'happening',None) else {}),**({'canal_tiles':s.canals} if getattr(s,'canals',None) else {}),
            resource_positions=two(start['varos']),resource_amount=80,command_posts=two2(post),workers=two(workers),scouts=two(scouts),barracks_positions=two2(barracks),ai_district_target=list(target),
            discovery_sources={k:two(p) for k,p in discovery.items()})
        units=json.load(open(HERE+'/../game/content/maps/la_roma_medium.json'))['units']
        out=dict(id=ident,map=m,sources={k:two(p) for k,p in start.items()},expansion_sources={k:two(p) for k,p in expansion.items()},units=units)
        bad=[]; taken={}
        def say(ok,t):
            if not ok: bad.append(t)
        def stand(p,what,roads=False):
            p=tuple(p); say(p not in s.blocked,f'{what} {p} is on a wall'); say(p not in taken,f'{what} {p} is on {taken.get(p)}'); say(roads or g[p[1]][p[0]] not in 'ar',f'{what} {p} is on the street'); taken[p]=what
        for x,y in s.blocked: say(g[y][x] not in 'ar',f'something stands on the street at {x},{y}')
        for p in m['command_posts']+m['barracks_positions']: [stand(q,'building',p in m['barracks_positions']) for q in square(p)]
        for p in m['lots']: [stand(q,'lot') for q in square(p)]
        for n,t in(('source',out['sources']),('expansion',out['expansion_sources']),('discovery',m['discovery_sources'])): [stand(p,n+' '+k) for k,ps in t.items() for p in ps]
        [stand(p,'metro') for p in m['metro_stations']]; [stand(p,'person',True) for p in m['workers']+m['scouts']+m['valet_spots']]
        solid=s.blocked|{tuple(p) for t in(out['sources'],out['expansion_sources'],m['discovery_sources']) for ps in t.values() for p in ps}|{tuple(p) for p in m['metro_stations']}|{q for p in m['lots']+m['command_posts'] for q in square(p)}
        def walk(a):
            d={tuple(a):0}; f=deque(d)
            while f:
                x,y=f.popleft()
                for i,j in D:
                    n=(x+i,y+j)
                    if 0<=n[0]<W and 0<=n[1]<H and n not in solid and n not in d: d[n]=d[x,y]+1; f.append(n)
            return d
        far=[walk(p) for p in m['workers']]; beside=lambda d,p:min(d.get((p[0]+i,p[1]+j),999) for i,j in D)
        for n,t in(('start',out['sources']),('expansion',out['expansion_sources']),('discovery',m['discovery_sources'])):
            for k,ps in t.items(): a,b=beside(far[0],ps[0]),beside(far[1],ps[1]); print(n,k,a,b); say(abs(a-b)<=1,f'{n} {k} is unfair: {a} against {b}')
        a,b=[min(d.get((x,y),999) for x in range(district[0],district[2]+1) for y in range(district[1],district[3]+1)) for d in far]; print('the center',a,b); say(abs(a-b)<=1,'the center is unfair')
        inside=lambda d:sum((x,y) in d for y in range(H) for x in range(W))
        say(all(inside(d)==W*H-len(solid) for d in far),'someone is walled in: %d of %d: %s'%(len(far[0]),W*H-len(solid),[(x,y) for y in range(H) for x in range(W) if (x,y) not in solid and (x,y) not in far[0]][:9]))
        if '--look' in sys.argv:
            t=[r[:] for r in g]
            for x,y in s.blocked: t[y][x]='#'
            for p in taken: t[p[1]][p[0]]={'s':'$','e':'E','d':'D','l':'L','m':'M','b':'B','p':'o'}[taken[p][0]]
            print('   '+''.join(str(x//10) if x%10==0 else str(x%10) if x%5==0 else ' ' for x in range(W))); print('\n'.join('%2d '%y+''.join(r).translate(str.maketrans('gsarkmpvtw',"  =-,;:'.~")) for y,r in enumerate(t))); print(len(s.halves),'halves',len(s.scenery),'things')
        print('\n'.join('BAD '+b for b in bad) or 'fair')
        if bad: sys.exit(1)
        if '--look' not in sys.argv: json.dump(out,open(HERE+'/../game/content/maps/%s.json'%ident,'w'),separators=(',',':'))
