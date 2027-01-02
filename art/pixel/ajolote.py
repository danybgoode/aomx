"""The giant axolotl: it walks across town and leaves the street purple, and nobody asked it to.
Modelled from the same painted balls as alebrije.py, on a bigger canvas: about four tiles of axolotl.
python ajolote.py X.png shows it."""
from alebrije import *
def skin(k,p,n):
    """Lilac on top, pink belly, and freckles that stay put."""
    if n[2]<-.35: return C('pink',min(4,k+2))
    i,j=round(p[0]/5.3),round(p[1]/6.1); dot=(p[0]-i*5.3+(j%2)*1.6)**2+(p[1]-j*6.1)**2
    if dot<1.5 and (i*7+j*5)%3==0 and n[2]>.1: return C('jaca',max(1,k))
    return C('jaca',min(5,k+2))
def face(k,p,n): return C('pink',min(4,k+2)) if n[2]<-.62 else C('jaca',max(3,min(5,k+2)))
def fin(k,p,n): return C('pink',min(4,k+1))
def frill(k,p,n): return C('pink',min(3,k+1))
def toes(k,p,n): return C('pink',min(4,k+2))
GIANT=1.36
class Big(Clay):
    def __init__(s,side): s.b=Body(side,330,250,165,175); s.d=np.full((250,330),-1e9); s.id=np.zeros((250,330),int); s.n=0
    def ball(s,o,r,c,part=None,sq=1): super().ball(tuple(v*GIANT for v in o),r*GIANT,lambda k,p,n:c(k,tuple(v/GIANT for v in p),n),part,sq)
STEPS=8
def ajolote(side,k=0):
    """One of eight drawings of a walk that is in no hurry: opposite feet together, hips one way and head the other."""
    m=Big(side); a=k*2*pi/STEPS; sway=lambda f:sin(a-f*.045)*(1.5+max(0,-f)*.13); bob=abs(sin(a))*1.2
    for n,(s,f) in enumerate(((15,19),(-15,19),(15,-15),(-15,-15))):
        t=a+(0 if n in(0,3) else pi); go=sin(t)*6; lift=max(0,cos(t))*5; x=s*1.45
        foot=(x+sway(f)*.3,f+go,3+lift); hip=(s*.72+sway(f),f,15+bob); knee=(x+sway(f)*.5,f+go*.5-2,13+lift*.6+bob)
        m.rod(hip,knee,6,5,skin,20+n); m.rod(knee,foot,4.8,4.2,skin,20+n)
        for q in(-3.6,0,3.6): m.ball((foot[0]+q,foot[1]+4.6-abs(q)*.3,foot[2]-.8),2.3,toes,20+n,.8)
    for f,r in((-22,10.5),(-15,12.5),(-8,14),(0,14.6),(8,14.4),(15,13.4)): m.ball((sway(f),f,18+bob),r,skin,1,.92)
    for i in range(13):                                        # a tail like an oar, with its fin
        f=-26-i*2.9; r=9.4-i*.62; u=17+bob-i*.25; m.ball((sway(f),f,u),r,skin,1)
        for h in(1,0): m.ball((sway(f),f,u+(r+4.6-abs(i-5)*.5)*(1 if h else -.8)),2.6,fin,2)
    for i in range(12): m.ball((sway(8-i*3),8-i*3,30.5+bob+min(3,i*.5)),2.2,fin,2)
    hx=sway(40)*.6; H=(hx,34,23+bob*.5); m.ball(H,18.5,face,3,.84); m.ball((hx,42,21+bob*.5),14.5,face,3,.78)
    for g in(-1,1):
        for i,(up_,back) in enumerate(((24,3),(13,5),(1,4))):     # three feathers a side: they breathe
            w=sin(a*1+i*1.1+g)*1.8; root=(hx+g*(11+i*2),30,33+bob-i*4.5); mid=(hx+g*(20+i*5),28+back*.4,root[2]+up_*.6+w); tip=(hx+g*(27+i*6),26+back,root[2]+up_+w*1.6)
            m.rod(root,mid,3.6,3.1,frill,40+i+(g>0)*3); m.rod(mid,tip,3.1,1.7,frill,40+i+(g>0)*3)
            for t in(.35,.55,.75,.95):
                o=bez(root,mid,tip,t); m.ball((o[0],o[1]-.5,o[2]+3.6),1.9,toes,40+i+(g>0)*3); m.ball((o[0],o[1]-.5,o[2]-3.4),1.8,toes,40+i+(g>0)*3)
        e=(hx+g*11.8,50,27+bob*.5); shut=k==5
        m.ball(e,3.5,(lambda K,p,n:C('jaca',2)) if shut else ramp('ink',0,1),50+(g>0)); 
        if not shut: m.ball((e[0]-.8,e[1]+1.9,e[2]+2.2),1.3,lambda K,p,n:WHITE4,50+(g>0))
        m.ball((hx+g*12.2,52,20.5+bob*.5),1.9,lambda K,p,n:C('pink',4),3,.6)
    for i in range(-8,9):                                      # the smile: it has no idea
        x=i*1.05; f=(14.5**2-x*x)**.5; m.ball((hx+x,42+f,20.2+bob*.5+abs(i)**1.7*.1),.8,lambda K,p,n:C('pink',0),3)
    m.ink(); return m.b.cv
