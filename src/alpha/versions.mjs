export const gameVersion = 'godot-4.7.2-skirmish-17';
export const currentContentVersion = 'la-roma-world-11';
// Every earlier release that may still report events, oldest first.
export const previousVersions = [
  { game: 'godot-4.7.2-skirmish-12', content: 'la-roma-world-6' },
  { game: 'godot-4.7.2-skirmish-13', content: 'la-roma-world-7' },
  { game: 'godot-4.7.2-skirmish-14', content: 'la-roma-world-8' },
  { game: 'godot-4.7.2-skirmish-15', content: 'la-roma-world-9' },
  { game: 'godot-4.7.2-skirmish-16', content: 'la-roma-world-10' }
];
export const wonderContentVersions = ['la-roma-wonder-1', 'narvarte-wonder-1', 'copilco-wonder-1', 'la-roma-medium-wonder-1', 'la-roma-large-wonder-1', 'insurgentes-wonder-1', 'estadio-wonder-1', 'castillo-wonder-1', 'xochimilco-wonder-1'];
// Maps that arrived after the first Wonder release never report events from it.
export const legacyWonderContentVersions = wonderContentVersions.filter(content => !['la-roma-medium-wonder-1', 'insurgentes-wonder-1', 'estadio-wonder-1', 'castillo-wonder-1', 'xochimilco-wonder-1'].includes(content));
export const legacyGameVersion = 'godot-4.7.2-skirmish-7';
export const legacyContentVersion = 'la-roma-world-5';
export const pilotGameVersion = gameVersion;
export const pilotContentVersion = currentContentVersion;
export const objectiveVersions = [legacyGameVersion, ...previousVersions.map(version => version.game), gameVersion];
export const campaignVersions = [
  { game: legacyGameVersion, content: legacyContentVersion },
  ...previousVersions,
  { game: gameVersion, content: currentContentVersion }
];
// La Roma Pocket shares the canon, not the skirmish rules.
export const pocketModes = ['pleito', 'hora_pico', 'bronca', 'turnos', 'mudanza'];
export const pocketVersions = [{ game: 'godot-4.7.2-pocket-1', content: 'la-roma-canon-1' }];
export const supportedVersions = [
  ...pocketVersions,
  { game: 'godot-4.7.2-skirmish-1', content: 'original-skirmish-map-1' },
  { game: 'godot-4.7.2-skirmish-1', content: 'la-roma-prototype-1' },
  { game: 'godot-4.7.2-skirmish-2', content: 'la-roma-strategy-2' },
  { game: 'godot-4.7.2-skirmish-3', content: 'la-roma-warfare-3' },
  { game: 'godot-4.7.2-skirmish-4', content: 'la-roma-opponent-4' },
  { game: 'godot-4.7.2-skirmish-5', content: legacyContentVersion },
  { game: 'godot-4.7.2-skirmish-6', content: legacyContentVersion },
  { game: legacyGameVersion, content: legacyContentVersion },
  ...legacyWonderContentVersions.map(content => ({ game: legacyGameVersion, content })),
  ...previousVersions,
  ...previousVersions.flatMap(({ game }) => wonderContentVersions.map(content => ({ game, content }))),
  { game: gameVersion, content: currentContentVersion },
  ...wonderContentVersions.map(content => ({ game: gameVersion, content })),
];
