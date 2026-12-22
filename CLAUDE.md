# CLAUDE.md

## Project

**ROTRBIF# of SPLORR!!** is TheGrumpyGameDev's 2026 parser fiction (Visual Basic, console), ported to Odin / `js_wasm32` on December 22, 2026. The original is in the git history up to `8a844d3`. `QUIRKS.md` lists what was kept and what changed. The repo was `tggd-rotrbif` before the port.

## Layout

- `game/` (package `game`, no JS): `game.odin` (`command` takes one line and leaves the answer in `out`), `world.odin` (places, things, how they are laid out from the seed). `game_test.odin` is `#+build !js`.
- `src/web/main.odin` (`#+build js`): `start(seed)` and `command()`. Imports `rotrbif:game` through `-collection:rotrbif=.`.
- `web/index.html`: title, log, one text field, `localStorage` (`rotrbif-of-splorr:story1`: seed and commands, typed again on load), footer credits and back links, and a hidden LootLocker feedback link (`LL_KEY` empty: no LootLocker game yet, the author's call). `__BUILD__` is stamped by `tools/build.sh`.

## Commands

```bash
tools/test.sh               # native tests, wasm type check
tools/build.sh [--size]     # build/web
tools/make_shots.sh         # screenshots and cover from the real build (headless Chrome + tools/shot.html)
tools/pages.sh              # shipping build to docs/ for GitHub Pages; never commits or pushes
tools/ship.sh [--push]      # test, size build, zip; pushes to itch ONLY with --push. shippit.sh wraps it
```

## Rules (from the vault, `/home/yermom/git/bok-of-splorr/splorr`, `Home.md` first; note `Games/ROTRBIF of SPLORR!!.md`)

- Never `git push` or ship unless the user says so ("push" is `git push`; "ship" is itch.io). One ship a day through Coxswain (`ship_today` first).
- It is a really bad IF on purpose: do not add help, better errors, forgiving input or fixed grammar, and do not describe them as problems.
- No command is given away on the page, in screenshots or in the itch copy. The hints are the author's crosshatched red pictures.
- Changing the rules, the world or the dice: change the number in the page's `SAVE_KEY`, because old stories are played again from their commands.
