import { readFileSync } from 'node:fs';

/** The shared page for one verified run: each round's street, rival, event and result. */
const content = name => JSON.parse(readFileSync(new URL(`../../game/content/${name}`, import.meta.url), 'utf8'));
const canon = content('canon.v1.json');
const colonias = new Map(content('colonias.v1.json').colonias.map(entry => [entry.id, entry]));
const names = new Map([...canon.archetypes, ...canon.events, ...canon.rivals, ...canon.bosses].map(entry => [entry.id, entry.name]));

/** Spanish strings come from the game's own catalog (single-line entries are all the page needs). */
const spanish = (() => {
  const table = new Map();
  const unquote = text => JSON.parse(text);
  const lines = readFileSync(new URL('../../game/i18n/es.po', import.meta.url), 'utf8').split('\n');
  for (let i = 0; i < lines.length - 1; i++) {
    if (lines[i].startsWith('msgid "') && lines[i + 1].startsWith('msgstr "')) {
      try { const id = unquote(lines[i].slice(6)); const text = unquote(lines[i + 1].slice(7)); if (id && text) table.set(id, text); } catch {}
    }
  }
  return table;
})();

const COPY = {
  en: { title: 'A Pleito de Vecindad run', round: 'Round', won: 'Won', lost: 'Lost', score: 'Score',
    you: 'Your street', vs: 'against', checked: 'Checked by the Battle for La Roma Pocket host: this run was replayed move by move.',
    play: 'Play Battle for La Roma Pocket', cleared: 'Beat the Developer', reached: 'Reached round %d' },
  es: { title: 'Una partida de Pleito de Vecindad', round: 'Ronda', won: 'Ganó', lost: 'Perdió', score: 'Puntos',
    you: 'Su calle', vs: 'contra', checked: 'Verificada por el servidor de Battle for La Roma Pocket: esta partida se repitió jugada por jugada.',
    play: 'Juega Battle for La Roma Pocket', cleared: 'Le ganó al Desarrollador', reached: 'Llegó a la ronda %d' },
};
const PLAY_URL = 'https://danybgoode.itch.io/la-roma-pocket';

const escape = text => String(text).replace(/[&<>"']/g, ch => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[ch]);

export function pickLanguage(header = '') {
  return /^\s*es\b/i.test(String(header)) ? 'es' : 'en';
}

export function renderRunPage(run, verdict, language = 'en') {
  const copy = COPY[language] ?? COPY.en;
  const say = text => language === 'es' ? spanish.get(text) ?? text : text;
  const unit = who => `${escape(say(names.get(who.id) ?? who.id))} ${'★'.repeat(Math.max(1, Math.min(3, Number(who.star) || 1)))}`;
  const street = board => (board ?? []).map(unit).join(' · ') || '—';
  const rivalName = rival => rival.ghost ? String(rival.name) : say(String(rival.name));
  const rounds = (verdict.boards ?? []).map(entry => `
    <section class="${entry.won ? 'won' : 'lost'}">
      <h2>${copy.round} ${Number(entry.round)} · ${escape(say(names.get(entry.event) ?? ''))}</h2>
      <p class="result">${entry.won ? copy.won : copy.lost} ${copy.vs} ${escape(rivalName(entry.rival ?? {}))}</p>
      <p><b>${copy.you}:</b> ${street(entry.board)}</p>
      <p class="muted">${escape(rivalName(entry.rival ?? {}))}: ${street(entry.rival?.board)}</p>
    </section>`).join('');
  const where = colonias.get(run.colonia)?.name ?? '';
  const outcome = verdict.won ? copy.cleared : copy.reached.replace('%d', Number(verdict.round));
  return `<!doctype html><html lang="${language}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>${copy.title}</title>
<meta property="og:title" content="${escape(run.alias)} · ${escape(say(where))} — ${copy.score} ${Number(verdict.score)}">
<style>body{margin:0;background:#121926;color:#f6ecd6;font:16px/1.45 system-ui,sans-serif}main{max-width:520px;margin:0 auto;padding:20px 16px 40px}
h1{color:#f1c765;font-size:26px;margin:0 0 4px}h2{font-size:16px;margin:0 0 4px;color:#f1c765}section{background:#1d2736;border:2px solid #46566c;border-radius:14px;padding:12px;margin:12px 0}
section.won{border-color:#7fce8f}section.lost{border-color:#d93a52}.result{font-weight:700;margin:0 0 6px}.muted{color:#a9b3c1;font-size:14px}p{margin:4px 0}
a.play{display:block;text-align:center;background:#d93a52;color:#fff;text-decoration:none;font-weight:700;padding:14px;border-radius:14px;margin-top:18px}</style></head>
<body><main><h1>${escape(run.alias)} · ${escape(say(where))}</h1>
<p><b>${copy.score} ${Number(verdict.score)}</b> · ${escape(outcome)}</p><p class="muted">${copy.checked}</p>${rounds}
<a class="play" href="${PLAY_URL}">${copy.play}</a></main></body></html>`;
}
