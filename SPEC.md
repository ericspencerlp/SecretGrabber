# SecretGrabber: build spec
Updated 2026-12-03. First version coded: Swift package, built into `build/SecretGrabber.app` by `./build.sh`.

## Purpose
A native Swift menu bar app for macOS that copies a few often-used secrets to the clipboard with one click.

## Decisions (agreed with Eric)
- Storage is the macOS **login keychain**. No separate keychain.
- The app **only reads** the keychain. It never adds, edits or deletes items.
- Secrets are **application password** items that Eric creates in Keychain Access.
- A setting controls which items appear in the menu.
- A **name filter** setting (item name contains the text) narrows which keychain items are offered for selection.
- No Touch ID or password prompt in the app. The keychain's own access prompt (see Signing and access prompts) is the protection.
- No paid Apple Developer membership.
- Secrets rarely change.

## Keychain item layout
| Keychain Access field | SecItem attribute (expected, verify) | Use |
|---|---|---|
| Keychain Item Name | kSecAttrService (also kSecAttrLabel) | What the secret is for |
| Account Name | kSecAttrAccount | Username, or a short description |
| Password | kSecValueData | The value that gets copied |

Item name plus account name identifies an item.

## Behavior (proposed defaults)
### Menu bar
- Menu bar only, no Dock icon.
- Lists the chosen items by friendly label, in the chosen order.
- Lists only chosen items that still match the name filter.
- Clicking a label reads that one secret and copies it. If the keychain access prompt is denied or cancelled, nothing is copied.
- Also has Settings and Quit.

### Settings window
- Name filter text field, saved across restarts.
  - Matches when the item name (kSecAttrService) contains the text, ignoring case.
  - Empty filter means every item matches.
- Lists application passwords in the login keychain that match the name filter: item name and account only, never values.
- Search box to narrow the filtered list further while choosing. It is not saved and does not affect the menu.
- Checkbox to include an item, editable friendly label, reordering.
- Clipboard clear delay (default 30 seconds).

### Clipboard
- Keep it off other devices (current host only).
- Mark with `org.nspasteboard.ConcealedType` and `org.nspasteboard.TransientType` (https://nspasteboard.org/).
- Clear after the delay, only if the clipboard still holds what the app put there.

### Errors
Show a clear message, without crashing, if an item is missing or renamed, access is denied, or the keychain is locked. A cancelled keychain prompt needs no message.

## Technical notes
- SwiftUI `MenuBarExtra` with `LSUIElement` is the suggested approach.
- Use the SecItem API with `kSecClassGenericPassword` against the file-based keychain. Do not set `kSecUseDataProtectionKeychain`: it needs entitlements authorized by a provisioning profile (https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains).
- Listing: request attributes only, not data, so that listing should not prompt.
- Limit the listing to the login keychain, not the System keychain.
- Apply the name filter in the app after listing (case-insensitive `contains` on the service). SecItem queries have no substring match.- Save only identifiers (service and account), labels, order and settings (e.g. UserDefaults). Never save or log secret values.
- Apple Passwords cannot be used as the store: third-party apps cannot access its items (https://developer.apple.com/forums/thread/728162).

## Signing and access prompts (needs testing)
- Because Keychain Access creates the items, macOS should prompt the first time the app reads each one.
- Eric chooses per item:
  - **Always Allow:** no further prompts for that item.
  - **Allow:** prompts on every read, so each copy needs approval. Whether this prompt offers Touch ID or only the login password is untested.
- Use a stable signing identity (free Apple Development or self-signed certificate) so that approval should survive rebuilds. Ad-hoc signing is likely to cause repeat prompts.

## Testing
Use dummy keychain items with made-up values. Do not read, print or log Eric's real secrets.

## Done when
1. The app builds and runs on Eric's Apple Silicon Mac.
2. A dummy item made in Keychain Access can be selected in Settings and shows in the menu.
3. The name filter limits the Settings list to matching items (case-insensitive), and the menu hides chosen items that no longer match.
4. Clicking an item puts the right value on the clipboard.
5. Denying or cancelling the keychain access prompt copies nothing.
6. The clipboard clears after the delay, but not if something else was copied since.
7. Keychain prompts follow Eric's choice, including after a restart and a rebuild:
   - **Always Allow:** no repeat prompt for that item.
   - **Allow:** the prompt appears on every read, and the copy happens only after it is approved.
8. The name filter, selection, labels and order persist across restarts.
9. The app contains no keychain write, update or delete calls.

## Out of scope
- Creating or editing secrets in the app.
- RoboForm integration (no official public API or CLI found).
- iCloud or other sync.
- Copying the account name (possible later addition).
