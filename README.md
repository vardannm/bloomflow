# Bloom Flow: Garden Puzzle

Turn gold mirrors and blue valves to bring water and light to each bud. Pink flowers need sunlight and lilac flowers need moonlight. A flower that opens lets water pass and splits light three ways. Use Hint for the next turn or Undo to try another route.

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

Edit the six levels and flow rules in `lib/grove.dart`, board drawing in `lib/board.dart`, and screen controls in `lib/main.dart`. Check each level's shortest solution after changing the layout. The phone test plays through every grove.

Android uses `games.vht.bloom_flow` and iOS uses `games.vht.bloomFlow`. Set up independent signing credentials before distribution.
