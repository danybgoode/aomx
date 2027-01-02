"""Our own hand bell, pesero horn and gas-truck clank, synthesised; voices come from scripts/voice-pocket.py's stock voice."""
import numpy as np,subprocess,sys,os
SR=22050; r=np.random.default_rng(4)
def env(n,d): return np.exp(-np.arange(n)/SR/d)
def out(x,name):
    x=np.tanh(x/np.abs(x).max()*1.3)*.8; subprocess.run(['ffmpeg','-loglevel','error','-y','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-b:a','48k','-map_metadata','-1','audio/%s.mp3'%name],input=(x*32767).astype('<i2').tobytes(),check=True)
def add(b,at,x): i=int(at*SR); n=min(len(x),len(b)-i); b[i:i+n]+=x[:n]
b=np.zeros(int(3.4*SR))                                                 # brass, uneven wrist: tan-tan, tan-tan
for k,at in enumerate((0,.21,.44,.63,.88,1.08,1.31,1.52,1.76,1.95)):
    n=int(1.2*SR); t=np.arange(n)/SR; f=1180*(1 if k%2 else 1.012); x=sum(a*np.sin(2*np.pi*f*m*t)*env(n,d) for m,a,d in((.5,.35,.5),(1,1,.32),(1.19,.5,.24),(1.56,.45,.2),(2.0,.5,.14),(2.74,.35,.09),(3.76,.25,.05)))
    x[:200]+=r.normal(0,.7,200)*np.linspace(1,0,200); add(b,at,x*(1 if k%2 else .75))
out(b,'campana')
b=np.zeros(int(1.5*SR))                                                 # two reeds slightly out of tune, three honks
for at,d in((0,.14),(.2,.14),(.42,.8)):
    n=int(d*SR); t=np.arange(n)/SR; x=sum(np.sign(np.sin(2*np.pi*f*t))*.3+np.sin(2*np.pi*f*2*t)*.3 for f in(392,494.5)); e=np.minimum(1,np.minimum(np.arange(n)/200,np.arange(n)[::-1]/500)); add(b,at,x*e)
k=np.ones(5)/5; out(np.convolve(b,k,'same'),'claxon')
b=np.zeros(int(.8*SR))
for at,f in((0,640),(.16,590),(.34,660)): n=int(.4*SR); t=np.arange(n)/SR; add(b,at,sum(a*np.sin(2*np.pi*f*m*t)*env(n,.09/m**.5) for m,a in((1,1),(2.32,.7),(3.9,.5),(5.7,.3)))+r.normal(0,.3,n)*env(n,.008))
out(b,'tanques')
# Match day: a stand that has waited all week, and a referee's whistle with a pea in it. sonidos.py GOL.wav also lays the goal call over the roar.
def roar(d,swell):
    n=int(d*SR); x=r.normal(0,1,n); f=np.fft.rfftfreq(n,1/SR); X=np.fft.rfft(x); X*=np.exp(-((f-620)/330)**2)+.55*np.exp(-((f-1150)/420)**2)+.12*np.exp(-((f-2500)/900)**2); y=np.fft.irfft(X,n); y/=np.abs(y).max()
    t=np.arange(n)/SR; return y*np.minimum(1,t/swell)*np.minimum(1,(d-t)/1.1)*(1+.25*np.sin(2*np.pi*3.1*t)*np.sin(2*np.pi*.7*t))
b=np.zeros(int(3.6*SR))
for at,d in((0,.16),(.26,.16),(.54,.75)):
    n=int(d*SR); t=np.arange(n)/SR; trill=1+.35*np.sign(np.sin(2*np.pi*34*t)); x=(np.sin(2*np.pi*2730*t)+.6*np.sin(2*np.pi*2960*t))*trill*np.minimum(1,np.minimum(np.arange(n)/150,np.arange(n)[::-1]/600)); add(b,at,x*.55)
