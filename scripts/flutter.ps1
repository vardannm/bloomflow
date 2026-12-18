$root = Split-Path $PSScriptRoot -Parent
$env:PUB_CACHE = "$root\.pub-cache"
$env:GRADLE_USER_HOME = "$root\.tools\gradle-cache"
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$env:FLUTTER_ROOT = "$root\.tools\flutter"
$cache = "$env:FLUTTER_ROOT\bin\cache"
Push-Location $root
try {
  # Use the bundled tool snapshot for offline development.
  if (Test-Path "$cache\flutter_tools.snapshot") {
    & "$cache\dart-sdk\bin\dart.exe" "$cache\flutter_tools.snapshot" @args
  } else {
    & "$env:FLUTTER_ROOT\bin\flutter.bat" @args
  }
  exit $LASTEXITCODE
} finally { Pop-Location }
