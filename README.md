# Router

Router looks after [OpenWrt](https://openwrt.org) routers from an Android phone: how they are doing, who is connected, and
the settings that LuCI has on its web pages. It is a fork of [LuCI Mobile](https://github.com/cogwheel0/luci-mobile) by
cogwheel0, with the same features, drawn in the design of [Escale](https://github.com/CommanderSouza/escale) and connected
to it. LuCI Mobile's history is this repository's history, and its licence, GPL-3.0, is this app's licence.

It has an app ID of its own, `local.luci.android`, and installs beside LuCI Mobile. The two share nothing on the phone.

## What it does

- Several saved routers, each with an optional second address for when you are away from home.
- Throughput, processor load, memory, uptime, Wi-Fi signal and interfaces on one page.
- Clients of one router or of all of them, with search by name, address or maker.
- Wi-Fi networks and radios: name, security, channel, width and country. A scan of the networks around, and joining one.
- Fixed addresses for clients, blocking a client, waking a sleeping device.
- Port forwards, traffic rules, zones and static routes.
- Host name, time zone, description and router password; starting, stopping and restarting services; SQM, adblock, UPnP
  and dynamic DNS where the router has them.
- Ping, traceroute and name lookup from the router; its system and kernel logs; traffic by client; a reboot.
- A list of what changed, and on request notifications about it in the background.

Where the router allows it, a change goes through the router's own apply-with-rollback: if the phone cannot confirm it in
time, the router goes back to what it had by itself.

## With Escale

- **Colours, roundness and look** follow the launcher as they change there. Without Escale the colours are the phone's.
- **A widget in Escale** shows the routers: whether their internet works, how many devices they have and since when they are
  on. A tap opens that router here. Escale's search can look for a device here too.
- What the two exchange is only a router's name and its state. Passwords, addresses, network names and devices stay in this
  app, and Escale cannot change anything on a router. Only Escale can ask, which the app checks by its signing key.

## How it is kept safe

Router passwords are encrypted with a key of the phone's hardware by `flutter_secure_storage`, and are left out of
Android's backups. The app asks before it trusts a certificate that nobody signed for. There are no trackers, no ads and no
servers of anybody else: the app talks to your routers only.

## Build

Flutter 3.47.1 and the Android SDK, platform 37.

```sh
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter build apk --profile --target-platform android-arm64   # a test build at full speed, app ID with .debug
flutter build apk --release
```

`LOOK=/tmp/look flutter test test/look` saves a picture of every screen, light and dark, round and square.

A release is signed with `~/.secrets/luci-android.jks`, alias `luci`, and the password in `~/.secrets/luci-android.pass`.
Without them it is built unsigned.

The `ios` folder is LuCI Mobile's and untouched; nobody builds it here. New versions of LuCI Mobile can be merged from its
`main`.

## Licence

[GPL-3.0](LICENSE), as LuCI Mobile. Icons: [Material Symbols](https://fonts.google.com/icons), Apache 2.0.
