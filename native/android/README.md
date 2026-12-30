# The RTS as an Android app

The same game as the Web, built by `npm run android:export` (`scripts/android-export.mjs`) as an APK to install by hand and an AAB for Google Play. Package `com.battleforlaroma.rts`, Android 7 and up, target 36. The name of the package can't change once Google Play has it.

- **Tools:** OpenJDK 17 (`brew install openjdk@17`) and an Android SDK (`brew install --cask android-commandlinetools`, then `sdkmanager "platform-tools" "build-tools;36.1.0" "platforms;android-36"`). `AOMX_JAVA_HOME` and `AOMX_ANDROID_SDK` point elsewhere. Your Godot editor settings are not touched.
- **Key:** `key.jks` and `password` in `~/.config/la-roma-android`, never in the repo. Whoever installed the app only gets updates signed with that same key, so it needs a backup. For Google Play, give Play App Signing this key instead of letting it make one: then a phone with the APK can move on to the store's.
- **To try it:** `AOMX_ANDROID_TEST=1` marks what it sends as test play, `AOMX_ANDROID_ONLY=apk` skips the AAB, `AOMX_ALLOW_DIRTY=1` takes uncommitted changes.
- **What differs from the Web:** Back closes the last thing that opened (`go_back` in `skirmish_main.gd`), files go through the phone's own window, there is no EXIT, and the size comes from the screen's dots per inch.

The icons come from `game/assets/brand/app-icon.svg` with `node scripts/phone-pictures.mjs`.
