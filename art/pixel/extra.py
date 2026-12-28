"""Small life: pigeons, a street dog, the turning trompo, laundry."""
from px import *
from math import sin,cos,pi
def pigeon(k):
    cv=Cv(20,16,9,13)
    if k<3:
        cv.blob(-1,-4,4,2.8,'road',1,4); cv.rect(-6,-5,3,1,C('road',1)); hy=[-8,-6,-1][k]; hx=[2,3,4][k]
        cv.line(1,-5,hx,hy+1,C('teal',2),2); cv.rect(hx,hy,2,2,C('road',3)); cv.px(hx+2,hy+1,C('gold',2)); cv.px(hx+1,hy,INK); cv.px(-1,-1,C('red',2)); cv.px(1,-1,C('red',2)); cv.line(-4,-5,0,-4,C('road',0))
    else:
        cv.blob(0,-5,4,2,'road',2,4); cv.rect(4,-6,2,2,C('road',3)); cv.px(6,-5,C('gold',2)); up=k==3
        cv.poly([(-2,-5),(2,-5),(-3,-12 if up else 0)],C('white',3 if up else 2)); cv.poly([(0,-5),(3,-5),(3,-12 if up else 0)],C('road',3))
    return cv
def dog(k,walk):
    cv=Cv(34,24,15,20); c='gold'
    L=[(3,0),(0,1),(-3,0),(0,0)] if walk else [(0,0)]*4
    for x,q in((-6,0),(5,2)):
        d=L[(k+q)%4]; cv.rect(x+d[0]+1,-5,2,5-d[1],C(c,0)); d=L[(k+q+2)%4]; cv.rect(x+d[0],-5,2,5-d[1],C(c,1))
    b=k%2 if walk else 0
    cv.blob(-1,-8-b,8,4,c,0,2); cv.rect(4,-13-b,6,6,C(c,2)); cv.rect(9,-11-b,4,3,C(c,3)); cv.px(12,-11-b,INK); cv.px(8,-11-b,INK); cv.rect(4,-15-b,2,3,C(c,0)); cv.rect(8,-15-b,2,2,C(c,1)); cv.h_(4,-13-b,5,C(c,3)); cv.h_(3,-7-b,5,C('red',2))
    t=[(-11,-14),(-12,-12),(-11,-14),(-9,-15)][k%4]; cv.line(-8,-10-b,t[0],t[1]-b,C(c,1),2); cv.outline(); return cv
def trompo(k):
    cv=Cv(16,34,8,30); cv.v_(0,-27,27,C('white',2)); cv.rect(-4,-3,9,2,C('road',3))
    for j in range(17):
        w=2+j*.32 if j<13 else 6-(j-13)*.9; y=-20+j
        for x in range(-int(w),int(w)+1):
            s=(x+k*2+j//2)%7; l=3 if x<-w*.3 else 2 if x<w*.5 else 1; cv.px(x,y,C('brick',l+(s==0)) if s not in(3,) or l==1 else C('red',2 if l>2 else 1))
    cv.rect(-3,-24,7,4,C('gold',3)); cv.px(-3+(k*2)%6,-23,C('gold',1)); cv.px(-3+(k*2+3)%6,-22,C('gold',1)); cv.h_(-3,-24,6,C('gold',4)); cv.v_(0,-28,4,C('leaf',3)); cv.px(-1,-28,C('leaf',2)); cv.px(1,-27,C('leaf',2)); return cv
def laundry(k):
    cv=Cv(60,34,2,4)
    for x in range(52): cv.px(x,round(3*sin(pi*x/51)),C('white',1))
    for i,(x,w,h,c,l) in enumerate([(4,8,10,'red',2),(14,7,12,'white',4),(23,9,8,'blue',2),(34,6,13,'gold',2),(42,7,9,'white',3)]):
        for q in range(w):
            y=round(3*sin(pi*(x+q)/51))+1
            for j in range(h):
                sw=round(1.5*sin(k/6*2*pi+i+j*.25)*j/h); cv.px(x+q+sw,y+j,C(c,l-(1 if q>w*.65 or (q+j//4+k)%5==0 else 0)))
        cv.px(x+1,round(3*sin(pi*x/51)),C('gold',3))
    return cv
def extras():
    return [('pigeon',[pigeon(k) for k in(0,1,2,2,1)],[400,90,140,120,90]),('pigeonfly',[pigeon(3),pigeon(4)],[80,80]),('dog',[dog(k,0) for k in range(4)],[160]*4),('dogwalk',[dog(k,1) for k in range(4)],[110]*4),('trompo',[trompo(k) for k in range(7)],[110]*7),('laundry',[laundry(k) for k in range(6)],[150]*6)]
