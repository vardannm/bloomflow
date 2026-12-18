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

The 54 levels and flow rules live in `lib/grove.dart`. From chapter 7, vines join pairs of dials that always turn together. To make more levels, `dart tool/generate.dart [seed] [seconds] [min par] [max par] [vines]` searches for solvable groves with no dead ends and prints them as code. Edit board drawing in `lib/board.dart`, menus in `lib/menus.dart`, garden artwork in `lib/pond.dart`, and play controls in `lib/main.dart`. Check each level's shortest solution after changing the layout. The phone test plays through every grove.

The first six groves are open from the start. Finish level six to unlock level seven, then complete each new grove to open the next. The app stores one active puzzle, best scores, daily prizes and purchases locally. Rewards follow the device's calendar. Coins buy themes and single-grove guides. Hints are free, but a hint or guide limits that attempt to two stars. Saves store levels by name, so the order in `lib/grove.dart` can change without breaking progress.

Android uses `games.vht.bloom_flow` and iOS uses `games.vht.bloomFlow`. Set up independent signing credentials before distribution.
