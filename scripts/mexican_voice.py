"""Mexican Spanish speech for the game, on this Mac.

Model: Chatterbox Multilingual, Latin American Spanish (Resemble AI, MIT), weights in ~/tts-lab/mx:
  https://huggingface.co/ResembleAI/Chatterbox-Multilingual-es-mx-latam (t3_es_mx_latam, s3gen_v3, tokenizer json)
Accent: recordings by one Mexican speaker who released them to the public domain (Unlicense), in ~/tts-lab/mx/aldo/x:
  https://huggingface.co/datasets/rmcpantoja/Ald_Mexican_Spanish_speech_dataset
Every character is invented: pitch and vocal tract are moved, so none of them is that speaker.
"""
import difflib, re, types, unicodedata
from pathlib import Path

HOME = Path.home() / "tts-lab/mx"
RIGHTS = ("Chatterbox Multilingual es-MX/LatAm (Resemble AI), MIT license; invented speaker derived from the "
          "Ald Mexican Spanish speech dataset (Unlicense)")

# source clip, vocal tract, pitch (Hz), pitch range, expressiveness, guidance, effect
CAST = {
    "foraneo": ("239 (enhanced)", 1.02, 152, 1.15, 0.55, 0.5, ""),
    "bicitaxista": ("504", 0.97, 136, 1.2, 0.65, 0.5, ""),
    "ciclista": ("330 (enhanced)", 1.09, 182, 1.15, 0.6, 0.5, ""),
    "repartidor": ("486", 1.00, 145, 1.1, 0.5, 0.5, ""),
    "godin": ("182 (enhanced)", 0.98, 126, 1.0, 0.35, 0.5, ""),
    "asambleista": ("504", 1.06, 172, 1.25, 0.8, 0.5, "megaphone"),
    "barista": ("18 (enhanced)", 1.05, 165, 1.1, 0.4, 0.5, ""),
    "taquero": ("464", 0.95, 128, 1.15, 0.7, 0.5, ""),
    "contadora": ("291 (enhanced)", 1.17, 204, 1.15, 0.45, 0.5, ""),
    "mirrey": ("276 (enhanced)", 0.99, 138, 1.35, 0.75, 0.45, ""),
    "influencer": ("276 (enhanced)", 1.19, 224, 1.3, 0.85, 0.45, ""),
    "broker": ("48 (enhanced)", 1.01, 150, 1.1, 0.55, 0.5, "bright phone"),
    "casero": ("98 (enhanced)", 0.90, 106, 1.1, 0.5, 0.5, "room"),
    "desarrollador": ("523", 0.87, 98, 1.2, 0.65, 0.5, "room"),
    "gas": ("485", 0.98, 140, 1.25, 0.8, 0.5, ""),
    "tamalero": ("188 (enhanced)", 0.93, 122, 1.3, 0.65, 0.5, "megaphone"),
    "pesero": ("485", 1.05, 168, 1.3, 0.8, 0.45, ""),
}
# How a chilango says the borrowed words and the numbers. Only the engine reads these; the game shows the original.
SAID = {"roomies": "rumis", "roomie": "rumi", "home office": "joum ófis", "rooftop": "rúftop", "brunch": "bronch", "Check-in": "Chequín",
        "live": "laiv", "Like": "Laik", "Refill": "Rifil", "wifi": "guaifai", "gym": "yim", "Wey": "Güey", "wey": "güey", "20": "veinte", "VIP": "vi ai pi", "potencial": "potensial", "depósito": "de pósito", "depósitos": "de pósitos"}


def said(text):
    text = text.strip("«»").replace("…", ".")
    text = re.sub(r"a{3,}", "a", text)  # a long call is read short, then hold_vowel stretches it
    for word, sound in SAID.items():
        text = re.sub(rf"\b{re.escape(word)}\b", sound, text)
    return text


