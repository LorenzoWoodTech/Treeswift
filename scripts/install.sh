#!/bin/bash
# Builds Treeswift and installs it in /Applications, here and on the Macs named.
#
#   scripts/install.sh            # this Mac
#   scripts/install.sh studio     # this Mac, then each ssh host named
#
# Signed ad hoc (the project names Dan's team), so it runs on any Mac it is copied to over ssh.
# A Treeswift that is open keeps running the old build until it is quit and opened again.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
xcb="${XCB:-$HOME/Developer/Prodcore/scripts/xcb}"
build=(-project "$root/Treeswift.xcodeproj" -scheme Treeswift -configuration Release
  -destination 'platform=macOS' CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM=)

# Through Prodcore's build queue when this Mac has it, so it waits its turn for a build seat.
if [ -x "$xcb" ]; then
  XCB_HERE="this Mac installs it" XCB_NO_CACHE=1 XCB_NO_INSTALL=1 "$xcb" treeswift "${build[@]}" build
  app="$HOME/Library/Caches/Prodcore-DerivedData/treeswift/Build/Products/Release/Treeswift.app"
else
  xcodebuild "${build[@]}" -derivedDataPath "$root/.build/install" build
  app="$root/.build/install/Build/Products/Release/Treeswift.app"
fi
codesign --verify --deep "$app"

# The new copy lands beside the old one first, so a copy cut short never leaves a broken app.
swap='set -e; cd /Applications; rm -rf .Treeswift-old.app; [ ! -d Treeswift.app ] || mv Treeswift.app .Treeswift-old.app
mv .Treeswift-new.app Treeswift.app; rm -rf .Treeswift-old.app
codesign --verify --deep Treeswift.app
echo "Installed Treeswift on $(scutil --get ComputerName)"
if pgrep -xq Treeswift; then echo "It is open there: quit and reopen it for the new build"; fi'

rsync -a --delete "$app/" /Applications/.Treeswift-new.app/
bash -c "$swap"
for host in "$@"; do
  rsync -a --delete -e 'ssh -o BatchMode=yes -o ConnectTimeout=10' "$app/" "$host:/Applications/.Treeswift-new.app/"
  ssh -o BatchMode=yes -o ConnectTimeout=10 "$host" "bash -s" <<<"$swap"
done
