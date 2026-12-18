# raemote.github.io

The website for [Raemote](https://github.com/raemote/raemote_cli) — served at
**<https://raemote.github.io>**.

- What it is: your self-hosted dashboards, admin panels, and dev servers —
  the apps with no native client of their own — on your iPhone or iPad, or in
  any browser with `raemote connect`, over an end-to-end encrypted connection.
  Apps that already have native clients (Jellyfin, Home Assistant, Immich) work
  too. Optional SSH runs over the same tunnel. One install, one QR scan, no
  account, no VPN, no port forwarding.
- A guide in English and Chinese: [`get-started.html`](get-started.html),
  [`zh/`](zh/).

## Layout

```
index.html            landing page (English)
get-started.html      setup guide (English)
zh/index.html         landing page (中文)
zh/get-started.html   setup guide (中文)
assets/site.css       the only stylesheet — light and dark, no webfonts
assets/logo.svg       vector mark (also the app's icon artwork)
assets/*.svg          diagrams, themed via prefers-color-scheme inside the SVG
assets/favicon.png    raster icon (sized down from raemote_cli/Raemote_ICON.png)
assets/og.png         social preview image
```

Hand-written HTML and CSS on purpose: no framework, no build step, no
JavaScript except a few lines that reveal the copy buttons (they stay hidden
without scripting). The pages load no third-party resources.

## Working on it

```sh
python3 -m http.server 8080      # then open http://127.0.0.1:8080/
```

Publishing is branch-based GitHub Pages (Settings → Pages → Deploy from a
branch, `main` / root), so a push to `main` is the whole deploy.

## Keeping it honest

The site describes what the software actually does today. When you change the
product, update the pages in the same commit:

- install one-liner and the Gitee mirror (`raemote_cli/install.sh`)
- pairing, device management, discovery, and every `raemote connect` claim
  (`raemote_cli/README.md` — the `## Connect` section is the source of truth
  for the browser client's ports, flags and behaviour)
- optional SSH forwarding, the iOS SSH Shell and key-type choice, and the
  `scp`/`sftp` ProxyCommand examples (`raemote_cli/README.md` — the `## SSH`
  section; `raemote_ios/Raemote Connector/README.md` — SSH key choice)
- push notifications and the Pro subscription (`raemote_cli/README.md` —
  `## Push notifications`; `raemote_ios/Raemote Connector/README.md`;
  `raemote_push_relay/worker/src/plan-policy.json` for the free/pro limits)
- the iOS feature list and the Safari "Not Secure Connection Warning" note
  (`raemote_ios/Raemote Connector/README.md`), including iPhone/iPad support,
  iOS/iPadOS 18.6 support, Local Network permission, the one-app-at-a-time
  foreground Safari screen, CLI-only management of other paired devices, and the
  lack of an iOS outbound-proxy setting
- the HTTPS-only limitation in the "What Raemote does not do" section

Screenshots and a short demo video are still missing; the pages are built to
degrade gracefully without them.

## Hosting

GitHub Pages, published from `main` (branch-based, no CI):
<https://github.com/raemote/raemote.github.io>. The pages themselves load
nothing from third parties, so they render on any network that can reach
GitHub Pages.

## License

AGPL-3.0-or-later, matching the server and the iOS app. See [LICENSE](LICENSE).
