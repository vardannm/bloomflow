# Flutter adds this file to the release build's R8 rules.

# shared_preferences_android 2.5.0 and 2.5.1 call their Kotlin code through
# JNI by method name but only keep the class names. R8 then renames the
# methods and the game hangs on its launch screen when it loads the save.
# Version 2.5.2 of the plugin ships this rule itself; keep it here until the
# plugin is upgraded.
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# path_provider_android also reaches its Android code through JNI. Audio uses
# it to cache sound files.
-keep class io.flutter.plugins.pathprovider.** { *; }
