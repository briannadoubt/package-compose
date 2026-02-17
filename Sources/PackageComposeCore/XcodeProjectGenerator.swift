import Foundation

public enum XcodeProjectGenerator {
    public static func generate(
        packagePath: String,
        outputPath: String?,
        shell: any ShellRunning = SystemShell()
    ) throws -> String {
        let result = try shell.run("/usr/bin/env", [
            "swift", "package", "--package-path", packagePath, "generate-xcodeproj"
        ])

        if result.exitCode == 0 {
            return "Generated .xcodeproj with swift package generate-xcodeproj"
        }

        let workspacePath = outputPath ?? URL(fileURLWithPath: packagePath)
            .appendingPathComponent("package-compose.xcworkspace").path
        let workspaceURL = URL(fileURLWithPath: workspacePath)
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: workspaceURL, withIntermediateDirectories: true)

        let contentsPath = workspaceURL.appendingPathComponent("contents.xcworkspacedata").path
        let workspaceContents = """
        <?xml version="1.0" encoding="UTF-8"?>
        <Workspace
           version = "1.0">
           <FileRef
              location = "group:\(packagePath)/Package.swift">
           </FileRef>
        </Workspace>
        """

        do {
            try workspaceContents.write(toFile: contentsPath, atomically: true, encoding: .utf8)
        } catch {
            throw PackageComposeError.fileWriteFailed(contentsPath)
        }

        return "SwiftPM xcodeproj generation unavailable. Created Xcode workspace at \(workspacePath) instead."
    }
}
