# Local build notes (fork-specific)

This fork carries **one local patch commit** on top of upstream `noah-nuebling/mac-mouse-fix`:

- `FORCE_LICENSED` compilation flag → app always reports licensed (uses the author's own dev flag, no source logic changed)
- Bundle identifier renamed `com.nuebling.mac-mouse-fix` → `com.minhnhat2710.mac-mouse-fix`
  (required: Apple won't provision `com.nuebling.*` under a personal team)

## Updating to a new upstream version

Run the helper script — it fetches upstream, rebases the patch commit, builds,
signs with the local Apple Development certificate and installs to `/Applications`:

```bash
./update-mmf.sh
```

Requirements (already satisfied on the machine this was set up on):

- Full Xcode at `/Applications/Xcode.app` (script exports `DEVELOPER_DIR` because
  `xcode-select` points to Command Line Tools)
- Apple ID added in Xcode with a personal development team (`676QG46H4J`)

If the rebase hits conflicts (upstream touched the same build-setting lines),
the script stops — resolve them, `git rebase --continue`, then re-run.

## Manual build (if you prefer)

```bash
git fetch upstream master && git rebase upstream/master
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild \
  -project "Mouse Fix.xcodeproj" -scheme "App - Release" \
  -configuration Release -destination 'platform=macOS' \
  DEVELOPMENT_TEAM=676QG46H4J CODE_SIGN_STYLE=Automatic \
  MACOSX_DEPLOYMENT_TARGET=13.0 -allowProvisioningUpdates build
```

Then copy `Build/Products/Release/Mac Mouse Fix.app` from the DerivedData
folder to `/Applications`.

## Notes

- Signed with a **personal (free) team** — works locally; cert expires yearly,
  after which re-run `update-mmf.sh` (Xcode renews it automatically).
- Accessibility permission is tied to the bundle ID + signature; it survives
  rebuilds as long as both stay the same.
