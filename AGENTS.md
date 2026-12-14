Apply `$project-standards`.

# Constraints

- One Swift file (`main.swift`), Swift 5 mode, no dependencies, no comments, English only.
- Pairing goes through `IOBluetoothDevicePair` so no Connection Request dialog appears; do not add
  Accessibility auto-clicking unless that stops working.
- Unpair uses the private `IOBluetoothDevice remove` selector (as blueutil does).
- Public repository: keep device addresses and personal domains out of tracked files.
- Any run that unpairs or pairs takes the trackpad away from the owner: ask before running it.
- The second Mac has no remote access; give the owner copy-paste steps.

# Verification

- `./build.sh && build/trackpad-follow/TrackpadFollow.app/Contents/MacOS/trackpad-follow --list`
- `./install.sh` (or with `USB=` and `ADDRESS=`)
- `launchctl print gui/$UID/io.github.nonpapfif.trackpadfollow | grep -E "state|pid"`
- After a KVM switch: `tail ~/Library/Logs/trackpad-follow.log` shows `trackpad ready in X s`.
- `hidutil list | grep AppleMultitouchDevice`