add(b,.7,roar(2.9,.5)*.9); out(b,'silbato')
# The ones from the Metro: a hand drum, a tambourine, a guitar that lost a string, and everybody clapping by the end. Our own tune.
BEAT=.4; b=np.zeros(int((32*BEAT+.9)*SR))
def boom(f,d,a=1): n=int(d*3*SR); t=np.arange(n)/SR; return a*(np.sin(2*np.pi*(f*t+f*.35*.03*(1-np.exp(-t/.03))))*env(n,d)+r.normal(0,.25,n)*env(n,.006))
def jingle(a): n=int(.16*SR); x=r.normal(0,1,n); x=np.diff(x,prepend=0); x=np.diff(x,prepend=0); t=np.arange(n)/SR; return a*(x*.12+sum(np.sin(2*np.pi*f*t) for f in(5210,6340,7480))*.12)*env(n,.045)
def pluck(f,d,a):
    n=int(d*SR); m=max(2,int(SR/f)); q=r.uniform(-1,1,m); q=np.convolve(q,np.ones(3)/3,'same'); y=np.zeros(n)
    for i in range(n): y[i]=q[i%m]; q[i%m]=.4975*(q[i%m]+q[(i+1)%m])
    return a*y
def clap(a): n=int(.12*SR); x=np.convolve(r.normal(0,1,n),[.5,.2,-.3,-.4],'same'); return a*x*env(n,.018)
N=lambda k:220*2**(k/12)
tune=[7,7,9,7,5,4,5,None, 4,4,5,4,2,0,2,None, 7,7,9,11,12,11,9,7, 5,4,2,4,0,None,0,None]; chords=[(0,4,7),(5,9,12),(7,11,14),(0,4,7)]*2
for k in range(32):
    at=k*BEAT+.02; loud=min(1,.45+k/20)
    add(b,at,boom(78,.16,.95 if k%4==0 else .6)*loud); k%2 and add(b,at+BEAT/2,boom(150,.07,.5)*loud)
    for h in(0,.5): add(b,at+h*BEAT,jingle(.5 if (k%2 and h==0) else .26)*loud)
    if k%4==0:
        for j,c in enumerate(chords[k//4]): add(b,at+j*.018,pluck(N(c)/1,1.5,.42))
        for j,c in enumerate(chords[k//4]): add(b,at+BEAT*2.5+j*.014,pluck(N(c),.7,.3))
    if tune[k] is not None: add(b,at,pluck(N(tune[k]+12),.9,.62)); k>15 and add(b,at,pluck(N(tune[k]+16 if tune[k] in(0,5,7) else tune[k]+15),.9,.3))
    if k>11 and k%2: [add(b,at+j,clap(.34)) for j in(0,.011,.02)]
out(b,'tambores')
# The opening: a guitar at dawn while somebody walks up from the Metro, and the whole block when the name lands (5.9 s).
b=np.zeros(int(8.6*SR)); T=.42
for k,c in enumerate((0,4,7,12, 9,12,7,4, 5,9,12,14, 7)): add(b,.5+k*T,pluck(N(c),1.2,.34+.02*k)); k%4==0 and add(b,.5+k*T,pluck(N(c-12 if c>4 else c),1.6,.4))
for k in range(5): add(b,4.2+k*.34,boom(150,.06,.12+.09*k))
for c in(0,4,7,12,16): add(b,5.9+c*.004,pluck(N(c),2.4,.5))
add(b,5.9,boom(62,.3,1.1)); add(b,5.9,clap(.6)); add(b,5.9,jingle(.7))
for k in range(4): add(b,6.32+k*.42,boom(78,.16,.55)); add(b,6.53+k*.42,boom(150,.07,.35)); add(b,6.53+k*.42,jingle(.34))
add(b,8.0,pluck(N(12),.6,.4)); out(b,'intro')
# The endings. Winning: the opening's tune with the whole block in it. Losing: the same tune, slow, in the rain. A draw: one guitar for two clubs.
def rain(d): n=int(d*SR); x=r.normal(0,1,n); x=x-np.convolve(x,np.ones(9)/9,'same'); t=np.arange(n)/SR; return x*np.minimum(1,t/.8)*np.minimum(1,(d-t)/1.2)
b=np.zeros(int(7.4*SR)); T=.3
for k,c in enumerate((0,4,7,12,12,9,7,4,5,9,12,14,12,None,12,None)):
    at=.5+k*T; add(b,at,boom(78,.14,.6)) if k%2==0 else add(b,at,boom(150,.06,.35)); k%2 and add(b,at,jingle(.36))
    if c is not None: add(b,at,pluck(N(c+12),.9,.5)); add(b,at,pluck(N(c),.9,.3))
    if k%4==0: [add(b,at+j*.012,pluck(N(q),1.2,.3)) for j,q in enumerate(((0,4,7),(0,5,9),(5,9,12),(0,4,7))[k//4])]
    if k>7 and k%2: add(b,at,clap(.4))
for c in(0,4,7,12,16): add(b,5.4+c*.004,pluck(N(c),1.9,.45))
add(b,5.4,boom(62,.3,1)); add(b,5.4,clap(.6)); add(b,5.4,jingle(.7)); out(b,'final-gana')
b=np.zeros(int(8.6*SR)); add(b,0,rain(8.5)*.05)
for k,c in enumerate((12,9,7,4,5,4,2,0)): add(b,.9+k*.72,pluck(N(c),1.9,.5)); k%2==0 and add(b,.9+k*.72,pluck(N((0,5,2,0)[k//2]-12),2.4,.4))
out(b,'final-pierde')
b=np.zeros(int(6.4*SR))
for k,c in enumerate((0,4,7,9,7,4,5,7,4,0)): add(b,.6+k*.46,pluck(N(c+(12 if k%2 else 0)),1.3,.45)); k%2 and add(b,.6+k*.46,jingle(.2))
for c in(0,4,7): add(b,5.2+c*.01,pluck(N(c),1.1,.4))
out(b,'final-empate')
# Rain on the block: a loop with no seam, its tail laid over its head. Vorbis, because an mp3 leaves a gap where it starts again.
n=int(8*SR); o=int(1.5*SR); q=np.random.default_rng(9); x=q.normal(0,1,n+o); x=np.convolve(x,np.ones(3)/3,'same')-np.convolve(x,np.ones(60)/60,'same'); x*=.16*(1+.25*np.sin(2*np.pi*np.arange(n+o)/n*2))
for at in q.uniform(0,(n+o)/SR-.06,420): k=int(.03*SR); t=np.arange(k)/SR; add(x,at,q.uniform(.1,.5)*np.sin(2*np.pi*q.uniform(900,2600)*t*(1+6*t))*env(k,.006))
w=np.linspace(0,1,o); x[:o]=x[:o]*w**.5+x[n:]*(1-w)**.5; x=x[:n]; x=np.tanh(x/np.abs(x).max()*2)*.6
subprocess.run(['ffmpeg','-loglevel','error','-y','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','vorbis','-strict','-2','-ac','2','-b:a','48k','-map_metadata','-1','audio/lluvia.ogg'],input=(x*32767).astype('<i2').tobytes(),check=True)
# The giant axolotl: four wet steps and a bubble that comes up in between. Its own dice, so nothing above changes.
q=np.random.default_rng(61); b=np.zeros(int(3.3*SR))
for k,at in enumerate((.05,.75,1.45,2.15)):
    add(b,at,boom(46+4*(k%2),.16,1.1)); n=int(.34*SR); t=np.arange(n)/SR; x=np.convolve(q.normal(0,1,n),np.ones(7)/7,'same'); add(b,at+.07,x*np.sin(np.pi*np.minimum(1,t/.34))**2*(1+.8*np.sin(2*np.pi*(26+30*t)*t))*1.1)
for at,f in((1.12,210),(1.24,300),(2.62,180),(2.74,260),(2.85,380)): n=int(.16*SR); t=np.arange(n)/SR; add(b,at,.9*np.sin(2*np.pi*(f*t+f*3.2*t*t))*np.minimum(1,t/.008)*env(n,.05))
out(b,'ajolote')
if len(sys.argv)>1:
    v=np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',sys.argv[1],'-f','s16le','-ar',str(SR),'-ac','1','-'],capture_output=True,check=True).stdout,'<i2')/32768
    b=np.zeros(int((len(v)/SR+.9)*SR)); add(b,0,roar(len(b)/SR,.15)*.42); add(b,.1,v*.95); out(b,'gol')
