#!/usr/bin/env python3
"""La Romita: the short match. A small board, the same from both corners, that brings its own clock, crew and rival.

    python3 scripts/romita_map.py          writes game/content/maps/romita.json
    python3 scripts/romita_map.py --look   prints the board
"""
import json, pathlib, sys

N = 28
far = lambda p: [N - 1 - p[0], N - 1 - p[1]]          # one tile, seen from the other corner
far2 = lambda p: [N - 2 - p[0], N - 2 - p[1]]         # the corner of something two by two
both = lambda p: [p, far(p)]
both2 = lambda p: [p, far2(p)]

HOUSES = [[10, 8], [16, 4], [4, 16], [18, 7], [23, 3], [12, 2], [2, 11]]
blocked = [[x + dx, y + dy] for h in HOUSES for x, y in both2(h) for dx in (0, 1) for dy in (0, 1)]
post, camp, store, home = [2, 2], [5, 6], [9, 4], [2, 5]
sources = {"comida": both([5, 4]), "materiales": both([2, 8]), "varos": both([8, 1]), "terrenos": both([7, 9])}

level = lambda **k: k
data = {
    "id": "romita",
    "map": {
        "width": N, "height": N, "blocked_tiles": blocked,
        "metro_stations": both([1, 14]), "lots": both2([9, 15]), "valet_spots": both([11, 15]),
        "district_min": [12, 12], "district_max": [15, 15],
        "resource_positions": sources["varos"], "resource_amount": 60,
        "command_posts": both2(post), "workers": both([4, 2]), "barracks_positions": both2(camp),
        "ai_district_target": [14, 13], "elevated_tiles": [], "cliff_tiles": [],
        # The giant axolotl walks the avenue through the plaza. It gets there just as the plaza opens, and early enough for whoever only stays three minutes.
        "happening": {"id": "axolotl", "first": 1300, "every": 2400, "notice": 150, "ticks": N * 10 + 180, "step_ticks": 10, "dry_ticks": 180,
                      "lane": [[0, 13], [N - 1, 14]], "gates": []},
    },
    "sources": sources,
    # Everything the short match changes. All of it lies over the common rules (rules_content.gd, _read_map).
    "quick": {
        "age": 1, "cards": ["fotocopias"],
        "fighters": ["melee", "melee", "ranged"],
        "buildings": {"barracks": both2(camp), "depot": both2(store), "housing": both2(home)},
        "rules": {
            "start": {"workers": 5, "stockpile": {"comida": 30, "materiales": 30, "varos": 40, "terrenos": 8}},
            "population": {"base_cap": 10},
            "buildings": {"command_post": {"health": 80}},
            "objectives": {"draw_tick": 4200, "district_hold_ticks": 750, "district_vision_ticks": 150, "district_varos_ticks": 300,
                           "hold_unlock_ticks": {"learner": 1500, "standard": 1500, "challenger": 1500}},
            "ai": {"levels": {
                "learner": level(scout_tick=700, district_tick=2400, attack_tick=3300, army_cap=3, raid_tick=2000, steal_tick=3000),
                "standard": level(scout_tick=400, district_tick=1600, attack_tick=3000, army_cap=7, raid_tick=2000, steal_tick=1500),
                "challenger": level(scout_tick=300, district_tick=1500, attack_tick=2800, army_cap=10, raid_tick=2000, steal_tick=1000)}},
        },
    },
}

if "--look" in sys.argv:
    rows = [["."] * N for _ in range(N)]
    for x in (6, 13, 14, 21):
        for i in range(N): rows[i][x] = rows[x][i] = "="
    for x in range(12, 16):
        for y in range(12, 16): rows[y][x] = "*"
    for x, y in blocked: rows[y][x] = "#"
    for k, ps in sources.items():
        for x, y in ps: rows[y][x] = k[0]
    for ps, c in ((both2(post), "P"), (both2(camp), "B"), (both2(store), "D"), (both2(home), "H"), (both2([9, 15]), "L")):
        for x, y in ps:
            for dx in (0, 1):
                for dy in (0, 1): rows[y + dy][x + dx] = c
    for x, y in both([1, 14]): rows[y][x] = "M"
    print("\n".join(" ".join(r) for r in rows))
else:
    out = pathlib.Path(__file__).parent.parent / "game/content/maps/romita.json"
    out.write_text(json.dumps(data, ensure_ascii=False) + "\n")
    print("wrote", out.name)
