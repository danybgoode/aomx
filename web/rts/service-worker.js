// Keeps one whole build on the phone, so the game opens without internet and never mixes files of two builds.
// scripts/public-export.mjs writes the build and its list of files here.
const BUILD = "$BUILD";
const FILES = $FILES;
const MINE = "la-roma-rts-";

self.addEventListener("install", event => event.waitUntil((async () => {
	const box = await caches.open(MINE + BUILD);
	let kept = 0;
	try {
		// One after another: a phone that already has them from opening the page only asks if they changed.
		for (const file of FILES) {
			const answer = await fetch(new Request(file, { cache: "no-cache" }));
			if (!answer.ok || answer.redirected) throw new Error(file + " " + answer.status);
			await box.put(file, answer);
			kept++;
			for (const page of await self.clients.matchAll({ includeUncontrolled: true })) page.postMessage({ kept, of: FILES.length });
		}
		// The page and the build must be the same one, or a release in between left half of each.
		if (!(await (await box.match("./")).text()).includes(BUILD)) throw new Error("another build");
	} catch (error) {
		await caches.delete(MINE + BUILD);
		throw error;
	}
})()));

self.addEventListener("activate", event => event.waitUntil((async () => {
	for (const name of await caches.keys()) if (name.startsWith(MINE) && name !== MINE + BUILD) await caches.delete(name);
	await self.clients.claim();
})()));

self.addEventListener("message", event => { if (event.data === "now") self.skipWaiting(); });

self.addEventListener("fetch", event => {
	const asked = new URL(event.request.url);
	const here = new URL("./", self.location);
	if (event.request.method !== "GET" || asked.origin !== here.origin || !asked.pathname.startsWith(here.pathname)) return;
	const name = event.request.mode === "navigate" ? "./" : asked.pathname.slice(here.pathname.length) || "./";
	if (!FILES.includes(name)) return;
	event.respondWith(caches.open(MINE + BUILD).then(box => box.match(name)).then(kept => kept || fetch(event.request)));
});
