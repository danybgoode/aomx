"""Builds invented Mexican speakers from Aldo's public-domain recordings (Unlicense, released for TTS)."""
import glob,numpy as np,soundfile as sf,parselmouth
from parselmouth.praat import call
R=[]
for f in sorted(glob.glob('aldo/x/**/*.wav',recursive=True))[::4]:
    y,r=sf.read(f); y=y if y.ndim==1 else y.mean(1); d=len(y)/r
    if not 6<d<13: continue
    fr=np.abs(y[:len(y)//400*400].reshape(-1,400)).mean(1); snr=np.percentile(fr,85)/(np.percentile(fr,8)+1e-5); p=parselmouth.Sound(y,r).to_pitch().selected_array['frequency']; p=p[p>0]
    R.append((np.std(12*np.log2(p/np.median(p)))*min(snr,60)**.3 if np.abs(y).max()<.999 else 0,f,round(d,1),round(np.median(p)),round(snr)))
R.sort(reverse=True); print(R[:4]); src=R[0][1]
s=parselmouth.Sound(src); s=call(s,'Convert to mono') if s.n_channels>1 else s; print(s.sampling_frequency)
for name,form,pitch,rng,dur in[('aldo',1,0,1,1),('fierro',.94,112,1.15,1.03),('gas',.98,140,1.25,1),('pesero',1.05,168,1.3,.95),('tortero',.97,128,1.2,1),('marchanta',1.18,205,1.2,1),('marchanta2',1.13,178,1.2,1.04)]:
    o=s if name=='aldo' else call(s,'Change gender',75,400,form,pitch,rng,dur); o.save(f'refs/{name}.wav','WAV')
