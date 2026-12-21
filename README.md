# Bloom Flow: Garden Puzzle

Turn gold mirrors and blue valves to bring water and light to each bud. Pink flowers need sunlight and lilac flowers need moonlight. A flower that opens lets water pass and splits light three ways. Use Hint for the next turn or Reset to start the grove again. The music and effects can be switched independently in audio settings.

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

The campaign has 102 groves across 17 chapters. The original groves and flow rules live in `lib/grove.dart`; chapters 10–17 are in `lib/grove_expansion.dart`. The new groves mix four- to six-flower layouts, day/night sequences, flower cascades and up to three linked vine pairs. Their shortest solutions take 17–25 moves, with the hardest groves near the end. Tap the chapter name in the level picker to jump directly to a chapter. From chapter 7, vines join pairs of dials that always turn together. Follow the vine color or match the numbered tags on its two dials; unlinked dials have no tag. To make more levels, `dart tool/generate.dart [seed] [seconds] [min par] [max par] [vines]` searches for solvable groves with no dead ends and prints them as code. Edit board drawing in `lib/board.dart`, menus in `lib/menus.dart`, garden artwork in `lib/pond.dart`, and play controls in `lib/main.dart`. Check each level's shortest solution after changing the layout. The phone test plays through every grove.

The first six groves are open from the start. Finish level six to unlock level seven, then complete each new grove to open the next. The app stores one active puzzle, best scores, daily prizes and purchases locally. Rewards follow the device's calendar. Coins buy themes and single-grove guides. Hints are free, but a hint or guide limits that attempt to two stars. The expansion follows the original 54 groves, so existing scores, unlocks, and active puzzles keep their level numbers.

Android uses `games.vht.bloom_flow` and iOS uses `games.vht.bloomFlow`. Set up independent signing credentials before distribution.
