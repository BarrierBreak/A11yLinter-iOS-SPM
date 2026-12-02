# A11yInspect Xcode Linter

Accessibility linter for iOS projects, run as a Swift Package build-tool plugin.

## Installation

In Xcode: **File > Add Package Dependencies…** and enter:

    https://github.com/BarrierBreak/A11yLinter-iOS-SPM

**App project (.xcodeproj):** Pick version `1.0.4` or later, then add
**A11yInspectXCodeLinterPlugin** under your app target's **Build Phases > Run Build Tool Plug-ins**.

**Swift package (Package.swift):**

```swift
dependencies: [
    .package(url: "https://github.com/BarrierBreak/A11yLinter-iOS-SPM", from: "1.0.4")
],
targets: [
    .target(
        name: "MyApp",
        plugins: [.plugin(name: "A11yInspectXCodeLinterPlugin", package: "A11yInspectXCodeLinter")]
    )
]
```

**Both:** if your app also uses your own local Swift packages, do both: add the plugin to the
app target in Xcode, and to each local package's targets in its `Package.swift`.

## Activate your license

1. Create a new file named `.a11ylint.json` in your project root (the folder that contains
   your `.xcodeproj` or `Package.swift`). This file is not created for you. Then copy your
   API key from the A11yInspect portal into it:

   ```json
   { "licenseKey": "<your API key>" }
   ```

   If the file already exists (for example, because you configured rules in it), add the
   `licenseKey` entry to the existing JSON object instead of creating a second file.

   **Tip:** Files whose names start with a dot are hidden in Finder by default. Press
   **Cmd+Shift+.** to show them, or create the file from Terminal:
   `touch .a11ylint.json`.

2. Activate it once (needs internet):
   - **Xcode (app project or Swift package):** right-click your project in the navigator and
     choose **A11yInspectActivateLicense**.
   - **Terminal (Swift package only):** run this from the folder that contains `Package.swift`:
     `swift package --allow-network-connections all:443 --allow-writing-to-package-directory a11ylint-activate`.
     This command doesn't work for an app project without a `Package.swift`; use Xcode instead.

   This creates `.a11ylint-activation.json` next to `.a11ylint.json`. Run it again after
   renewing your subscription or changing the key.

3. Build. Until the key is activated, the linter shows a warning and reports nothing.

## Disable a rule in code

If you've checked a warning and the code is accessible, silence that rule with a comment
above the view or statement:

```swift
// a11ylint:disable:next touch_target_size - row is 44pt tall
Image("hero").frame(width: 20, height: 20)
```

- `// a11ylint:disable:next <rule>`: the next view or statement, including its modifiers.
- `// a11ylint:disable:this <rule>`: the same line.
- `// a11ylint:disable <rule>` ... `// a11ylint:enable <rule>`: every line in between.

The rule name is shown in parentheses at the end of each warning in Xcode. List several rules
separated by spaces, or use `all`. Text after ` - ` is a reason and is ignored.

The linter warns if a comment names a rule that doesn't exist or no longer hides any warning,
so you can fix typos and remove outdated comments.
