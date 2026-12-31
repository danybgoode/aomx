"""Records lines with Microsoft Edge's two Mexican voices, Dalia and Jorge.

The owner chose them by ear on 2026-12-31: the Battle Cook ("la mandona") and the Alebrije Catapult
("carved wood") in the RTS, and four characters of Pocket. Everybody else in Pocket, the Taquero
included, keeps the voice from scripts/voice-pocket.py. To change the engine, change say().

  uv run --with edge-tts scripts/voice-mexico.py [--redo]

RTS clips go to game/assets/audio/voice/<key>.mp3, where the game finds them by their Spanish line.
Pocket clips replace the ones in game/assets/audio/pocket/voice/es. A line already recorded is skipped.
"""
import asyncio, hashlib, json, re, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
SOURCE = "scripts/voice-mexico.py"
RIGHTS = "Microsoft Edge read-aloud voice %s; no published licence for redistribution, used on the owner's decision of 2026-12-31"
DALIA, JORGE = "es-MX-DaliaNeural", "es-MX-JorgeNeural"
WOOD = "aecho=0.8:0.6:28|47:0.28|0.16,bass=g=4:f=160"
# voice, pace, pitch, effect
CLUB = {"cocinera": (DALIA, "+14%", "+4Hz", ""), "alebrije": (JORGE, "-12%", "-22Hz", WOOD),
        "trajinera": (JORGE, "+10%", "+16Hz", "")}
POCKET = {"godin": (JORGE, "-4%", "+0Hz", ""), "contadora": (DALIA, "+4%", "-8Hz", ""),
          "mirrey": (JORGE, "+4%", "+12Hz", ""), "influencer": (DALIA, "+14%", "+22Hz", "")}


def key(text):
    return hashlib.sha1(f"es|{text}".encode("utf-8")).hexdigest()[:12]


def club_lines():
    """(speaker, Spanish line) for the club fighters' own barks in game/canon.gd."""
    canon = (GAME / "canon.gd").read_text(encoding="utf-8")
    po = (GAME / "i18n/es.po").read_text(encoding="utf-8")
    spanish = dict(re.findall(r'^msgid "(.*)"\nmsgstr "(.*)"$', po, re.M))
    for who in CLUB:
        at = canon.index(f'"id": "{who}"')
        barks = canon[canon.index('"barks"', at):canon.index("}}", at)]
        for group in re.findall(r'"\w+": \[(.*?)\]', barks):
            for line in re.findall(r'"((?:[^"\\]|\\.)*)"', group):
                yield who, spanish[line].replace('\\"', '"')


async def say(text, cast, target):
    import edge_tts
    voice, pace, pitch, effect = cast
    with tempfile.TemporaryDirectory() as tmp:
        raw = Path(tmp) / "raw.mp3"
        for attempt in range(4):
            try:
                await edge_tts.Communicate(text, voice, rate=pace, pitch=pitch).save(str(raw))
                break
            except Exception:
                if attempt == 3:
                    raise
                await asyncio.sleep(2)
        quiet = "silenceremove=start_periods=1:start_threshold=-45dB"
        tail = f"areverse,{quiet},areverse"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(raw), "-af", ",".join(filter(None, [quiet, tail, effect, "loudnorm=I=-17:TP=-2"])),
                        "-ar", "24000", "-ac", "1", "-codec:a", "libmp3lame", "-b:a", "48k", "-map_metadata", "-1", "-id3v2_version", "0", "-write_xing", "0", str(target)], check=True)


async def main():
    redo, jobs = "--redo" in sys.argv, []
    club = GAME / "assets/audio/voice"
    club.mkdir(parents=True, exist_ok=True)
    listed = []
    for who, line in club_lines():
        path = club / f"{key(line)}.mp3"
        listed.append({"path": f"res://assets/audio/voice/{path.name}", "speaker": who, "line": line, "source": SOURCE, "rights": RIGHTS % CLUB[who][0]})
        if redo or not path.exists():
            jobs.append((line, CLUB[who], path))
    book = GAME / "assets/audio/pocket/audio-rights.json"
    rights = json.loads(book.read_text(encoding="utf-8"))
    mine = [a for a in rights["assets"] if a["id"].startswith("voice-es-") and a["speaker"] in POCKET]
    for a in mine:
        if redo or a["source"] != SOURCE:
            jobs.append((a["line"], POCKET[a["speaker"]], GAME / a["path"].removeprefix("res://")))
    gate = asyncio.Semaphore(4)

    async def one(job):
        async with gate:
            await say(*job)
    await asyncio.gather(*map(one, jobs))
    digest = lambda path: hashlib.sha256((GAME / path.removeprefix("res://")).read_bytes()).hexdigest()
    for a in mine:
        a.update(sha256=digest(a["path"]), source=SOURCE, rights=RIGHTS % POCKET[a["speaker"]][0])
    for a in listed:
        a["sha256"] = digest(a["path"])
    book.write_text(json.dumps(rights, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    (club / "voice-rights.json").write_text(json.dumps({"assets": listed}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    print(f"recorded {len(jobs)}: {len(listed)} club lines, {len(mine)} Pocket lines in all")


if __name__ == "__main__":
    asyncio.run(main())
