#!/bin/zsh
# Builds build/SecretGrabber.app, signs it, installs it to /Applications and launches it.
# Signs with the first valid code-signing identity in the keychain, so keychain
# "Always Allow" approvals survive rebuilds. Falls back to ad-hoc signing if none exists.
set -euo pipefail

cd "$(dirname "$0")"

swift build -c release

app="build/SecretGrabber.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp Resources/Info.plist "$app/Contents/Info.plist"
cp "$(swift build -c release --show-bin-path)/SecretGrabber" "$app/Contents/MacOS/SecretGrabber"

identity=$(security find-identity -v -p codesigning | awk 'NR==1 && $1 ~ /\)$/ { print $2 }')
if [[ -n "$identity" ]]; then
    codesign --force --options runtime --sign "$identity" "$app"
    echo "Signed with identity $identity"
else
    codesign --force --sign - "$app"
    echo "WARNING: no code-signing identity found; signed ad-hoc."
    echo "         Keychain 'Always Allow' approvals will likely be lost on each rebuild."
fi

echo "Built $app"

# Install: quit the running copy, replace /Applications/SecretGrabber.app, relaunch.
installed="/Applications/SecretGrabber.app"
osascript -e 'quit app id "local.secretgrabber"' 2>/dev/null || true
while pgrep -f "SecretGrabber.app/Contents/MacOS/SecretGrabber" >/dev/null; do sleep 0.2; done
rm -rf "$installed"
ditto "$app" "$installed"
open "$installed"
echo "Installed and launched $installed"
