// The site's first address sends its pages to battleforlaroma.com. _routes.json runs this only for pages: the games'
// files and service workers are served directly, so offline copies kept there can retire (old-address-worker.js).
export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.hostname === 'battle-for-la-roma.pages.dev') {
      return Response.redirect(`https://battleforlaroma.com${url.pathname}${url.search}`, 301);
    }
    return env.ASSETS.fetch(request);
  },
};