class Voice:
    def __init__(self):
        import torch
        from safetensors.torch import load_file
        from tokenizers import Tokenizer
        from huggingface_hub import snapshot_download
        from chatterbox import mtl_tts as M
        self.torch, self.M = torch, M
        dev = "mps" if torch.backends.mps.is_available() else "cpu"
        base = Path(snapshot_download("ResembleAI/chatterbox", allow_patterns=["ve.pt"], local_files_only=True))
        ve = M.VoiceEncoder()
        ve.load_state_dict(torch.load(base / "ve.pt", map_location="cpu", weights_only=True))
        t3 = M.T3(M.T3Config.multilingual())
        t3.load_state_dict(load_file(HOME / "t3_es_mx_latam.safetensors"))
        s3 = M.S3Gen()
        s3.load_state_dict(load_file(HOME / "s3gen_v3.safetensors"), strict=False)  # the mel filters are rebuilt, not stored
        for part in (ve, t3, s3):
            part.to(dev).eval()
        book = Tokenizer.from_file(str(HOME / "grapheme_mtl_merged_expanded_v1.json"))
        encode = lambda text, language_id=None: torch.IntTensor(book.encode(f"[{language_id}]{text}".replace(" ", "[SPACE]")).ids).unsqueeze(0)
        self.model = M.ChatterboxMultilingualTTS(t3, s3, ve, types.SimpleNamespace(text_to_tokens=encode), dev)
        self.sr, self.ear, self.phones = self.model.sr, None, None

    def speaker(self, who):
        import parselmouth
        from parselmouth.praat import call
        clip, tract, pitch, spread = CAST[who][:4]
        ref = HOME / "refs" / f"pocket-{who}-{tract}-{pitch}-{spread}.wav"
        if not ref.exists():
            ref.parent.mkdir(exist_ok=True)
            source = next((HOME / "aldo/x").rglob(f"{clip}.wav"))
            sound = parselmouth.Sound(str(source))
            sound = call(sound, "Convert to mono") if sound.n_channels > 1 else sound
            call(sound, "Change gender", 75, 400, tract, pitch, spread, 1).save(str(ref), "WAV")
        return ref

    def take(self, who, text, seed):
        """One reading, as a mono tensor at self.sr."""
        self.torch.manual_seed(seed)
        ex, cfg = CAST[who][4:6]
        wav = self.model.generate(said(text), language_id="es", audio_prompt_path=str(self.speaker(who)), exaggeration=ex, cfg_weight=cfg, temperature=0.75)
        return wav[:, :max(1, wav.shape[1] - 960)]  # the last speech token decodes to noise

    def hear(self, wav, sr):
        """What a speech recogniser makes of it."""
        import torchaudio
        if self.ear is None:
            from transformers import pipeline
            self.ear = pipeline("automatic-speech-recognition", model="openai/whisper-small")
        y = torchaudio.functional.resample(wav.mean(0), sr, 16000).numpy()
        return self.ear({"raw": y, "sampling_rate": 16000}, generate_kwargs={"language": "es", "task": "transcribe"})["text"]

    def sounds(self, wav, sr):
        """The speech sounds in it, in phonetic letters. A θ is Spain's z and c: no Mexican says it."""
        import json, torchaudio
        from huggingface_hub import hf_hub_download
        from transformers import Wav2Vec2FeatureExtractor, Wav2Vec2ForCTC
        if self.phones is None:
            repo = "facebook/wav2vec2-lv-60-espeak-cv-ft"
            letters = {i: t for t, i in json.load(open(hf_hub_download(repo, "vocab.json"), encoding="utf-8")).items()}
            self.phones = Wav2Vec2ForCTC.from_pretrained(repo).eval(), Wav2Vec2FeatureExtractor.from_pretrained(repo), letters
        model, extract, letters = self.phones
        y = torchaudio.functional.resample(wav.mean(0), sr, 16000).numpy()
        with self.torch.no_grad():
            ids = model(extract(y, sampling_rate=16000, return_tensors="pt").input_values).logits[0].argmax(-1).tolist()
        return "".join(letters[i] for n, i in enumerate(ids) if (n == 0 or i != ids[n - 1]) and not letters[i].startswith(("<", "|")))


DIGITS = {"1": "uno", "2": "dos", "3": "tres", "4": "cuatro", "5": "cinco", "6": "seis", "20": "veinte", "40": "cuarenta"}


def plain(text):
    text = re.sub(r"\d+", lambda n: DIGITS.get(n[0], n[0]), text.lower())  # the recogniser writes numbers as figures
    text = unicodedata.normalize("NFD", text)
    return re.sub(r"\s+", " ", re.sub(r"[^a-z ]", " ", text)).strip().replace(" ", "")


def match(text, heard):
    """0 to 1: how close the heard words are to the line, as written or as said."""
    return max(difflib.SequenceMatcher(None, plain(t), plain(heard)).ratio() for t in (text, said(text)))


def hold_vowel(source, target, hold=1.55):
    """«El gas» -> «El gaaaas»: keeps the call up to its first s and holds the vowel, pitch climbing and then dropping."""
    import numpy as np, parselmouth
    from parselmouth.praat import call
    s = parselmouth.Sound(str(source))
    track = s.to_pitch(time_step=0.005, pitch_floor=75, pitch_ceiling=450)
    t, f = track.xs(), track.selected_array["frequency"]
    voiced, runs, i = f > 0, [], 0
    while i < len(voiced):
        j = i
        while j < len(voiced) and voiced[j]:
            j += 1
        if j > i and t[j - 1] - t[i] > 0.05:
            runs.append((t[i], t[j - 1]))
        i = max(j, i + 1)
    y, n = s.values[0], int(0.01 * s.sampling_frequency)
    frames = [y[k * n:(k + 1) * n] for k in range(len(y) // n)]
    hiss = np.array([np.mean(np.abs(np.diff(np.sign(w))) > 0) > 0.22 and np.abs(w).mean() > 0.004 for w in frames])
    end = next((k * 0.01 for k in range(18, len(hiss) - 4) if hiss[k:k + 4].all()), runs[0][1])
    tail = end
    while int(tail / 0.01) < len(hiss) and hiss[int(tail / 0.01)]:
        tail += 0.01
    a1 = min(end, max(b for a, b in runs if a < end))
    a0 = max([a for a, b in runs if a < a1][-1], a1 - 0.13)
    m0, m1 = a0 + (a1 - a0) * 0.3, a0 + (a1 - a0) * 0.8
    s = s.extract_part(0, min(tail + 0.02, s.duration))
    whole, length = call(s, "To Manipulation", 0.01, 75, 450), call("Create DurationTier", "d", 0, s.duration)
    for at, k in ((0, 1), (m0 - 0.001, 1), (m0, hold / (m1 - m0)), (m1, hold / (m1 - m0)), (m1 + 0.001, 1), (s.duration, 1)):
        call(length, "Add point", at, k)
    base, tune = np.median(f[(t > a0) & (t < a1) & voiced]), call(whole, "Extract pitch tier")
    call(tune, "Remove points between", m0, m1)
    for u, semitones in ((0, 0), (0.15, 2.2), (0.55, 3), (0.8, 2.4), (1, -2.5)):
        call(tune, "Add point", m0 + (m1 - m0) * u, base * 2 ** (semitones / 12))
    call([whole, length], "Replace duration tier")
    call([whole, tune], "Replace pitch tier")
    out = call(whole, "Get resynthesis (overlap-add)")
    out.scale_peak(0.9)
    out.save(str(target), "WAV")
