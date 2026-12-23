# Bloom Flow: Garden Puzzle

Turn gold mirrors to guide sunlight to pink buds. Open flowers split light three ways and stay open. Moves are unlimited. Tap a hazard for its rule. If the garden withers, the affected tile glows red and **Try again** restarts the level for free.

| First level | What changes |
| --- | --- |
| 7 | Protect white frost flowers from sunlight, including split rays. |
| 19 | A vine connects two dials so they turn together. |
| 31 | Buds now need light and water together. Blue valves steer water. Open flowers let it through. |
| 37 | A red poison flower ends the attempt if light and water reach it together. |
| 43 | Wake a butterfly with sunlight on an earlier move before water passes. Gold wings mean it is awake. |
| 56 | Switch to night for lilac buds. Moonlight puts butterflies back to sleep and can activate poison flowers with water. |

Use **Hint** for one safe move, **Reset** to restart or **How to play** to practice the rules introduced so far.

## Windows quick start

Open this directory in VS Code with the Flutter extension. Choose **Bloom Flow • Browser preview** and press F5. Alternatively, use PowerShell from this folder.

```powershell
.\scripts\flutter.ps1 pub get --offline
.\scripts\flutter.ps1 run -d chrome --no-pub
```

This workspace has Flutter 3.47.4 in `.tools/flutter`. On a fresh checkout, install that SDK there and run the first command without --offline to populate the ignored package cache. Android builds require an Android SDK. Use macOS and Xcode for iOS.

## Development

```powershell
.\scripts\flutter.ps1 analyze --no-pub
.\scripts\flutter.ps1 test --no-pub
.\.tools\flutter\bin\cache\dart-sdk\bin\dart.exe tool/check.dart
.\scripts\flutter.ps1 build web --no-pub
```

The campaign has 120 levels across 20 chapters. The first 72 boards live in `lib/levels.dart` and the 48 expansion boards in `lib/grove_expansion.dart`. Tap the chapter name to jump between chapters. Match the colors and numbers on linked dials. Use `--dart-define=BLOOMFLOW_PLAYTEST=true` for a separate save with unlocked levels and free shop items. Flow, hazards and the hint solver live in `lib/grove.dart`. The level checker verifies the shortest safe route, confirms every hazard can trigger, and searches for unfinished positions with no safe solution. The phone test plays through every grove. Edit board drawing in `lib/board.dart`, menus in `lib/menus.dart`, garden artwork in `lib/pond.dart` and play controls in `lib/main.dart`.

The first six groves are open from the start. Finish level six to unlock level seven, then complete each new grove to open the next. The app stores one active puzzle, best scores, daily prizes and purchases locally. Rewards follow the device's calendar. Coins buy themes and single-grove guides. Hints are free, but a hint or guide limits that attempt to two stars. The redesigned campaign starts at level 1 with fresh scores. On first save, the previous campaign is archived under `garden.v1.previousCampaign`. Coins, purchases, settings, daily prizes and claimed achievements carry over. A guide active on an old board is refunded.

Android uses `games.vht.bloom_flow` and iOS uses `games.vht.bloomFlow`. Set up independent signing credentials before distribution.
