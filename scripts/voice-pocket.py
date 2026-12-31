"""Voices La Roma Pocket's barks with local text-to-speech, in English and Mexican Spanish.

English: Chatterbox Multilingual (Resemble AI, MIT license), its stock voice, with a pitch, pace and
delivery per character. Spanish: scripts/mexican_voice.py (es-MX model, invented Mexican speakers).
Some characters get a sox effect (a megaphone for the assembly, a phone line for the broker, a room for
the bosses). Every Spanish take is checked with a speech recogniser, for its words and for Spain's "th" sound, and read again until it is clear.

  HF_HOME=~/tts-lab/hf ~/tts-lab/.venv/bin/python -I scripts/voice-pocket.py [--audition DIR] [--only id,id] [--redo es|en]

Writes game/assets/audio/pocket/voice/<lang>/<key>.mp3, voice/index.json ({lang: {line: file}}),
and adds a rights line per clip to game/assets/audio/pocket/audio-rights.json. Lines already
voiced are skipped, so a rerun only voices what's new; --redo voices a language again, in place, and
picks up where it stopped. --again KEY,KEY re-records single clips, --from N starting at take N + 1. --audition writes a casting sample (one line per character and language)
to DIR instead.
"""
import fcntl
import hashlib, json, os, re, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
import mexican_voice as mx
GAME = ROOT / "game"
OUT = GAME / "assets/audio/pocket/voice"
RIGHTS = GAME / "assets/audio/pocket/audio-rights.json"
SOURCE = "scripts/voice-pocket.py"
MODEL = "Chatterbox Multilingual (Resemble AI), MIT license, stock voice (no cloning)"

# pitch in cents, tempo, exaggeration, sox effect
CAST = {
    "foraneo": (-150, 1.00, 0.5, ""),
    "bicitaxista": (-300, 1.08, 0.6, ""),
    "ciclista": (100, 1.10, 0.55, ""),
    "repartidor": (-200, 1.12, 0.5, ""),
    "godin": (-400, 0.96, 0.3, ""),
    "asambleista": (150, 1.04, 0.8, "megaphone"),
    "barista": (250, 0.96, 0.4, ""),
    "taquero": (-450, 1.00, 0.7, ""),
    "contadora": (200, 1.04, 0.35, ""),
    "mirrey": (-250, 0.94, 0.7, ""),
    "influencer": (400, 1.08, 0.8, ""),
    "broker": (-300, 1.04, 0.5, "phone"),
    "casero": (-600, 0.92, 0.6, "room"),
    "desarrollador": (-700, 0.90, 0.7, "room"),
    # Hora Pico's surprises call out through their speakers.
    "gas": (-250, 0.92, 0.9, "megaphone"),
    "tamalero": (-350, 0.90, 0.7, "megaphone"),
    "pesero": (-150, 1.08, 0.8, ""),
}
# Hora Pico's gentrifiers borrow a character's voice.
# Recorded by scripts/voice-mexico.py in Spanish since 2026-12-31.
ELSEWHERE = {"godin", "contadora", "mirrey", "influencer"}
ENEMY_VOICE = {"airbnb": "influencer", "valet": "repartidor", "mirrey": "mirrey", "broker": "broker"}
EFFECTS = {
    "megaphone": ["highpass", "600", "lowpass", "3200", "overdrive", "12", "gain", "-4"],
    "phone": ["highpass", "350", "lowpass", "3000", "gain", "-1"],
    "room": ["reverb", "35", "50", "60"],
    "": [],
    "bright phone": ["highpass", "320", "lowpass", "7000", "treble", "4", "5000", "overdrive", "4"],  # keeps the s
}


def spanish():
    """English line -> Spanish line, from the game's catalog."""
    text = (GAME / "i18n/es.po").read_text(encoding="utf-8")
    out = {}
    for mid, mstr in re.findall(r'^msgid "(.*)"\nmsgstr "(.*)"$', text, re.M):
        if mid and mstr:
            out[mid.replace('\\"', '"')] = mstr.replace('\\"', '"')
    return out


