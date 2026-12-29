# Fonts

All four fonts are under the SIL Open Font License 1.1 (licenses alongside).

- `anton-latin.woff2`: Anton, Latin subset, the same file the landing page serves. Display type in La Roma Pocket.
- `noto-symbols-subset.woff2`: ten glyphs (★ ☆ ♥ ♡ ☝ ✓ ▶ ⏩ ✕ ⏸) from Noto Sans Symbols 2 (`@fontsource/noto-sans-symbols-2@5.1.0`), cut with `pyftsubset --text='★☆♥♡☝✓▶⏩✕⏸'`. Web builds have no system fallback font, so any new symbol must be added here first.
- `bungee-regular.ttf`: Bungee by David Jonathan Ross (github.com/google/fonts, `ofl/bungee`), the full regular weight. Rótulo display type on La Roma Pocket's main action buttons, chosen in the 2026-12-09 Pocket polish review.
- `jersey-15-roma.woff2`: Jersey 15 by the Soft Type Project (github.com/scfried/soft-type-jersey), Latin subset, drawn larger in its box so it fits where the older sign lettering was. Pixel lettering for the RTS: names, buttons and numbers. Rebuild with `python art/pixel/menu.py --letters Jersey15-Regular.ttf OUT.woff2`.
