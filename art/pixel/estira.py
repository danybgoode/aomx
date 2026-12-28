"""«El gas» -> «El gaaaas»: holds the vowel and lets the pitch climb, then drop, like a truck that has all morning."""
import sys,numpy as np,parselmouth
from parselmouth.praat import call
def gaaas(src,out,hold=1.55):
    s=parselmouth.Sound(src); it=s.to_intensity(); ph=s.to_pitch(time_step=.005,pitch_floor=75,pitch_ceiling=450); t=ph.xs(); f=ph.selected_array['frequency']
    v=f>0; runs=[]; i=0
    while i<len(v):
        if v[i]:
            j=i
            while j<len(v) and v[j]: j+=1
            if t[j-1]-t[i]>.05: runs.append((t[i],t[j-1]))
            i=j
        else: i+=1
    # first phrase ends at the first s: the first long hiss after a voiced run
    y=s.values[0]; r=s.sampling_frequency; n=int(.01*r); zc=np.array([np.mean(np.abs(np.diff(np.sign(y[k*n:(k+1)*n])))>0) for k in range(len(y)//n)]); lev=np.array([np.abs(y[k*n:(k+1)*n]).mean() for k in range(len(zc))]); hiss=(zc>.22)&(lev>.004)
    end=next((k*.01 for k in range(12,len(hiss)-4) if hiss[k:k+4].all() and k*.01>.18),runs[0][1]); q=end
    while q+.01<len(zc)*.01 and hiss[min(len(hiss)-1,int(q/.01))]: q+=.01
    a1=min(end,max(b for a,b in runs if a<end)); a0=max([a for a,b in runs if a<a1][-1],a1-.13)
    m0,m1=a0+(a1-a0)*.3,a0+(a1-a0)*.8; k=hold/(m1-m0)
    s=s.extract_part(0,min(q+.02,s.duration)); M=call(s,'To Manipulation',.01,75,450); D=call('Create DurationTier','d',0,s.duration)
    for a,b in((0,1),(m0-.001,1),(m0,k),(m1,k),(m1+.001,1),(s.duration,1)): call(D,'Add point',a,b)
    base=np.median(f[(t>a0)&(t<a1)&v]); P=call(M,'Extract pitch tier'); call(P,'Remove points between',m0,m1)
    for u,st in((0,0),(.15,2.2),(.55,3),(.8,2.4),(1,-2.5)): call(P,'Add point',m0+(m1-m0)*u,base*2**(st/12))
    call([M,D],'Replace duration tier'); call([M,P],'Replace pitch tier'); o=call(M,'Get resynthesis (overlap-add)'); o.scale_peak(.9); o.save(out,'WAV'); print(src.split('/')[-1],'vowel',round(a0,2),round(a1,2),'out',round(o.duration,2))
if __name__=='__main__':
    for f in sys.argv[2:]: gaaas(f,sys.argv[1]+'/'+f.split('/')[-1])
