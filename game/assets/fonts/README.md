# Fonts

Both fonts are under the SIL Open Font License 1.1 (licenses alongside).

- `anton-latin.woff2`: Anton, Latin subset, the same file the landing page serves. Display type in La Roma Pocket.
- `noto-symbols-subset.woff2`: ten glyphs (★ ☆ ♥ ♡ ☝ ✓ ▶ ⏩ ✕ ⏸) from Noto Sans Symbols 2 (`@fontsource/noto-sans-symbols-2@5.1.0`), cut with `pyftsubset --text='★☆♥♡☝✓▶⏩✕⏸'`. Web builds have no system fallback font, so any new symbol must be added here first.
