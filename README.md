# Cake Creatures

**[Play it in your browser](https://harry0052.github.io/cake-creatures/)**: on a computer it runs inside a phone frame (use the mouse as a finger); on a phone it opens full screen. No install, nothing to sign up for.


An original, calm creative game for young children, for phones, built with
**Godot 4.7** and GDScript.

Pick a cake base, then drag frosting, ears and eyes onto it. A part dropped
anywhere on the cake snaps into its own place, and tapping a part works too.
Press **Bake!** and the cake wakes up as a little animal friend: the frosting
swirls out into a tail, the eyes blink and it starts to move in its own mood.

The ears choose the animal and the frosting its flavour. Together they make
each of the twelve recipes in the album, which always shows what goes into a
recipe you haven't found yet, so there's no guessing. The eyes choose a mood
(happy, sleepy, excited or silly). If something is missing, its place glows
on the cake, the tray turns to it and a short line says what to add. Baking
always makes a friend; there's no failing and no losing.

Friends live on the bakery shelf. Tap one to make it a favourite (favourites
stay when the shelf is full), or drag it to another place. New recipes open
themed trays (Garden, Party, Cosy) with more bases, ears, eyes and toppings,
and the bakery can be sunny or starry.

Portrait only, and fully offline. There are no accounts, ads, analytics,
purchases, links or chat. The settings sit behind a grown-ups gate.

| Cake Creatures | Decorate your cake | Drag parts onto it | Bake and it wakes up | Meet your new friend | Fill your bakery shelf | Twelve recipes to find | A starry bakery |
|---|---|---|---|---|---|---|---|
| ![](store/screenshots/01_cake_creatures.png) | ![](store/screenshots/02_decorate_your_cake.png) | ![](store/screenshots/03_drag_parts_onto_it.png) | ![](store/screenshots/04_bake_and_it_wakes_up.png) | ![](store/screenshots/05_meet_your_new_friend.png) | ![](store/screenshots/06_fill_your_bakery_shelf.png) | ![](store/screenshots/07_twelve_recipes_to_find.png) | ![](store/screenshots/08_a_starry_bakery.png) |

## Status

Release candidate for a first small launch. What that means precisely:

- **Verified here:**
  - Automated tests of the rules:
    - every base takes every part, and every recipe works on every base (T01);
    - a missing part glows on the cake with a short line saying what to add (T02);
    - the cake on the stand and every friend on the shelf are saved exactly (T03);
    - baking a recipe again gives no second reward, and trays open once (T04);
    - nothing goes online, and there are no logins or text fields (T05);
    - every movement is slow, small and stops entirely with reduce motion (T06);
    - snapping, undo and reset, the shelf and favourites, save repair, random stress.
  - A content report that plays every recipe from a fresh save.
  - An automated play-through with real touch input, at four portrait screen sizes, with larger text and on a simulated notched phone. It covers:
    - Bake on a bare cake (the guidance);
    - frosting dragged onto the cake, ears and eyes tapped, undo;
    - the app sent to the background;
    - pause;
    - the bake and the creature card;
    - the same recipe again;
    - a favourite, a friend dragged along the shelf, the starry bakery;
    - the album;
    - the grown-ups gate, and "All sound off".

    On every child-facing screen it checks that no text is smaller than 16 px, that all text has enough contrast, that every button is at least 48 px, and that nothing leads outside the game.
  - A 20-minute random-input soak.
  - A debug Android build.

  Numbers and raw evidence are in [docs/TEST_REPORT.md](docs/TEST_REPORT.md).
- **Not verified here:**
  - Play by real children on a physical phone or tablet.
  - How the sound actually sounds.

  See [docs/MANUAL_TEST.md](docs/MANUAL_TEST.md).
- **Needs you:** developer accounts, signing keys, a final bundle identifier and the store submission itself. See [docs/EXPORT.md](docs/EXPORT.md).

Known issues are listed, with priorities, in [docs/BUGS.md](docs/BUGS.md).

## How to play

- **Decorate.** Choose a tray with the round buttons (bases, frosting, ears, eyes, toppings).
  - Drag a part onto the cake, or tap it.
  - Each part has one place, so a new frosting replaces the old one.
  - Undo takes back the last change, and the bin clears the decorations.
  - Parts with a lock wait for their tray to open; tapping one says how many recipes open it.
- **Bake.** A cake needs frosting, ears and eyes; a topping is a bonus.
  - If something is missing, its place glows and the tray turns to it.
  - The cake wakes up, and the card says whether it's a new recipe, a new mood or an old friend.
- **The shelf.** Twelve places.
  - When it's full, a new friend replaces the oldest one that isn't a favourite.
  - Tap a friend to make it a favourite; drag it to move it.
  - The eye button swaps between the sunny and the starry bakery.
- **The album.** All twelve recipes. Each one found shows its creature and a star for every mood it's been baked in; each one not found yet shows its ears and frosting.
- **Settings** (behind a simple grown-ups question):
  - music and sound volumes;
  - "All sound off";
  - vibration;
  - reduce motion, which keeps the creatures still;
  - larger text;
  - reset progress.

## Run it

1. Install [Godot 4.7.x](https://godotengine.org/download) (standard build).
2. Open `project.godot` in the editor and press Play, or from a terminal:

```bash
godot --path .
```

## Tests

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . --script res://tests/run_tests.gd
```

The second command exits non-zero if any test fails. The automated
play-through needs a display (use `xvfb-run` on a headless box):

```bash
tools/run_bot.sh bot_smoke.gd /tmp/cake-shots 390x844
```

`tools/collect_evidence.sh` runs everything and refreshes `docs/evidence/`.
`tools/make_test_report.py` then rebuilds `docs/TEST_REPORT.md` from it.

## Project layout

```text
main.tscn               boot scene
scenes/                 home, the bakery shelf, the decorating counter, the album
scripts/core/           boot, palette, content loading, the save model
scripts/game/           the cake (slots, snapping, undo), the bakery (recipes, trays, shelf), creature moods
scripts/ui/             screens and the drawings (cakes, parts, creatures)
kit/                    shared foundation: save file, audio, screen flow, clock, widgets, test tools
data/                   bakery.json (parts, slots, trays, recipes, moods, backgrounds, tuning)
assets/                 fonts (OFL), synthesised audio, icons
tests/                  headless tests and play-test bot scenarios
tools/                  content and asset tools (recipe report, audio, icons, evidence, report)
docs/                   test report, device test plan, export steps, store listing, bugs
```

`scripts/game/` holds every rule with no nodes. The screens only draw it and
feed it drags and taps, so the tests, the content report and the bots use
exactly the rules a child meets.

## Making recipes

- Parts, trays and recipes live in `data/bakery.json`. A recipe is a pair of ears and a frosting; a tray opens after a number of recipes is found.
- After a change, play every recipe from a fresh save again:

```bash
godot --headless --path . --script res://tools/recipe_report.gd
```

- Sound is rendered by `tools/make_audio.py`, and icons by `tools/make_icons.gd`.

## Browser preview

The playable page linked at the top is the game's real web export (Godot,
single-threaded, so it runs on plain static hosting) inside a phone-frame page.
It lives on the `gh-pages` branch and is served by GitHub Pages. To rebuild it:

```bash
tools/make_web_preview.sh /tmp/preview
```

Then commit the contents of that folder to `gh-pages`. Progress in the browser
is saved in the browser's own storage.

## Credits and licences

Game design, cakes, creatures, code, art and audio in this repository are
original to this project. See [LICENSE.md](LICENSE.md) for terms and
third-party notices: the Godot Engine, and the Nunito and Baloo 2 fonts under
the SIL Open Font License. The design brief this was built from is kept as
[GAME_BLUEPRINT.md](GAME_BLUEPRINT.md).
