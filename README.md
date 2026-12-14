# trackpad-follow

Makes a Bluetooth Magic Trackpad follow a USB KVM switch between two Macs. Each Mac runs the same
small LaunchAgent. When the KVM comes to a Mac, that Mac pairs the trackpad; when the KVM leaves, it
unpairs it so the other Mac can take it. No clicks, no dialog, no trackpad power cycle.

Why: a Magic Trackpad remembers only its last host, so plain disconnect/connect does not move it
between Macs. Re-pairing does, and pairing through `IOBluetoothDevicePair` from the agent skips the
"Connection Request" dialog that `blueutil --connect` triggers.

How it works:

- The agent watches one USB device that moves with the KVM (best: the dock or hub right behind it).
- Device gone (re-checked after 1 s): unpair the trackpad.
- Device present: remove a stale pairing, pair, retry every 2 s for up to 60 s while the other Mac
  still holds it, and log the time until the trackpad's HID service (`AppleMultitouchDevice` with
  `SerialNumber` = address) appears.

## Requirements

- Two Macs on macOS 14 or later, Apple silicon. Tested on macOS 26 with Magic Trackpad fw 3.1.9.
- A USB KVM switch. The trackpad must be paired with the Mac you install on first.
- To build from source: Command Line Tools (`xcode-select --install`).

## Install

Prebuilt (no build tools), on the first Mac:

```sh
cd "$(mktemp -d)" && curl -fsSLO https://github.com/nonpapfif/trackpad-follow/releases/latest/download/trackpad-follow.zip && ditto -x -k trackpad-follow.zip . && trackpad-follow/install.sh
```

`curl` keeps the files free of the quarantine flag; a zip downloaded in a browser needs
`xattr -dr com.apple.quarantine trackpad-follow` after unzipping, because the app is ad-hoc signed.

Or from source:

```sh
git clone https://github.com/nonpapfif/trackpad-follow.git
cd trackpad-follow && ./build.sh && ./install.sh
```

`install.sh` lists USB devices and paired Bluetooth peripherals; pick the USB device that moves with
the KVM and the trackpad. Skip the questions with `USB=vvvv:pppp ADDRESS=XX:XX:XX:XX:XX:XX ./install.sh`.
Click Allow when macOS asks for Bluetooth access (the agent waits until then).

`install.sh` ends by printing the command for the second Mac. Switch the KVM there (the first Mac
then releases the trackpad), copy `build/trackpad-follow.zip` over (AirDrop works), and run it:

```sh
cd ~/Downloads && ditto -x -k trackpad-follow.zip . && USB=vvvv:pppp ADDRESS=XX:XX:XX:XX:XX:XX trackpad-follow/install.sh
```

| Item | Value |
| --- | --- |
| App | `~/Applications/TrackpadFollow.app` (ad-hoc signed) |
| LaunchAgent | `~/Library/LaunchAgents/io.github.nonpapfif.trackpadfollow.plist`, RunAtLoad + KeepAlive |
| Status | `launchctl print gui/$UID/io.github.nonpapfif.trackpadfollow \| grep -E "state\|pid"` |
| Log | `~/Library/Logs/trackpad-follow.log` |
| List devices | `~/Applications/TrackpadFollow.app/Contents/MacOS/trackpad-follow --list` |
| Uninstall | `launchctl bootout gui/$UID ~/Library/LaunchAgents/io.github.nonpapfif.trackpadfollow.plist`, then delete the plist and the app |

## Code

`main.swift` is the whole agent. `Info.plist` holds the Bluetooth usage string. `build.sh` bundles,
signs and zips; `install.sh` picks the devices, copies the app and writes the LaunchAgent. Unpairing
uses the private `IOBluetoothDevice remove` selector, as `blueutil` does.

## Log

The Mac losing the KVM logs `inactive, released in X s`. The Mac gaining it logs `active`, `pairing`,
`paired`, then `trackpad ready in X s` (time from the USB device appearing to HID up).

## Measurements

2026-12-14, Mac mini and MacBook (macOS 26), KVM switching a CalDigit TS4 dock. Times: USB device
gone on the old Mac, seen on the new Mac, trackpad ready.

| Watched device | Direction | Gone -> seen | Seen -> ready | Total |
| --- | --- | --- | --- | --- |
| Keyboard dongle behind the dock | mini -> MacBook | 7.7 s | 5.48 s | 13.2 s |
| Keyboard dongle behind the dock | MacBook -> mini | 7.6 s | 2.42 s | 10.0 s |
| Dock USB2 hub | mini -> MacBook | 3.3 s | 4.24 s | 7.6 s |
| Dock USB2 hub | MacBook -> mini | 3.3 s | 4.18 s | 7.5 s |

The gap was the same in both directions, so it is KVM/USB delay, not clock offset. Watch the device
closest to the KVM.

Repeat: switch the KVM away and back, then `tail ~/Library/Logs/trackpad-follow.log` and
`hidutil list | grep AppleMultitouchDevice`.

## Status

Active. Not yet verified: sleep/wake. Next: confirm the trackpad comes back after wake on the KVM's
Mac without clicks.

## Recovery

No state beyond the macOS Bluetooth pairing record. If the trackpad ends up on neither Mac, switch the
KVM away and back, or pair it in System Settings > Bluetooth.

## License

The Unlicense (public domain). Use it however you like.
