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
if len(sys.argv)>1:
    v=np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',sys.argv[1],'-f','s16le','-ar',str(SR),'-ac','1','-'],capture_output=True,check=True).stdout,'<i2')/32768
    b=np.zeros(int((len(v)/SR+.9)*SR)); add(b,0,roar(len(b)/SR,.15)*.42); add(b,.1,v*.95); out(b,'gol')
