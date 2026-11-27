# Known issues and open risks

Priorities: **P0** blocks release, **P1** should be resolved before a public
launch, **P2** is polish. Nothing here is hidden behind a passing test.

## P0

None known.

## P1

| # | Issue | Why it matters | What to do |
|---|---|---|---|
| 1 | Never played by a child. | The blueprint's top risks are too many decor options, parts that don't line up on every base, and a reveal that's too busy. There are four or fewer parts per tray, every part snaps to a fixed place on every base (checked for all 192 combinations), and the reveal is a slow swirl and a blink with no flashing. But only scripted drags and taps have tested this. | Run `docs/MANUAL_TEST.md` with real children (with their grown-ups). |
| 2 | Very small fingers may find dragging hard. | A part can be dropped anywhere on the cake, and a tap also works, but the tray cards are about 80 px wide on a small phone. | Watch the manual test; the tray could scroll with bigger cards if needed. |
| 3 | Audio has not been listened to by a person. | All sounds and the music are synthesised by code and checked only numerically. | Listen on a phone speaker and headphones; tune `tools/make_audio.py`. |
| 4 | Bundle identifier is a placeholder (`com.harry0052.cakecreatures`). | It cannot be changed after the first store upload. | Decide the final id before uploading. |
| 5 | Only a debug-signed APK was built. | Store builds need a release keystore, and iOS needs a Mac with Xcode. | Follow `docs/EXPORT.md`. |
| 6 | Kids-category compliance is not certified. | There are no ads, analytics, network use, links or purchases, and settings are behind a grown-ups gate. Apple's Kids category and Google's Designed for Families each have their own review. | Answer the store questionnaires from `docs/STORE_LISTING.md`. |

## P2

| # | Issue | Notes |
|---|---|---|
| 7 | A full shelf of favourites keeps no new friend. | The creature card says so ("un-heart one to make room"); the recipe still counts in the album. |
| 8 | Twelve recipes can all be found in about twelve bakes. | The content report shows no grinding is needed. Replay comes from moods, toppings, bases and arranging the shelf, not from more recipes. More can be added in `data/bakery.json`. |
| 9 | There is no on-screen debug overlay for state transitions (blueprint G0). | Transitions are logged (`App.state_log`) and checked by the flow test instead. |
| 10 | Drawings (cakes, parts, creatures) are not checked by the text audit. | Only labels and buttons are audited for size and contrast. |
| 11 | "Larger text" applies from the next screen, not instantly. | A toast says so. |
| 12 | English only. | All text is in `data/bakery.json` or the screen scripts. |
| 13 | The grown-ups gate is a times-table question. | It's a common pattern, but not proof of age. It guards only the settings. |
