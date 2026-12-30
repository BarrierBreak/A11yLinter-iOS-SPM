# A11yInspect Xcode Linter

Accessibility linter for iOS projects, run as a Swift Package build-tool plugin.

## Installation

In Xcode: **File > Add Package Dependencies…** and enter:

    https://github.com/BarrierBreak/A11yLinter-iOS-SPM

**App project (.xcodeproj):** Pick version `1.3.0` or later, then add
**A11yInspectXCodeLinterPlugin** under your app target's **Build Phases > Run Build Tool Plug-ins**.

**Swift package (Package.swift):**

```swift
dependencies: [
    .package(url: "https://github.com/BarrierBreak/A11yLinter-iOS-SPM", from: "1.3.0")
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

   This creates `.a11ylint-activation.json` and `.a11ylint-ruleset.json` next to
   `.a11ylint.json`, and prints the guidelines you can choose from. Run it again after
   renewing your subscription, changing the key, or changing the guideline, and from time to
   time to pick up updated issue details from your A11yInspect account.

3. Build. Until the key is activated, the linter shows a warning and reports nothing.

## Approve the plugin in Xcode

The linter runs as a build plugin, so Xcode asks you to approve it before the first build.
This is a security check in Xcode that applies to build plugins from any Swift package. Until
you approve the plugin, the build fails.

1. Build your project (**Command-B**).
2. When Xcode asks about **A11yInspectXCodeLinterPlugin**, select **Trust & Enable**.
3. Build again.

Xcode saves the approval on your Mac, so each person on your team approves the plugin on
their own Mac.

### When you update the linter

Each approval covers one version of the linter, so Xcode asks you to approve the plugin again
after an update:

1. Build your project (**Command-B**).
2. When Xcode says that the plugin recently changed, select **Trust & Enable**.
3. Build again.

To keep your team on one version, commit your project's `Package.resolved` file. The version
then changes only when someone updates the package.

### If Xcode doesn't ask

If the build fails and Xcode shows no prompt:

1. Open the Issue navigator (**Command-5**).
2. Select the error about **A11yInspectXCodeLinterPlugin**. Xcode then shows the prompt.
3. Select **Trust & Enable**, then build again.

### On a build server (CI)

Nobody can answer the prompt on a build server. Add `-skipPackagePluginValidation` to your
`xcodebuild` command:

```sh
xcodebuild build -project MyApp.xcodeproj -scheme MyApp -skipPackagePluginValidation
```

This option skips the approval check for every package plugin in the build, so use it only on
build servers where you trust all the packages. `swift build` doesn't show this prompt and
doesn't need the option.

## Stop the linter when a key is revoked

Xcode blocks internet access for build plugins, so a build uses the last saved answer about
your key. In an app project, activation adds a license check to each Xcode scheme that builds
a target with the linter. Xcode runs the check before each build. If your key is revoked, the
linter then stops on the next build.

After you activate:

- Close and reopen the project in Xcode.
- Commit the shared schemes so that your team gets the check.
- Activate again if you add a scheme or update from a version without this check.

Activation doesn't add the check to a Swift package that you open without an app project.

If activation can't edit a scheme, add the check yourself:

1. In Xcode, choose **Product > Scheme > Edit Scheme**.
2. Expand **Build** and select **Pre-actions**.
3. Select the **Add** button (+), then choose **New Run Script Action**.
4. Set **Provide build settings from** to your app target.
5. Paste this script:

```sh
RUNNER="$(find "${BUILD_DIR%%/Build/*}/SourcePackages/artifacts" -type f -name A11yInspectXCodeLinterRunner 2>/dev/null | head -n 1)"
if [ -x "$RUNNER" ]; then "$RUNNER" check-license --package-path "$PROJECT_DIR"; fi
exit 0
```

6. Select **Shared** in the scheme editor.

Your app still builds when the key is revoked. The linter shows a warning and reports no
issues. If the check can't reach the server, the linter uses the last saved answer. If you
renew the same key, the check turns the linter back on.

## Choose a guideline

The linter checks your code against one accessibility guideline, for example WCAG 2.2 AA
or Section 508. If you don't choose one, it uses the default from your A11yInspect account,
and the build log says which one:

```
A11yInspect: checking against WCAG 2.2 AA (the default; set "standard" in .a11ylint.json to change it).
```

To choose another, add its full name or its ID to `.a11ylint.json`, then activate again
(step 2 above). These both choose WCAG 2.2 A:

```json
{ "licenseKey": "<your API key>", "standard": "WCAG 2.2 A" }
```

```json
{ "licenseKey": "<your API key>", "standard": 49 }
```

Activation prints every guideline available to you:

```
Guidelines. To choose one, add its name or ID to .a11ylint.json, e.g. "standard": "WCAG 2.2 AA" or "standard": 50
  WCAG 2.2 AA   id 50  (default, selected)
  WCAG 2.2 A    id 49
  WCAG 2.1 AA   id 48
  Section 508   id 51
```

The ID can be a number (`49`) or text (`"49"`). Names ignore upper/lower case, spaces,
`-` and `_`, so `"wcag 2.2 a"` works too. If the value doesn't match any guideline, the
build shows a warning listing the valid names and IDs and reports no guideline issues until
you fix it.

When new guidelines are added to your account, the build log mentions them for two weeks
after the linter first sees them (activate again to refresh the list), and activation marks
them `(new)`.

## Choose a backend environment

The linter uses the A11yInspect development backend unless you say otherwise. To use the
UAT or production backend, add `environment` to `.a11ylint.json`, then activate again
(step 2 above):

```json
{ "licenseKey": "<your API key>", "environment": "uat" }
```

Use `"dev"` (the default), `"uat"` or `"prod"`. The `A11YLINT_ENVIRONMENT`
environment variable, for example in CI, wins over the file. Activation is saved per
environment, so activate again after switching. Builds that don't use the default backend
say which one they use in the build log.

## What an issue looks like

Only issues that belong to your guideline are reported. Each shows the issue, its severity,
the success criterion and level, and a recommendation when there is one:

```
Insufficient color contrast for standard text (Major) (1.4.3 AA). Recommendation: For standard text, use foreground/background color combinations that have a minimum contrast ratio of 4.5:1.
```

## Disable a rule in code

If you've checked a warning and the code is accessible, add a comment at the end of the
line Xcode points to:

```swift
Image("hero").frame(width: 20, height: 20) // a11ylint:disable:this
```

That hides every warning on that line.

Use `// a11ylint:disable:next` on the line above to cover the whole next view, including its
modifiers. Add a reason after ` - ` if you like: `// a11ylint:disable:this - decorative`.
The linter warns if a comment no longer hides any warning.
