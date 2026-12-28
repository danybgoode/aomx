"""A body that can turn. Poses are written once in body space and drawn from five sides; the game
mirrors three more. Heads and torsos are hand-placed pixels per side; limbs, tools and smears are
projected, so a chop lands where he is looking in all eight directions.
Body space, in pixels: s = his right, f = forward, u = up. Origin on the ground between his feet."""
from px import *
from math import sin,cos,pi,hypot
R2=.7071
SIDES={'S':(0,1),'SE':(R2,R2),'E':(1,0),'NE':(R2,-R2),'N':(0,-1)}
class Body:
    def __init__(s,side,w=112,h=92,ox=56,oy=72): s.side=side; s.fx,s.fy=SIDES[side]; s.cv=Cv(w,h,ox,oy); s.q=[]
    def xy(s,p):
        a,f,u=p; gx=f*s.fx-a*s.fy; gy=f*s.fy+a*s.fx
        return gx,gy*.5-u,gy
    def add(s,depth,fn): s.q.append((depth,len(s.q),fn))
    def flush(s):
        for _,_,fn in sorted(s.q,key=lambda t:t[:2]): fn(s.cv)
        s.q=[]
def tube(cv,x0,y0,x1,y1,w,c,cl,cd=None):
    """A limb: w px thick across its run, lit on its upper left."""
    n=max(abs(x1-x0),abs(y1-y0),1); flat=abs(x1-x0)>abs(y1-y0)
    for i in range(int(round(n))+1):
        t=min(1,i/n); x=round(x0+(x1-x0)*t); y=round(y0+(y1-y0)*t)
        for q in range(w):
            k=cl if q==0 else (cd if cd and q==w-1 and w>2 else c)
            cv.px(x+(0 if flat else q-w//2),y+(q-w//2 if flat else 0),k)
def lerp(a,b,t): return tuple(p+(q-p)*t for p,q in zip(a,b))
def norm(v): n=sum(a*a for a in v)**.5 or 1; return tuple(a/n for a in v)
def slerp(a,b,t):
    a,b=norm(a),norm(b); d=max(-1,min(1,sum(p*q for p,q in zip(a,b)))); from math import acos
    o=acos(d)
    if o<.01 or o>3.1: return norm(lerp(a,b,t))
    return tuple((sin((1-t)*o)*p+sin(t*o)*q)/sin(o) for p,q in zip(a,b))