def lines():
    """(speaker, english line) pairs to voice: a few per moment, the ones players hear most."""
    canon = json.loads((GAME / "content/canon.v1.json").read_text(encoding="utf-8"))
    hp = json.loads((GAME / "content/hora_pico.v1.json").read_text(encoding="utf-8"))
    out = []
    for a in canon["archetypes"]:
        for moment, count in (("select", 3), ("ability", 3), ("merge", 2), ("defeat", 2)):
            out += [(a["id"], line) for line in a["barks"].get(moment, [])[:count]]
    for b in canon["bosses"]:
        for moment, count in (("select", 3), ("ability", 4)):
            out += [(b["id"], line) for line in b["barks"].get(moment, [])[:count]]
    for a in hp["actors"]:
        if a["id"] in ("gas", "tamalero", "pesero", "micro"):
            out.append(("pesero" if a["id"] == "micro" else a["id"], a["joke"]))
    for e in hp["enemies"]:
        for moment, count in (("walk", 3), ("leak", 2)):
            out += [(ENEMY_VOICE[e["id"]], line) for line in e.get(moment, [])[:count]]
    return out


def key(lang, text):
    return hashlib.sha1(f"{lang}|{text}".encode("utf-8")).hexdigest()[:12]


LOCK = Path(tempfile.gettempdir()) / "voice-pocket.lock"


def shape(wav, sr, target, pitch, tempo, fx):
    """Trims, tunes and encodes one reading."""
    import torchaudio as ta
    with tempfile.TemporaryDirectory() as tmp:
        raw, shaped = Path(tmp) / "raw.wav", Path(tmp) / "shaped.wav"
        ta.save(str(raw), wav, sr)
        tune = ["pitch", str(pitch), "tempo", str(tempo)] if (pitch, tempo) != (0, 1.0) else []
        subprocess.run(["sox", str(raw), "-r", "22050", "-c", "1", str(shaped), "silence", "1", "0.05", "0.5%", "reverse", "silence", "1", "0.05", "0.5%", "reverse",
                        *tune, *EFFECTS[fx], "norm", "-1"], check=True)
        target.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(shaped), "-codec:a", "libmp3lame", "-b:a", "40k", "-ac", "1",
                        "-map_metadata", "-1", "-id3v2_version", "0", "-write_xing", "0", str(target)], check=True)


class Studio:
    """Loads each engine only when a line needs it."""
    english = spanish = None

    def render(self, speaker, lang, text, target, start=0):
        seed = int(hashlib.sha1(speaker.encode()).hexdigest()[:6], 16)
        if lang == "en":
            import torch
            if self.english is None:
                from chatterbox.mtl_tts import ChatterboxMultilingualTTS
                self.english = ChatterboxMultilingualTTS.from_pretrained(device="mps" if torch.backends.mps.is_available() else "cpu")
            pitch, tempo, ex, fx = CAST[speaker]
            torch.manual_seed(seed)
            shape(self.english.generate(text, language_id=lang, exaggeration=ex, cfg_weight=0.5, temperature=0.75), self.english.sr, target, pitch, tempo, fx)
            return ""
        self.spanish = self.spanish or mx.Voice()
        best = None
        for n in range(start, start + 7):
            wav = self.spanish.take(speaker, text, seed % 100000 + n * 101)
            heard, seconds = self.spanish.hear(wav, self.spanish.sr), wav.shape[1] / self.spanish.sr
            slow = seconds > 1.6 + len(text) * 0.1
            score = mx.match(text, heard) - (0.25 if slow else 0)
            with tempfile.TemporaryDirectory() as tmp:  # judge the finished clip: an effect can turn an s into a th
                import torchaudio as ta
                done, back = Path(tmp) / "done.mp3", Path(tmp) / "done.wav"
                shape(wav, self.spanish.sr, done, 0, 1.0, mx.CAST[speaker][6])
                subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(done), str(back)], check=True)
                sounds = self.spanish.sounds(*ta.load(str(back)))
            score -= 0.5 if "θ" in sounds else 0  # a voice from Spain
            if best is None or score > best[0]:
                best = (score, wav, f"{heard.strip()} [{sounds}]", n)
            if best[0] >= 0.999 or (n >= start + 3 and best[0] >= 0.96):  # word for word, or near enough after four tries
                break
        shape(best[1], self.spanish.sr, target, 0, 1.0, mx.CAST[speaker][6])
        if speaker == "gas":
            with tempfile.TemporaryDirectory() as tmp:
                calm, long = Path(tmp) / "calm.wav", Path(tmp) / "long.wav"
                subprocess.run(["sox", str(target), str(calm)], check=True)
                mx.hold_vowel(calm, long)
                import torchaudio as ta
                shape(*ta.load(str(long)), target, 0, 1.0, "")
        return f"{best[0]:.2f} take {best[3] + 1} heard: {best[2].strip()}"


