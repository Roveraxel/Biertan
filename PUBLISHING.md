# Publishing Biertan

## GitHub Pages (live now)
`cd godot && ./tools/deploy.sh` after exporting the Web build. Deploy only on request.

## itch.io (browser build, simplest store route)
1. Create the page at itch.io, kind of project: HTML, viewport 1280x720, tick "SharedArrayBuffer support" if threads are on.
2. Export: `Godot --headless --export-release Web build/web/index.html`, then remove `index.pck-*` and `*.import`.
3. Install butler, run `butler login` once.
4. `godot/tools/itch_publish.sh <user>/<game>` pushes `build/web` to the `html5` channel.
5. Store text: pitch (2-3 sentences, Transylvanian folklore hunter, 1521 Saxon villages), 5 screenshots from `/home/claude/shots`, tags
   (rpg, folklore, pixel-art, top-down, horror).

## Steam (later)
Steamworks account and fee, store page, Windows/Linux export builds, checklist before launch. Needs the owner's account.
