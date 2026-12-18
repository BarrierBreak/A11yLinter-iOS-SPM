// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "A11yInspectXCodeLinter",
    platforms: [
        .iOS(.v15),
        .macOS(.v13)
    ],
    products: [
        .plugin(
            name: "A11yInspectXCodeLinterPlugin",
            targets: ["A11yInspectXCodeLinterPlugin"]
        ),
        .plugin(
            name: "A11yInspectActivateLicense",
            targets: ["A11yInspectActivateLicense"]
        )
    ],
    targets: [
        .binaryTarget(
            name: "A11yInspectXCodeLinterRunnerBinary",
            url: "https://github.com/BarrierBreak/A11yLinter-iOS-SPM/releases/download/1.0.8/A11yInspectXCodeLinterRunner.artifactbundle.zip",
            checksum: "e2775a422e0e851f47692c5cfaabd7df9f4fd26d2493d5f273e5551fa4fe7418"
        ),
        .plugin(
            name: "A11yInspectXCodeLinterPlugin",
            capability: .buildTool(),
            dependencies: ["A11yInspectXCodeLinterRunnerBinary"]
        ),
        .plugin(
            name: "A11yInspectActivateLicense",
            capability: .command(
                intent: .custom(
                    verb: "a11ylint-activate",
                    description: "Activate the A11yInspect linter with the API key in .a11ylint.json"
                ),
                permissions: [
                    .allowNetworkConnections(
                        scope: .all(ports: [443]),
                        reason: "Checks your A11yInspect API key and loads your guideline's rules"
                    ),
                    .writeToPackageDirectory(
                        reason: "Saves the license activation and guideline rules next to .a11ylint.json"
                    )
                ]
            ),
            dependencies: ["A11yInspectXCodeLinterRunnerBinary"]
        )
    ]
)
