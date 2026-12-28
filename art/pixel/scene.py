"""Glorieta de Cibeles, 640x360. Bakes the ground, then exports every sprite as palette indices."""
from street import *
from cast import *
import json,sys,os
W,H=640,360; CX,CY=320,214
r=R(11)
B=[]   # buildings: (cv, front a, front b, w, d, h)
def put(cv,fa,fb,w,d,h): B.append((cv,fa,fb,w,d,h))
put(fachada(5,62,52,'blue',3,2),-222,-38,62,52,74)
put(fachada(7,56,60,'brick',3,3,'white'),-38,-194,54,62,95)
put(fachada(9,64,56,'jaca',3,3),-96,-168,64,56,95)
put(fachada(8,64,56,'leaf',3,3),-170,-96,64,56,95)
put(fachada(6,62,52,'gold',2,3),-152,-38,62,52,95)
put(casona(7,52+0,62,'pink',2,'white','cafe','jaca'),-38,-128,52,62,88)
put(casona(1),-92,-92,72,60,88)
put(obra(3,62,52),90,-158,52,62,90)
put(vecindad(4,62,56),-158,92,62,56,62)
put(fachada(12,56,56,'pink',3,2),-216,150,56,56,74)
put(casona(9,64,56,'stone',4,'white','lonas','gold'),-90,156,64,56,88)
put(deco(2,56,56),152,-92,56,56,110)
def rad(a,b): return (a*a+b*b)**.5
def ground():
    g=np.zeros((H,W),np.uint8); L=np.zeros((H,W),bool)
    cl=[(r.uniform(-330,330),r.uniform(-330,330),r.randrange(4,16),r.randrange(2,4)) for _ in range(150)]
    for y in range(H):
        for x in range(W):
            X,Y=x-CX+.5,y-CY+.5; a=Y+X/2; b=Y-X/2; q=rad(a,b); ia,ib=int(np.floor(a)),int(np.floor(b))
            sa,sb=abs(a)<24,abs(b)<24
            if q<57: c=C('walk',3)
            elif q<72:
                an=np.arctan2(b,a); seg=(an*4/pi)%1
                if q>70: c=C('walk',5)
                elif q>68.6: c=C('walk',2)
                elif .1<seg<.9:                                      # planting beds
                    k=(ia*7+ib*13+(ia*ib)%5)%9; c=C('leaf',2 if k<5 else 3 if k<8 else 1)
                    if (ia//2*5+ib//2*3)%11==0: c=C(['pink','gold','red'][(ia//9+ib//9)%3],3)
                    if q<59: c=C('leaf',1)
                else: c=C('walk',3 if (ia//4+ib//4)%2 else 4)
            elif q<118 or sa or sb:
                c=C('road',2)
                if 72<=q<74.5 or (116<q<118): c=C('road',1)
                if 94<q<95.6 and int(np.arctan2(b,a)*13)%2: c=C('white',2)
                for (s,o,ln) in((sa,a,b),(sb,b,a)):
                    if s and q>118:
                        if 124<abs(ln)<140 and int(o+240)%8<5: c=C('white',3 if (ia*3+ib*5)%17 else 2)      # zebra crossing
                        elif 143<abs(ln)<145: c=C('white',2)
                        elif abs(ln)>148 and abs(o)<1 and int(ln)%16<9: c=C('gold',2)
                        elif 22<abs(o)<24: c=C('road',1)
            else:
                da=min(abs(abs(a)-24),abs(abs(b)-24)) if q>118 else 9; da=min(abs(a)-24 if abs(a)>24 else 9,abs(b)-24 if abs(b)>24 else 9,q-118)
                if 26<b<35 and abs(a)>140: c=C('brick',2 if 27<b<34 else 3)                    # ciclovia
                elif da<1.6: c=C('walk',5)
                elif da<2.6: c=C('walk',2)
                elif a>24 and b>24:                                   # the little plaza: two-tone cantera
                    t=(ia//9+ib//9)%2; c=C('walk',3) if t else C('stone',3)
                    if ia%9==0 or ib%9==0: c=C('walk',2)
                    if t and ia%9==1: c=C('walk',4)
                else:
                    c=C('walk',3)
                    if (ia%20==0) or (ib%20==0 and (ia//20)%2) or (ib%20==10 and not (ia//20)%2): c=C('walk',2)
                    elif ia%20==1 and ib%20<9: c=C('walk',4)
                    if (ia*3+ib*7+ia*ib//9)%97==0: c=C('walk',2)
            g[y,x]=c
    cv=Cv(W,H,CX,CY); cv.p=g
    for a,b,l,t in cl:                                                # tar seams, patches, wear
        x,y=P(round(a),round(b)); c0=cv.get(x,y)
        if c0==C('road',2):
            k=C('road',r.choice([1,3,3])); 
            for j in range(t): cv_line=[cv.px(x+i+j*2,y+i//2-j*0+j,k) for i in range(l-j*2) if cv.get(x+i+j*2,y+i//2+j)==C('road',2)]
    for a,b in((100,-6),(-8,100),(-84,40),(60,-76),(0,166)):           # coladeras
        x,y=P(a,b); cv.ell(x,y,5,2.6,C('road',0)); cv.ell(x,y-.5,4,1.8,C('road',3)); cv.h_(x-2,y-1,5,C('road',1))
    for a in range(168,300,40): pass
    # bike symbol
    for a in(-190,176): x,y=P(a,30); cv.art(x-4,y-2,['...ww..','.w.w.w.','w.www.w','.w...w.'],{'w':C('white',4)})
    for a,b,_s,_k in TREES:                                            # tree pits
        x,y=P(a,b)
        for yy in range(-9,10):
            for xx in range(-18,19):
                k=abs(xx)/2+abs(yy)
                if k<9: cv.px(x+xx,y+yy,C('walk',5) if k>=8 else C('walk',2) if k>=7 else C('wood',1) if (xx*5+yy*3)%7 else C('leaf',2))
    # petals under the jacarandas
    for (a,b,_,_) in TREES:
        if _!=None:
            for i in range(170):
                t=r.random()*6.28; q=r.random()**.7*30; x,y=P(a,b); X,Y=x+cos(t)*q,y+sin(t)*q*.5
                if cv.get(X,Y): cv.px(X,Y,C('jaca',r.choice([3,4,4,2]))); 
                if r.random()<.4: cv.px(X+1,Y,C('jaca',4))
    # cast shadows: sun is up and to the left, so everything leans right
    p=cv.p; yy,xx=np.mgrid[0:H,0:W]; X=xx-CX+.5; Y=yy-CY+.5; Aw=Y+X/2; Bw=Y-X/2; m=np.zeros((H,W),bool)
    for _,fa,fb,w,d,h in B:
        for z in range(0,h,2):
            u,v=Aw-.42*z,Bw+.30*z; m|=(u>=fa-w)&(u<fa)&(v>=fb-d)&(v<fb)
    for a,b,s,k in TREES:
        x,y=P(a,b); m|=((X-x-16*s)/(29*s))**2+((Y-y+2*s)/(11*s))**2<1
    f=(Aw**2+Bw**2)**.5; m|=(((X-22)/74)**2+((Y-3)/36)**2<1)&(f>57)
    for a,b,w,h in STANDS: x,y=P(a,b); m|=((X-x-8)/w)**2+((Y-y)/h)**2<1
    p[m]=SHADE[p[m]]; return cv
TREES=[(50,112,.85,3),(118,44,.9,5),(166,72,1.15,8),(96,178,1.2,2),(-42,120,.85,4),(140,-38,.9,6),(-114,36,.8,7),(42,-116,.75,9),(-150,180,1.1,12)]
STANDS=[(98,94,40,15)]
if __name__=='__main__':
    OUTD=sys.argv[1]
    g=ground(); items=[]; atlas=[]                                    # items: static draw list for JS
    def reg(name,frames,ms=None):
        fr=[]
        for c in frames:
            c=c.crop(); fr.append(c)
        atlas.append((name,fr,ms))
    for i,b in enumerate(B): reg('b%d'%i,[b[0]]); x,y=P(b[1],b[2]); items.append(dict(s='b%d'%i,x=x+CX,y=y+CY,d=(b[1]-b[3]/2+b[2]-b[4]/2)/2+CY))
    for i,(a,b,s,k) in enumerate(TREES):
        reg('t%d'%i,tree('leaf' if i in(5,8) else 'jaca',k,s)); x,y=P(a,b); items.append(dict(s='t%d'%i,x=x+CX,y=y+CY,d=y+CY,n=6))
    reg('fountain',[fountain()]); items.append(dict(s='fountain',x=CX,y=CY,d=CY+6))
    reg('puesto',[puesto()]); reg('tarp',[tarp('red','white')]); reg('tarp2',[tarp('pink','gold',36,22)]); reg('metro',[metro()]); reg('lamp',[lamp()])
    x,y=P(98,94); items+=[dict(s='puesto',x=x+CX,y=y+CY,d=y+CY),dict(s='tarp',x=x+CX,y=y+CY-41,d=y+CY+4)]
    PR=[('jar',jardinera(3,'pink'),[(134,60),(60,132),(-126,64)]),('jar2',jardinera(5,'gold'),[(-34,-122)][:0]),('banca',banca(),[(120,112),(118,150)]),('laundry0',__import__('extra').laundry(0),[]),('kiosco',kiosco(),[]),('senal',senal(),[(124,-124)][:0]+[(32,190)])]
    for n,c,ps in PR:
        reg(n,[c])
        for a,b in ps: x,y=P(a,b); items.append(dict(s=n,x=x+CX,y=y+CY,d=y+CY))
    reg('picado',[picado(k) for k in range(8)],[130]*8)
    x,y=P(46,152); items.append(dict(s='metro',x=x+CX,y=y+CY,d=y+CY))
    from vida import sprites; from hitos import insurgentes,estadio,castillo
    for n,fr,ms in sprites(): reg(n,fr,ms)
    for n,f in(('insurgentes',insurgentes),('estadio',estadio),('castillo',castillo)): reg(n,[f()])
    reg('tortero_idle',[f[0] for f in idle('tortero')],[f[1] for f in idle('tortero')])
    for n,a,b,dy,dd in(('marchanta_act',182,-62,0,0),('quesas',184,-42,0,0),('tarp3',184,-42,-41,4),('tortero_idle',-48,166,0,0),('tortas',-46,186,0,0)): x,y=P(a,b); items.append(dict(s=n,x=x+CX,y=y+CY+dy,d=y+CY+dd))
    LAMPS=[(56,-30),(-30,56),(78,64),(-88,-66),(-66,-88),(150,56),(30,176)]
    LAMPS=[(-86,-86),(28,126),(126,28),(-126,30),(30,-126),(176,176)]
    for a,b in LAMPS: x,y=P(a,b); items.append(dict(s='lamp',x=x+CX,y=y+CY,d=y+CY))
    for k in('taxi','pesero','vocho','auto'):
        for ax in'ab':
            for d in(1,-1): reg('%s_%s%d'%(k,ax,d),[car(ax,d,k)])
        for d in(1,-1): reg('%s_x%d'%(k,d),[carside(k,d)]); reg('%s_y%d'%(k,d),[carfront(k,d)])
    for n in NAMES6+['repartidor']:
        for a,fr in anims(n).items(): reg(n+'_'+a,[f[0] for f in fr],[f[1] for f in fr])
    from portrait import mirrey; reg('port_mirrey',[mirrey(f) for f in range(16)],[110]*16)
    from extra import extras
    for n,fr,ms in extras(): reg(n,fr,ms)
    # shelf-pack
    A=1024; y0=x0=h0=0; meta={}; cells=[]
    for n,fr,ms in sorted(atlas,key=lambda t:-max(f.h for f in t[1])):
        meta[n]=dict(f=[],**({'ms':ms} if ms else {}))
        for f in fr:
            if x0+f.w>A: x0=0; y0+=h0; h0=0
            cells.append((x0,y0,f)); meta[n]['f'].append([x0,y0,f.w,f.h,f.ox,f.oy]); x0+=f.w; h0=max(h0,f.h)
    img=np.zeros((y0+h0,A),np.uint8)
    for x,y,f in cells: img[y:y+f.h,x:x+f.w]=f.p
    from PIL import Image
    def enc(p,n): Image.fromarray(np.dstack([p,p,p])).save(OUTD+n,optimize=True)
    enc(img,'atlas.png'); enc(g.p,'ground.png')
    json.dump(dict(pal=['%02x%02x%02x'%c for c in PAL],names=[('%s%d'%n) if n else '' for n in NAMES],shade=SHADE.tolist(),items=items,lamps=[[P(a,b)[0]+CX,P(a,b)[1]+CY] for a,b in LAMPS],sprites=meta,blocks=[[b[1]-b[3]-5,b[1]+5,b[2]-b[4]-5,b[2]+5] for b in B]+[[72,126,80,112],[20,72,134,170],[-80,-14,156,204],[158,212,-74,-28],[106,134,106,118],[104,132,144,156]],cx=CX,cy=CY),open(OUTD+'scene.json','w'),separators=(',',':'),default=int)
    # still preview
    cv=Cv(W,H); cv.p=g.p.copy()
    S={n:fr for n,fr,_ in atlas}
    pre=[(it['d'],S[it['s']][0],it['x'],it['y']) for it in items]
    for n,x,y,a in[('taquero',356,330,'idle'),('godin',250,290,'walk'),('mirrey',468,292,'act'),('influencer',400,320,'idle'),('barista',430,268,'idle'),('asamblea',215,262,'act'),('repartidor',186,214,'walk')]: pre.append((y,S[n+'_'+a][4 if a=='act' else 0],x,y))
    for n,a,b in[('taxi_a1',-10,96),('taxi_b1',-96,8),('pesero_b-1',14,200),('vocho_a1',190,-10),('auto_a-1',-190,12)]: x,y=P(a,b); pre.append((y+CY,S[n][0],x+CX,y+CY))
    for d,s,x,y in sorted(pre,key=lambda t:t[0]): cv.blit(s,x,y)
    for x,y in((214,238),(320,262)): cv.blit(S['picado'][0],x-20,y-8)
    save(cv,OUTD+'still.png',3); zz=Cv(150,110); zz.p=cv.p[118:228,250:400].copy(); save(zz,OUTD+'zoom.png',8); print(img.shape,len(cells),{n:os.path.getsize(OUTD+n) for n in('atlas.png','ground.png','scene.json')})
