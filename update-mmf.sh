#!/bin/bash
# update-mmf.sh — Pull latest upstream Mac Mouse Fix, re-apply the local
# FORCE_LICENSED + bundle-ID patch, build, sign and install to /Applications.
#
# Usage:  ./update-mmf.sh
# Run from anywhere — the script locates its own repo directory.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="Mac Mouse Fix"
TEAM_ID="676QG46H4J"          # Apple Development team (Nhật Đỗ)
DEPLOYMENT_TARGET="13.0"      # Xcode 27 requires >= 12.0; 13.0 chosen for compatibility
DERIVED_DATA="$HOME/Library/Developer/Xcode/DerivedData/MFF-local-build"
INSTALL_PATH="/Applications/$APP_NAME.app"
UPSTREAM_URL="https://github.com/noah-nuebling/mac-mouse-fix.git"

cd "$REPO_DIR"

# This machine's xcode-select points to Command Line Tools; full Xcode is required.
export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"

# Make sure the upstream remote exists.
git remote get-url upstream >/dev/null 2>&1 || git remote add upstream "$UPSTREAM_URL"

echo "==> Fetching upstream..."
git fetch upstream master

# Discard leftover build-number bumps in Info.plist so the tree is clean for rebase.
git checkout -- . 2>/dev/null || true

UPSTREAM_HEAD=$(git rev-parse upstream/master)
MERGE_BASE=$(git merge-base HEAD upstream/master)

if [ "$MERGE_BASE" = "$UPSTREAM_HEAD" ]; then
    echo "Already up to date with upstream."
else
    echo "==> Upstream has new commits — rebasing local patch on top..."
    # Replays the single local patch commit onto the newest upstream master.
    # If upstream changed the same lines, rebase stops: resolve conflicts,
    # 'git rebase --continue', then run this script again.
    git rebase upstream/master
    git push --force-with-lease origin master
fi

echo "==> Building (this takes a few minutes on first run)..."
xcodebuild -project "Mouse Fix.xcodeproj" -scheme "App - Release" \
    -configuration Release \
    -destination 'platform=macOS' \
    -derivedDataPath "$DERIVED_DATA" \
    DEVELOPMENT_TEAM="$TEAM_ID" \
    CODE_SIGN_STYLE=Automatic \
    MACOSX_DEPLOYMENT_TARGET="$DEPLOYMENT_TARGET" \
    -allowProvisioningUpdates \
    build

APP_PATH="$DERIVED_DATA/Build/Products/Release/$APP_NAME.app"
[ -d "$APP_PATH" ] || { echo "ERROR: build product not found at $APP_PATH"; exit 1; }

echo "==> Installing to $INSTALL_PATH ..."
pkill -f "$APP_NAME" 2>/dev/null || true
sleep 1
rm -rf "$INSTALL_PATH"
cp -R "$APP_PATH" "$INSTALL_PATH"
xattr -dr com.apple.quarantine "$INSTALL_PATH" 2>/dev/null || true

echo "==> Launching..."
open "$INSTALL_PATH"

echo ""
echo "Done. If macOS asks for permissions, grant Accessibility to"
echo "'Mac Mouse Fix Helper' again (System Settings > Privacy & Security > Accessibility)."
