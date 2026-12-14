#!/bin/zsh
set -euo pipefail
cd "${0:A:h}"
src=TrackpadFollow.app
[[ -d $src ]] || src=build/trackpad-follow/TrackpadFollow.app
label=io.github.nonpapfif.trackpadfollow
app=$HOME/Applications/TrackpadFollow.app
plist=$HOME/Library/LaunchAgents/$label.plist
pick() {
  local items=("${(@f)$($src/Contents/MacOS/trackpad-follow --list | grep "^$1 " | cut -d' ' -f2-)}")
  local i n
  print -u2 "$2"
  for i in {1..$#items}; do print -u2 "  $i) $items[$i]"; done
  print -nu2 "Number: "
  read n
  print ${items[$n]%% *}
}
usb=${USB:-$(pick usb "USB device that moves with the KVM (best: the hub or dock right behind it):")}
address=${ADDRESS:-$(pick bt "Magic Trackpad:")}
if [[ ! $usb =~ '^[0-9a-f]{4}:[0-9a-f]{4}$' || ! $address =~ '^([0-9A-F]{2}:){5}[0-9A-F]{2}$' ]]; then
  print -u2 "invalid choice: usb=$usb address=$address"
  exit 1
fi
launchctl bootout gui/$UID $plist 2>/dev/null && sleep 1 || true
mkdir -p $HOME/Applications $HOME/Library/LaunchAgents $HOME/Library/Logs
rm -rf $app
cp -R $src $app
xattr -cr $app
cat > $plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$label</string>
	<key>ProgramArguments</key>
	<array>
		<string>$app/Contents/MacOS/trackpad-follow</string>
		<string>$address</string>
		<string>$usb</string>
	</array>
	<key>RunAtLoad</key>
	<true/>
	<key>KeepAlive</key>
	<true/>
	<key>ProcessType</key>
	<string>Interactive</string>
	<key>StandardOutPath</key>
	<string>$HOME/Library/Logs/trackpad-follow.log</string>
	<key>StandardErrorPath</key>
	<string>$HOME/Library/Logs/trackpad-follow.log</string>
</dict>
</plist>
PLIST
launchctl bootstrap gui/$UID $plist
print "installed; log: tail -f ~/Library/Logs/trackpad-follow.log"
print "other Mac: cd ~/Downloads && ditto -x -k trackpad-follow.zip . && USB=$usb ADDRESS=$address trackpad-follow/install.sh"
