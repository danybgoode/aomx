// Keeps one whole build on the phone, so the game opens without internet and never mixes files of two builds.
// scripts/public-export.mjs writes the build and the SHA-256 of each of its files here.
const BUILD = "$BUILD";
const FILES = $FILES;
const MINE = "la-roma-rts-";
const names = Object.keys(FILES);
const print = async answer => [...new Uint8Array(await crypto.subtle.digest("SHA-256", await answer.arrayBuffer()))].map(b => b.toString(16).padStart(2, "0")).join("");

self.addEventListener("install", event => event.waitUntil((async () => {
	const box = await caches.open(MINE + BUILD);
	let kept = 0;
	try {
		// One after another: a phone that already has them from opening the page only asks if they changed.
		for (const file of names) {
			const answer = await fetch(new Request(file, { cache: "no-cache" }));
			if (!answer.ok || answer.redirected) throw new Error(file + " " + answer.status);
			// For some minutes after a release the site can still hand out an old file.
			if (FILES[file] !== await print(answer.clone())) throw new Error(file + " is from another build");
			await box.put(file, answer);
			kept++;
			for (const page of await self.clients.matchAll({ includeUncontrolled: true })) page.postMessage({ kept, of: names.length });
		}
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
	if (!names.includes(name)) return;
	event.respondWith(caches.open(MINE + BUILD).then(box => box.match(name)).then(kept => kept || fetch(event.request)));
});
