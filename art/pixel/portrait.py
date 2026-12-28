"""Portraits, 96x96: big head, big attitude, always moving."""
from px import *
from math import sin,cos,pi
def curve(cv,pts,c,t=1):
    for i in range(41):
        u=i/40; n=len(pts)-1; x=y=0
        from math import comb
        for k,(a,b) in enumerate(pts): w=comb(n,k)*u**k*(1-u)**(n-k); x+=a*w; y+=b*w
        for q in range(t): cv.px(round(x),round(y)+q,c)
def bez(*segs):
    out=[]
    for p0,p1,p2 in segs:
        for i in range(14): u=i/14; out.append(((1-u)**2*p0[0]+2*u*(1-u)*p1[0]+u*u*p2[0],(1-u)**2*p0[1]+2*u*(1-u)*p1[1]+u*u*p2[1]))
    return out
def mirrey(f,N=16):
    S=lambda l:C('skin',l); cv=Cv(96,96); b=round(sin(f/N*2*pi)*1); 
    # sunburst of a VIP rope club
    for y in range(96):
        for x in range(96):
            a=np.arctan2(y-60,x-48)+f/N*(pi/8); cv.p[y,x]=C('pink',2) if int(np.floor(a/(pi/16)))%2 else C('pink',1)
    for y in range(96):
        for x in range(96):
            if ((x-48)**2+(y-52)**2)**.5>58 and cv.p[y,x]==C('pink',2): cv.p[y,x]=C('pink',1)
            elif ((x-48)**2+(y-52)**2)**.5>58: cv.p[y,x]=C('pink',0)
    o=Cv(96,96)
    # shoulders: shirt, sweater worn as a cape, chest hair of confidence
    o.poly([(6,96),(12,80+b),(30,72+b),(66,72+b),(84,80+b),(90,96)],C('pink',3)); o.poly([(60,74+b),(84,80+b),(90,96),(66,96)],C('pink',2))
    o.poly([(8,86+b),(20,74+b),(36,71+b),(40,80+b),(26,96),(6,96)],C('club',2)); o.poly([(88,86+b),(78,74+b),(62,71+b),(58,80+b),(70,96),(92,96)],C('club',1))
    for i in range(5): o.line(10+i*5,95,18+i*5,78+b,C('club',3) if i%2==0 else C('club',1))
    for i in range(4): o.line(88-i*5,95,80-i*5,79+b,C('club',0) if i%2 else C('club',2))
    o.poly([(38,66+b),(60,66+b),(62,78+b),(50,94+b),(38,80+b)],S(3)); o.poly([(50,66+b),(60,66+b),(62,78+b),(51,93+b)],S(2)); o.poly([(38,72+b),(60,70+b),(56,78+b),(42,77+b)],S(1))
    for x,y in((47,84),(50,86),(53,83),(49,89),(52,88)): o.px(x,y+b,S(1))
    curve(o,[(39,78+b),(49,96+b),(60,78+b)],C('gold',3)); o.rect(48,87+b,4,4,C('gold',3)); o.px(48,87+b,C('gold',4)); o.px(51,90+b,C('gold',1))
    o.poly([(33,70+b),(40,68+b),(46,88+b),(38,84+b)],C('pink',4)); o.poly([(66,70+b),(59,68+b),(54,88+b),(62,84+b)],C('pink',3))
    # head
    face=bez(((26,30),(24,50),(29,60)),((29,60),(34,72),(46,75)),((46,75),(60,78),(68,66)),((68,66),(75,54),(73,34)),((75,24),(60,12),(40,16)),((40,16),(28,18),(26,30)))
    F=lambda pts:[(x,y+b) for x,y in pts]
    o.poly(F(face),S(3)); 
    o.poly(F([(26,34),(33,36),(33,54),(40,68),(50,74),(40,73),(30,63),(26,50)]),S(2)); o.poly(F(bez(((40,72),(52,78),(66,68)),((66,68),(60,70),(52,69)),((52,69),(46,70),(40,72)))),S(2))
    o.poly(F([(36,27),(60,24),(66,30),(40,33)]),S(4)); o.poly(F([(62,50),(70,46),(70,54),(64,58)]),S(4)); o.blob(24,46+b,4.5,7,'skin',1,3); o.px(24,46+b,S(1)); o.v_(25,44+b,5,S(1))
    o.poly(F([(27,62),(31,58),(36,66),(46,71),(58,72),(66,66),(62,73),(48,77),(36,73)]),S(2))
    for i in range(26): x=33+(i*7)%30; y=66+(i*5)%8; 
    # hair: one wave, a kilo of gel; the shine travels
    hair=bez(((22,44),(18,22),(34,10)),((34,10),(52,-2),(70,8)),((70,8),(82,14),(78,30)),((78,30),(76,24),(66,22)),((66,22),(48,20),(38,28)),((38,28),(31,32),(30,46)),((30,46),(26,42),(22,44)))
    o.poly(F(hair),C('wood',1))
    for k,(c,t) in enumerate([(2,.12),(0,.34),(2,.5),(0,.72),(0,.95)]):
        curve(o,[(23+t*7,42-t*10+b),(24+t*16,8+t*18+b),(58+t*4,0+t*20+b),(77-t*4,16+t*9+b)],C('wood',c))
    ph=(f/N)
    for k in range(4):
        for i in range(12):
            u=((ph*1.6)%1.6-.3)+i*.014+k*.03
            if 0<u<1:
                p=[(25+k*2,34-k*3),(30+k*4,8+k*2),(60,2+k*3),(76,20)]; x=sum([1,3,3,1][j]*u**j*(1-u)**(3-j)*p[j][0] for j in range(4)); y=sum([1,3,3,1][j]*u**j*(1-u)**(3-j)*p[j][1] for j in range(4))
                o.px(round(x),round(y)+b,C('wood',4)); o.px(round(x),round(y)+1+b,C('wood',3))
    # aviators
    for cx,w in((43,11.5),(64,9.5)):
        L=[(cx-w,38),(cx+w,37),(cx+w-1,46),(cx+w*.35,53),(cx-w*.45,52),(cx-w+.5,46)]
        o.poly(F([(cx+(x-cx)*1.16,45+(y-45)*1.2) for x,y in L]),C('gold',2)); o.poly(F(L),C('teal',1))
        o.poly(F([(cx-w+1,38),(cx+w-1,37),(cx+w-2,42),(cx-w+1,43)]),C('jaca',1))
        for y in range(36,54):                                        # the glint sweeps across
            gx=cx-w-6+((f*3.2)%(N*3.2))*.9+(46-y)*.6
            for q in range(4):
                X=round(gx+q)
                if o.get(X,y+b) in(C('teal',1),C('jaca',1)): o.px(X,y+b,C('teal',4) if q in(1,2) else C('teal',3))
        o.line(cx-w-1,36+b,cx+w,35+b,C('gold',4))
    o.line(53,40+b,56,40+b,C('gold',3),2); o.line(24,41+b,31,39+b,C('gold',2),2)
    # brows, nose, the grin
    br=-1 if f in(5,6,7,8,9) else 0
    curve(o,[(33,33+b+br),(42,28+b+br*2),(53,33+b)],C('wood',0),2); curve(o,[(59,32+b),(66,28+b+br*2),(73,32+b+br)],C('wood',0),2)
    curve(o,[(60,52+b),(63,55+b),(60,57+b)],S(1)); o.h_(55,57+b,5,S(1)); o.px(59,54+b,S(4)); o.px(58,53+b,S(4)); o.px(58,55+b,S(4))
    m=bez(((41,61),(54,63),(68,57)),((68,57),(66,69),(54,70)),((54,70),(44,69),(41,61))); o.poly(F(m),INK); 
    o.poly(F(bez(((43,62),(54,64.5),(67,58.5)),((67,58.5),(65,65),(54,66)),((54,66),(46,65),(43,62)))),C('white',4))
    for x in(48,53,58,62): o.v_(x,63+b-(x>56),3,C('white',2))
    curve(o,[(48,69+b),(55,71+b),(62,67+b)],C('red',2)); o.px(40,60+b,S(1)); o.px(39,59+b,S(1)); o.px(69,56+b,S(1)); o.px(70,55+b,S(1)); curve(o,[(37,55+b),(35,60+b),(38,65+b)],S(2))
    for q in range(3): o.px(37+q*2,58+b+q%2,C('red',3) if q!=1 else S(3))
    o.outline(INK); cv.blit(o)
    if f in(10,11,12,13):                                             # ting
        s=[2,5,4,1][f-10]; x,y=62,61+b
        for i in range(-s,s+1): cv.px(x+i,y,C('white',4)); cv.px(x,y+i,C('white',4))
        for i in range(-s//2,s//2+1): cv.px(x+i,y+1,C('gold',4)); cv.px(x+1,y+i,C('gold',4))
        cv.rect(x-1,y-1,3,3,C('white',4))
    return cv
if __name__=='__main__':
    sh=Cv(96*4,96); [sh.blit(mirrey(f),i*96,0) for i,f in enumerate((0,4,8,11))]; save(sh,'out/port.png',4)
    from street import carside,carfront
    sh=Cv(330,80); sh.rect(0,0,330,80,C('road',2))
    for i,c in enumerate([carside('taxi'),carfront('taxi'),carfront('taxi',-1),carside('pesero',-1),carfront('pesero')]): sh.blit(c,40+i*62,66)
    save(sh,'out/cars.png',4)
