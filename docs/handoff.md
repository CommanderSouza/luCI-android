# Handoff: Router, from LuCI Mobile

For Claude Code on Ricardo's machine: review, try on the phone, publish. Written 2026-12-30. Escale's half is on
`duet/router` in `escale`, with its own `docs/handoff-router.md`; this file has the order for both.

Ricardo asked for LuCI Mobile with only the design changed to Escale's, and connected to Escale. So every feature is
upstream's and works as upstream's. This branch, `duet/escale`, starts at LuCI Mobile's `main` (c46b8ca, version 2.0.1+15)
with its whole history. The repository was empty: this is its first branch, and it becomes `main`.

## What changed

- **An app of its own.** App ID `local.luci.android`, name Router (Roteador), its own icon, the README rewritten with the
  credit. The Android code is at `local.luci.android`. LuCI Mobile's store texts, badges, release workflows and scripts are
  gone; its CI stays.
- **The design.** Every screen follows Escale live, by `docs/look.md` in `escale`: palette, roundness (0 is square), grouped
  rows, type, Material Symbols. Without Escale the colours are the phone's. The colours of a signal's strength stay.
- **Escale.** `<app ID>.escale` answers `status` and `refresh`, to Escale only: name, reachable, internet, number of devices
  and uptime of each saved router. `local.luci.action.OPEN` (extra `id`) opens a router, Android's `ACTION_SEARCH` searches
  the devices.
- **Brazilian Portuguese**, beside upstream's 14 languages.

## Read these most carefully

1. `android/app/src/main/AndroidManifest.xml` and `android/app/src/main/kotlin/local/luci/android/ShareWithEscale.kt`: what
   leaves the app. `local/escale/integration/EscaleProvider.kt` is `escale`'s client file, unchanged.
2. `lib/services/share_with_escale.dart`: runs without a screen, signs in with the saved password and asks three questions.
3. `MainActivity.kt`, `lib/services/launch_request.dart` and `_show` in `lib/screens/main_screen.dart`: what other apps can
   open here. Any app can send these; they only switch to a saved router or fill in a search.
4. `lib/design/escale_theme.dart` and `local/escale/theme/EscaleTheme.kt`: the theme from the provider to Flutter.
5. `lib/widgets/platform_ui/src/escale_group.dart`: the rows every screen is made of.
6. `android/app/build.gradle.kts`: signing, and `profile` as the test build.

## Build and test

Flutter 3.47.1, Android platform 37, NDK 28.2.13676358.

```sh
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
dart tool/platform_ui_lint.dart
flutter test                                    # 861 tests, and 176 look tests
LOOK=/tmp/look flutter test test/look           # a picture of 44 views, light and dark, roundness 0 and 24
flutter build apk --profile --target-platform android-arm64   # test build, local.luci.android.debug
flutter build apk --release --target-platform android-arm64
```

With `--base-ref c46b8ca` the lint reports one entry, `lib/design/escale_theme.dart`: a new file that may name Material
types. CI runs it that way only for a push onto an earlier `main`, so not for the first one.

## Never tried

Tried: the test build on a simulated phone (Android 14, x86-64) against a small pretend router over HTTP. Signing in, signing in
again by itself, the dashboard with live traffic, a search and a router opened from outside, cold and warm. An app that posed as a
test Escale got the routers' state, also after a force stop and with the router off; `adb shell content call` was refused. The
minified release build, signed with a throwaway key, signed in there too, and again by itself after a force stop.

Not tried: a real router, HTTPS and the router's own certificate, saving any setting to a router, a real phone, the theme following a
real Escale, notifications in the background, two routers at once in the widget, and a release Escale asking a release Router, which needs
the two release keys.

## To test on the phone, most important first

1. Install the release beside LuCI Mobile. Add a WR3000 by its address; the password is accepted and the dashboard fills.
2. Close the app, open it again: it signs in by itself.
3. HTTPS with the router's own certificate: the warning shows, and after accepting it the app works.
4. Escale's roundness to 0 and to 24, another palette, light and dark: Router follows at once, on every tab and in the sheets.
5. Escale's Routers widget: both routers, the right number of devices (those with an address from the router), "Internet
   works". A tap opens that router.
6. Leave the Wi-Fi with the widget on the screen: within a minute or two the routers are out of reach, with when they were
   last seen. Back on the Wi-Fi they return.
7. Force stop Router, go to the home screen: the widget still fills in by itself.
8. Sign out in Router: the widget asks to open it, and names no router.
9. In Escale, search a device's name and press Router: Clients opens with that search.
10. Change something small and undo it: a Wi-Fi network's name, a fixed address, a blocked client. The router's rollback shows.
11. Restart a service, then the router; the app waits and reconnects.
12. Notifications in the background: turn on, allow, pull the WAN cable, wait 15 to 30 minutes.
13. Wi-Fi scan, port forward, logs, ping, traffic by client: they open and fill in.
14. The phone in Portuguese: no English left on the screens you know, nothing cut off.
15. Large font and TalkBack on the dashboard and Clients.

## Publish

1. Make the key, once, and keep a copy as with the others:
   `keytool -genkeypair -keystore ~/.secrets/luci-android.jks -alias luci -keyalg RSA -keysize 4096 -validity 10000`, with
   the password in `~/.secrets/luci-android.pass` (one line, for store and key).
2. Its certificate: `keytool -list -v -keystore ~/.secrets/luci-android.jks -alias luci`, the SHA-256, lower case, without
   colons, goes into `CompanionApp.Router` in `escale` in place of `null`. Until then a release Escale shows no routers.
3. Push this branch as `main` and make it the default branch. Then raise the version as you like: it is still upstream's.
4. Release Router first, then Escale with the certificate in it.
5. Delete `duet/escale` and this file.

Router reads the theme of any installed Escale; only the live change and the widget need the new Escale.

## What I chose

- **Name and ID.** "Router" and `local.luci.android`, like Store and Mail. Easy to change before the first release, not after.
- **minSdk 26** (upstream 24), as the icon is an adaptive one only.
- **Left as upstream's:** the `ios` folder and the iOS look, `CONTRIBUTING.md`, `PRIVACY_POLICY.md`, the reviewer (demo) mode,
  and the marker "(LuCI Mobile)" in the names of firewall rules, so that both apps know each other's rules.
- **Devices in the widget** are those the router gave an address (DHCP). Counting Wi-Fi clients takes more questions.
- **The widget asks while it is on the screen**, once a minute, and the router at most every 45 seconds. Android gives an app
  in the background no network, so Router answers while Escale waits for it.
- **No switches in the widget** and nothing that restarts a router: Escale can only look.
