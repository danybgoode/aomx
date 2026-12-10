"""Voices La Roma Pocket's barks with a local text-to-speech model, in English and Spanish.

Model: Chatterbox Multilingual (Resemble AI, MIT license), its stock voice only: nobody's
voice is cloned. Each character gets its own pitch, pace and delivery, and some get a sox
effect (a megaphone for the assembly, a phone line for the broker, a room for the bosses).

  HF_HOME=~/tts-lab/hf ~/tts-lab/.venv/bin/python -I scripts/voice-pocket.py [--audition DIR] [--only id,id]

Writes game/assets/audio/pocket/voice/<lang>/<key>.mp3, voice/index.json ({lang: {line: file}}),
and adds a rights line per clip to game/assets/audio/pocket/audio-rights.json. Lines already
voiced are skipped, so a rerun only voices what's new. --audition writes a casting sample
(one line per character and language) to DIR instead.
"""
import hashlib, json, os, re, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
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
ENEMY_VOICE = {"airbnb": "influencer", "valet": "repartidor", "mirrey": "mirrey", "broker": "broker"}
EFFECTS = {
    "megaphone": ["highpass", "600", "lowpass", "3200", "overdrive", "12", "gain", "-4"],
    "phone": ["highpass", "350", "lowpass", "3000", "gain", "-1"],
    "room": ["reverb", "35", "50", "60"],
    "": [],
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


def render(model, ta, torch, speaker, lang, text, target):
    pitch, tempo, ex, fx = CAST[speaker]
    torch.manual_seed(int(hashlib.sha1(speaker.encode()).hexdigest()[:6], 16))
    wav = model.generate(text, language_id=lang, exaggeration=ex, cfg_weight=0.5, temperature=0.75)
    with tempfile.TemporaryDirectory() as tmp:
        raw, shaped = Path(tmp) / "raw.wav", Path(tmp) / "shaped.wav"
        ta.save(str(raw), wav, model.sr)
        subprocess.run(["sox", str(raw), "-r", "22050", "-c", "1", str(shaped), "silence", "1", "0.05", "0.5%", "reverse", "silence", "1", "0.05", "0.5%", "reverse",
                        "pitch", str(pitch), "tempo", str(tempo), *EFFECTS[fx], "norm", "-1"], check=True)
        target.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(shaped), "-codec:a", "libmp3lame", "-b:a", "40k", "-ac", "1",
                        "-map_metadata", "-1", "-id3v2_version", "0", "-write_xing", "0", str(target)], check=True)


def main():
    args = sys.argv[1:]
    audition = Path(args[args.index("--audition") + 1]) if "--audition" in args else None
    only = set(args[args.index("--only") + 1].split(",")) if "--only" in args else None
    import torch, torchaudio as ta
    from chatterbox.mtl_tts import ChatterboxMultilingualTTS
    model = ChatterboxMultilingualTTS.from_pretrained(device="mps" if torch.backends.mps.is_available() else "cpu")
    es = spanish()
    jobs = lines()
    if audition:
        picked = {}
        for speaker, line in jobs:
            picked.setdefault(speaker, line)
        for speaker, line in picked.items():
            for lang, text in (("en", line), ("es", es.get(line, line))):
                render(model, ta, torch, speaker, lang, text, audition / f"{speaker}-{lang}.mp3")
                print("audition", speaker, lang, flush=True)
        return
    index_path = OUT / "index.json"
    index = json.loads(index_path.read_text(encoding="utf-8")) if index_path.exists() else {"en": {}, "es": {}}
    rights = json.loads(RIGHTS.read_text(encoding="utf-8"))
    known = {a["path"] for a in rights["assets"]}
    for speaker, line in jobs:
        if only and speaker not in only:
            continue
        for lang, text in (("en", line), ("es", es.get(line))):
            if not text:
                continue
            name = f"{key(lang, text)}.mp3"
            target = OUT / lang / name
            if not target.exists():
                render(model, ta, torch, speaker, lang, text, target)
                print("voiced", speaker, lang, text, flush=True)
            index[lang][text] = f"res://assets/audio/pocket/voice/{lang}/{name}"
            path = index[lang][text]
            if path not in known:
                rights["assets"].append({"id": f"voice-{lang}-{key(lang, text)}", "kind": "voice", "path": path, "speaker": speaker,
                                         "line": text, "sha256": hashlib.sha256(target.read_bytes()).hexdigest(), "source": SOURCE, "rights": MODEL})
                known.add(path)
            index_path.write_text(json.dumps(index, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8")
            RIGHTS.write_text(json.dumps(rights, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print("voiced", sum(len(v) for v in index.values()), "lines")


if __name__ == "__main__":
    main()