def charco(v,dry=0):
    """One tile of wet paint, flat and shiny. dry=1: dull and breaking up, so one can see it is nearly time."""
    cv=Cv(56,32,28,16); r=np.random.default_rng(40+v)
    spots=[(r.uniform(-20,20),r.uniform(-9,9),r.uniform(2,5)) for _ in range(9)]
    for y in range(-14,14):
        for x in range(-27,27):
            d=abs(x+.5)/24+abs(y+.5)/12; edge=1.02+.09*sin(x*.55+v*2)+.05*sin(y*1.3+v)
            if d>edge: continue
            hole=any(((x-a)/w)**2+((y-b)/(w*.5))**2<1 for a,b,w in spots)
            if dry and hole: continue
            l=3 if not dry else 2
            if not dry and ((x-y*2+v*9)%37<5 and (x*3+y+v)%11<8): l=4
            cv.px(x,y,C('jaca',l))
    if not dry:
        for a,b,w in spots[:3]: cv.h_(a-w*.6,b,w*1.6,C('jaca',5)); cv.h_(a-w*.3,b-1,w*.8,C('white',4))
    return cv
def huella(v):
    """Where it is going to step: chalk, before it comes."""
    cv=Cv(48,24,24,12); g=(-1,1)[v]
    for q in(-5,0,5): cv.ell(q*1.2+g*6,-3+abs(q)*.2,2.2,1.5,C('jaca',5))
    cv.ell(g*6,2,5.5,2.8,C('jaca',5)); return cv
def catalogue_axolotl():
    o={'prop_ajolote_'+s.lower():([ajolote(s,k) for k in range(STEPS)],['f%d'%k for k in range(STEPS)],0) for s in('SE','NE')}
    for v in range(3): o['terrain_wet_%d'%v]=([charco(v),charco(v,1)],['f0','f1'],0)
    for v in range(2): o['terrain_step_%d'%v]=([huella(v)],None,0)
    return o
if __name__=='__main__':
    import sys
    big=Cv(4*300,760)
    for j,s in enumerate(('SE','NE')):
        for k in range(4):
            for i in range(-4,5):
                for w in(0,1):
                    a,b=(i,w) if 1 else 0; big.blit(charco((i+w)%3,int(i==-4)),k*300+150+(a-b)*24,j*330+200+(a+b)*12-12)
            big.blit(ajolote(s,k*2),k*300+150,j*330+200)
    for v in range(2): big.blit(huella(v),100+v*60,740)
    save(big,sys.argv[1],2,bg=(98,110,120))
