# A page for journalists · 2026-12-31

Slice 87. [PR #333](https://github.com/danybgoode/aomx/pull/333) and its fix, [PR #334](https://github.com/danybgoode/aomx/pull/334), merge commit `363096a1a80c`. Website only: no change to the games, the rules, the host or the database.

## Live
- https://battleforlaroma.com/prensa/ and https://battleforlaroma.com/en/press/
- Pages production `f6d8f611`, after preview `b1dc7370`: `public-363096a1a80c`, `pocket-363096a1a80c`, Meteoro `0bb3265d9861`. A first version, `b464e43eafd1` (`837cc7ba`), was live for about ten minutes before it.
- itch and Android stay on their earlier builds: same games.
- `prensa@battleforlaroma.com` forwards to the owner's inbox through Cloudflare Email Routing. The domain had no mail before; any other address on it is not delivered.

## Checked
- All checks on both pull requests and both merge commits. `site:verify` 212/212 local, 217/217 preview. In production, everything but the two press pages, which matched apart from the `email_off` marks (below).
- In Chrome, in production: the Spanish page, its images, and every link and download on it.
- A test message to the address: Cloudflare received it and delivered its own notice to the owner's inbox. Gmail hides mail sent to oneself, so the test message itself could not be seen arriving.

## Worth knowing
- Cloudflare swaps email addresses on the live domain for "[email protected]" until a script runs. The `email_off` marks in `landing/src/press.html` stop that, and Cloudflare removes the marks as it serves the page. `site:verify -- --remote` now accepts exactly that difference. Previews on pages.dev do none of this.

## Not done
- A real phone. A message from an outside mailbox. Replies from the press address: they go out from the owner's own address.
