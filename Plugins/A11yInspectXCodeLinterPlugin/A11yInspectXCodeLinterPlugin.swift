import PackagePlugin
import Foundation

@main
struct A11yInspectXCodeLinterPlugin: BuildToolPlugin {
    func createBuildCommands(context: PluginContext, target: Target) async throws -> [Command] {
        guard let sourceTarget = target as? SourceModuleTarget else {
            return []
        }

        let swiftFiles = sourceTarget.sourceFiles(withSuffix: "swift").map(\.url.path).sorted()
        guard !swiftFiles.isEmpty else {
            return []
        }

        let tool = try context.tool(named: "A11yInspectXCodeLinterRunnerBinary")
        let outputDirectory = context.pluginWorkDirectoryURL.appending(path: "A11yInspectXCodeLinterPluginOutput")
        let reportFile = outputDirectory.appending(path: "a11ylint-report.txt")

        var arguments = ["lint", "--output-format", "xcode", "--output-directory", outputDirectory.path, "--fail-on-error"]
        var inputFiles = sourceTarget.sourceFiles(withSuffix: "swift").map(\.url)
        inputFiles += licenseInputFiles(in: context.package.directoryURL)

        if let plistURL = findInfoPlist(in: context.package.directoryURL) {
            arguments += ["--plist", plistURL.path]
            inputFiles.append(plistURL)
        }

        for assetCatalog in findAssetCatalogs(in: context.package.directoryURL) {
            arguments += ["--assets", assetCatalog.path]
        }

        arguments += swiftFiles

        return [
            .buildCommand(
                displayName: "Running A11yInspect XCode Linter on \(target.name)",
                executable: tool.url,
                arguments: arguments,
                environment: licenseEnvironment(),
                inputFiles: inputFiles,
                outputFiles: [reportFile]
            )
        ]
    }

    /// Forwards the API key and backend env vars (e.g. set in CI) to the sandboxed runner.
    fileprivate func licenseEnvironment() -> [String: String] {
        let names = ["A11YLINT_LICENSE_KEY", "A11YLINT_ENVIRONMENT"]
        var forwarded: [String: String] = [:]
        for name in names {
            if let value = ProcessInfo.processInfo.environment[name] { forwarded[name] = value }
        }
        return forwarded
    }

    /// `.a11ylint.json`, the saved activation and the saved guideline ruleset, so
    /// the lint reruns after the key or guideline changes or activation is rerun.
    fileprivate func licenseInputFiles(in directory: URL) -> [URL] {
        [".a11ylint.json", ".a11ylint-activation.json", ".a11ylint-ruleset.json"]
            .map { directory.appending(path: $0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    /// `project.pbxproj`, so the lint reruns after a build setting changes.
    fileprivate func projectSettingsFiles(in directory: URL) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "xcodeproj" }
            .map { $0.appending(path: "project.pbxproj") }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    private func findInfoPlist(in directory: URL) -> URL? {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return nil }

        for case let url as URL in enumerator {
            if url.lastPathComponent == "Info.plist" {
                return url
            }
        }
        return nil
    }

    /// `.xcassets` catalogs, so the linter can resolve `Color("Name")` asset colors.
    private func findAssetCatalogs(in directory: URL) -> [URL] {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }

        var catalogs: [URL] = []
        for case let url as URL in enumerator where url.pathExtension == "xcassets" {
            catalogs.append(url)
            enumerator.skipDescendants()
        }
        return catalogs
    }
}

#if canImport(XcodeProjectPlugin)
import XcodeProjectPlugin

extension A11yInspectXCodeLinterPlugin: XcodeBuildToolPlugin {
    func createBuildCommands(context: XcodePluginContext, target: XcodeTarget) throws -> [Command] {
        let swiftFiles = target.inputFiles
            .filter { $0.url.pathExtension == "swift" }
            .map(\.url.path)
            .sorted()

        guard !swiftFiles.isEmpty else {
            return []
        }

        let tool = try context.tool(named: "A11yInspectXCodeLinterRunnerBinary")
        let outputDirectory = context.pluginWorkDirectoryURL.appending(path: "A11yInspectXCodeLinterPluginOutput")
        let reportFile = outputDirectory.appending(path: "a11ylint-report.txt")

        var arguments = ["lint", "--output-format", "xcode", "--output-directory", outputDirectory.path, "--fail-on-error"]
        var inputFiles = target.inputFiles.filter { $0.url.pathExtension == "swift" }.map(\.url)
        inputFiles += licenseInputFiles(in: context.xcodeProject.directoryURL)

        // The project's settings decide the language of the built app (BB40105).
        arguments += [
            "--xcode-project-directory", context.xcodeProject.directoryURL.path,
            "--xcode-target", target.displayName
        ]
        inputFiles += projectSettingsFiles(in: context.xcodeProject.directoryURL)

        if let plistURL = findInfoPlist(in: context.xcodeProject.directoryURL) {
            arguments += ["--plist", plistURL.path]
            inputFiles.append(plistURL)
        }

        for assetCatalog in findAssetCatalogs(in: context.xcodeProject.directoryURL) {
            arguments += ["--assets", assetCatalog.path]
        }

        arguments += swiftFiles

        return [
            .buildCommand(
                displayName: "Running A11yInspect XCode Linter on \(target.displayName)",
                executable: tool.url,
                arguments: arguments,
                environment: licenseEnvironment(),
                inputFiles: inputFiles,
                outputFiles: [reportFile]
            )
        ]
    }
}
#endif
