# SecretGrabber

A small macOS menu bar app that copies a few often-used secrets to the clipboard with one click.

Secrets live in your **login keychain** as application passwords that you create in Keychain Access. SecretGrabber only reads them. It never adds, changes or deletes keychain items, and it never saves or logs secret values.

## Features

- Menu bar only, with no Dock icon.
- Click a label in the menu to copy that secret.
- In Settings you choose which keychain items appear in the menu, give each a friendly label, and drag them into order.
- A name filter limits which keychain items are offered. An item matches when its name contains the filter text, ignoring case. Chosen items that stop matching are hidden from the menu.
- Clipboard safety:
  - The copied value stays on this Mac. It is not shared with other devices through Universal Clipboard.
  - It is marked concealed and transient ([nspasteboard.org](https://nspasteboard.org/)), so clipboard managers that honour these types skip it.
  - It is cleared after a delay you set (30 seconds by default), unless you have copied something else since.
- macOS's own keychain access prompt protects each secret. If you deny or cancel the prompt, nothing is copied.

## Requirements

- macOS 14 (Sonoma) or later
- Swift 6 toolchain (Xcode 16 or the matching Command Line Tools)

## Build and install

```sh
./build.sh
```

The script:

1. Builds a release binary with `swift build`.
2. Packages it as `build/SecretGrabber.app`.
3. Signs the app with the first valid code-signing identity in your keychain. If there is none, it signs ad hoc and prints a warning.
4. Quits any running copy, replaces `/Applications/SecretGrabber.app`, and launches it.

### Signing identity

Keychain approvals are tied to the app's code signature. Sign with a stable identity so that **Always Allow** keeps working after a rebuild. Either of these works, and neither needs a paid Apple Developer membership:

- A free **Apple Development** certificate, created in Xcode under Settings > Accounts.
- A **self-signed code-signing certificate**, created in Keychain Access under Certificate Assistant > Create a Certificate (Certificate Type: Code Signing).

With ad-hoc signing, macOS will probably ask again after every rebuild.

## Usage

1. In Keychain Access, add a password item to the **login** keychain:
   - **Keychain Item Name**: what the secret is for (for example `SG Staging DB`)
   - **Account Name**: the username, or a short description
   - **Password**: the value to copy
2. Click the key icon in the menu bar, then choose **Settings…**.
3. Optionally type a **name filter** (for example `SG`) to show only the items you want to choose from.
4. Tick the items to add them to the menu. Edit their labels and drag them into order on the right.
5. Click a label in the menu bar menu to copy its secret.

The first time SecretGrabber reads an item, macOS asks whether to allow it:

- **Always Allow**: no further prompts for that item.
- **Allow**: macOS asks on every copy.

Settings, chosen items, labels and order are kept in the app's user defaults. Only item names and accounts are stored there, never secret values.

## Development

```sh
swift build    # debug build
swift test     # unit tests (SecretGrabberCore)
```

Project layout:

| Path | Contents |
|---|---|
| `Sources/SecretGrabber/` | The app: SwiftUI menu bar extra, settings window, keychain reader, clipboard |
| `Sources/SecretGrabberCore/` | Models and name-filter logic, kept free of UI so they can be unit tested |
| `Tests/SecretGrabberCoreTests/` | Unit tests |
| `Resources/Info.plist` | App bundle metadata (`LSUIElement` hides the Dock icon) |
| `build.sh` | Build, sign, install and launch |
| `SPEC.md` | Design decisions and acceptance criteria |

When testing, use dummy keychain items with made-up values.

## Out of scope

- Creating or editing secrets in the app
- iCloud or other sync
- Apple Passwords as a store, because third-party apps cannot read its items

## License

[MIT](LICENSE)