def main():
    args = sys.argv[1:]
    option = lambda name: args[args.index(name) + 1] if name in args else None
    audition = Path(option("--audition")) if "--audition" in args else None
    only = set(option("--only").split(",")) if "--only" in args else None
    redo = option("--redo")
    again = set((option("--again") or "").split(",")) - {""}
    start = int(option("--from") or 0)
    studio, es, jobs = Studio(), spanish(), lines()
    if audition:
        picked = {}
        for speaker, line in jobs:
            picked.setdefault(speaker, line)
        for speaker, line in picked.items():
            if only and speaker not in only:
                continue
            for lang, text in (("en", line), ("es", es.get(line, line))):
                if redo and lang != redo:
                    continue
                print("audition", speaker, lang, studio.render(speaker, lang, text, audition / f"{speaker}-{lang}.mp3"), flush=True)
        return
    index_path = OUT / "index.json"
    index = json.loads(index_path.read_text(encoding="utf-8")) if index_path.exists() else {"en": {}, "es": {}}
    rights = json.loads(RIGHTS.read_text(encoding="utf-8"))
    known = {a["path"]: a for a in rights["assets"]}
    terms = {"en": (SOURCE, MODEL), "es": ("scripts/mexican_voice.py", mx.RIGHTS)}
    for speaker, line in jobs:
        if only and speaker not in only:
            continue
        for lang, text in (("en", line), ("es", es.get(line))):
            if not text or (lang == "es" and speaker in ELSEWHERE):
                continue
            name = f"{key(lang, text)}.mp3"
            target, path = OUT / lang / name, f"res://assets/audio/pocket/voice/{lang}/{name}"
            asset = known.get(path)
            if again and name[:-4] not in again:
                continue
            stale = bool(again) or (redo == lang and asset is not None and asset["source"] != terms[lang][0])
            if target.exists() and asset and not stale:
                index[lang][text] = path
                continue
            if stale or not target.exists():
                print("voiced", speaker, lang, text, "|", studio.render(speaker, lang, text, target, start), flush=True)
            with LOCK.open("w") as lock:  # two runs with different --only can share the files
                fcntl.flock(lock, fcntl.LOCK_EX)
                index = json.loads(index_path.read_text(encoding="utf-8")) if index_path.exists() else index
                rights = json.loads(RIGHTS.read_text(encoding="utf-8"))
                known = {a["path"]: a for a in rights["assets"]}
                index[lang][text] = path
                if path not in known:
                    known[path] = {"id": f"voice-{lang}-{key(lang, text)}", "kind": "voice", "path": path, "speaker": speaker, "line": text}
                    rights["assets"].append(known[path])
                known[path].update(sha256=hashlib.sha256(target.read_bytes()).hexdigest(), source=terms[lang][0], rights=terms[lang][1])
                index_path.write_text(json.dumps(index, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8")
                RIGHTS.write_text(json.dumps(rights, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print("voiced", sum(len(v) for v in index.values()), "lines")


if __name__ == "__main__":
    main()
