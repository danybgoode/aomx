"""Mexican street voices. Model: Chatterbox Multilingual, Latin American Spanish (Resemble AI, MIT).
Speakers are invented: pitch and vocal tract moved away from Aldo's Mexican Spanish recordings (Unlicense, released for TTS).
  HF_HOME=~/tts-lab/hf ~/tts-lab/.venv/bin/python -I art/pixel/voces.py OUT [character,...] [takes]"""
import sys,types,subprocess,hashlib,torch,torchaudio as ta
from pathlib import Path
from safetensors.torch import load_file
from tokenizers import Tokenizer
from huggingface_hub import snapshot_download
from chatterbox import mtl_tts as M
MX=Path.home()/'tts-lab/mx'
FX={'':[], 'bocina':['highpass','500','lowpass','3400','overdrive','9','gain','-4','reverb','18','40','30'],'calle':['highpass','140','reverb','12','40','25']}
# speaker file, expressiveness, guidance, effect, line
CAST={
 'fierro':('fierro',.6,.5,'bocina','¡Se compran camas viejas, estufas, refrigeradores que ya no enfrían! ¡Todo el fierro viejo que le estorbe!'),
 'gas':('gas',.8,.5,'calle','¡El gas! ¡Ya llegó el gas!'),
 'pesero':('pesero',.8,.45,'calle','¡Súbale, súbale, hay lugares! ¡Insurgentes, Insurgentes!'),
 'tortas':('tortero',.7,.5,'calle','¡Tortas, ricas tortas! ¿Con todo, joven?'),
 # Her voice is the one she has in La Roma Pocket; his is invented the same way.
 'toma':('pocket-influencer-1.19-224-1.3',.85,.45,'','Otra toma, otra. Salí con los ojos cerrados.'),
 'dorada':('pocket-mirrey-0.99-138-1.35',.75,.45,'','¡Nadie se mueva! ¡Es la hora dorada!'),
 # Match day and the school visit.
 'gol':('pocket-pesero-1.05-168-1.3',.95,.4,'','¡Gol! ¡Gol, gol, gol! ¡Goooool!'),
 'maestra':('pocket-contadora-1.17-204-1.15',.8,.45,'','¡Nadie se suelte de la cuerda! ¡Nadie!'),
 # Emos against punks.
 'etapa':('pocket-foraneo-1.02-152-1.15',.9,.4,'','¡No es una etapa, mamá!'),
 'peinate':('pocket-pesero-1.05-168-1.3',.9,.45,'','¡Péinate! ¡Quítate ese fleco!'),
 'quesadilla':('marchanta',.65,.5,'','¿Qué le damos, joven? ¿Con queso, o sin queso?'),
 'quesadilla2':('marchanta2',.65,.5,'','¿Qué le damos, joven? ¿Con queso, o sin queso?')}
def load(new=True):
    dev='mps' if torch.backends.mps.is_available() else 'cpu'
    if not new: return M.ChatterboxMultilingualTTS.from_pretrained(dev)
    base=Path(snapshot_download('ResembleAI/chatterbox',allow_patterns=['ve.pt','conds.pt'],local_files_only=True))
    ve=M.VoiceEncoder(); ve.load_state_dict(torch.load(base/'ve.pt',map_location='cpu',weights_only=True)); ve.to(dev).eval()
    t3=M.T3(M.T3Config.multilingual()); t3.load_state_dict(load_file(MX/'t3_es_mx_latam.safetensors')); t3.to(dev).eval()
    s3=M.S3Gen(); miss=s3.load_state_dict(load_file(MX/'s3gen_v3.safetensors'),strict=False); print('decoder missing',miss.missing_keys[:3],'unexpected',len(miss.unexpected_keys)); s3.to(dev).eval()
    tk=Tokenizer.from_file(str(MX/'grapheme_mtl_merged_expanded_v1.json'))
    tok=types.SimpleNamespace(text_to_tokens=lambda t,language_id=None:torch.IntTensor(tk.encode(f'[{language_id}]{t}'.replace(' ','[SPACE]')).ids).unsqueeze(0))
    return M.ChatterboxMultilingualTTS(t3,s3,ve,tok,dev)
def say(m,text,out,ref=None,ex=.5,cfg=.5,fx='',seed=1):
    torch.manual_seed(seed); w=m.generate(text,language_id='es',audio_prompt_path=str(ref) if ref else None,exaggeration=ex,cfg_weight=cfg,temperature=.75); w=w[:,:max(1,w.shape[1]-960)]
    raw=Path(out).with_suffix('.raw.wav'); ta.save(str(raw),w,m.sr); wav=Path(out).with_suffix('.wav')
    subprocess.run(['sox',str(raw),'-r','22050','-c','1',str(wav),'silence','1','0.05','0.6%','reverse','silence','1','0.05','0.6%','reverse',*FX[fx],'norm','-1.5'],check=True)
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(wav),'-b:a','56k','-ac','1','-map_metadata','-1',str(out)],check=True)
if __name__=='__main__':
    O=Path(sys.argv[1]); pick=sys.argv[2].split(',') if len(sys.argv)>2 else list(CAST); n=int(sys.argv[3]) if len(sys.argv)>3 else 4
    m=load()
    for c in pick:
        ref,ex,cfg,fx,line=CAST[c]
        for k in range(n): say(m,line,O/f'{c}{k}.mp3',MX/f'refs/{ref}.wav',ex,cfg,fx,seed=k*17+3); print('TAKE',c,k,flush=True)
