import Foundation
import XCTest
@testable import PackageComposeCore

final class PackageComposeCoreTests: XCTestCase {
    func testCompositionIOParsesLayerTree() throws {
        let url = try makeTempFile(named: "Composition.swift", contents: """
        import Foundation

        let composition = Composition(
            layers: [
                .layer(
                    "base",
                    dependencies: [
                        .package(url: "https://example.com/a.git", from: "1.0.0")
                    ]
                ),
                .layer(
                    "dev",
                    extends: ["base"],
                    dependencies: [
                        .package(url: "https://example.com/b.git", exact: "2.0.0")
                    ]
                )
            ]
        )
        """)

        let composition = try CompositionIO.readComposition(at: url.path)
        XCTAssertEqual(composition.layers.map(\.name), ["base", "dev"])
        XCTAssertEqual(Set(try composition.dependencies(forLayer: "dev").map(\.url)), Set(["https://example.com/a.git", "https://example.com/b.git"]))
    }

    func testCompositionResolutionReportIncludesOrder() throws {
        let composition = Composition(layers: [
            CompositionLayer(name: "base", dependencies: [
                ComposedDependency(url: "https://example.com/a.git", requirement: .from("1.0.0"))
            ]),
            CompositionLayer(name: "ios", extends: ["base"], dependencies: []),
            CompositionLayer(name: "dev", extends: ["ios"], dependencies: [
                ComposedDependency(url: "https://example.com/b.git", requirement: .exact("2.0.0"))
            ])
        ])

        let report = try composition.resolutionReport(for: "dev")
        XCTAssertEqual(report.orderedLayers, ["base", "ios", "dev"])
        XCTAssertEqual(Set(report.dependencies.map(\.url)), Set(["https://example.com/a.git", "https://example.com/b.git"]))
    }

    func testCompositionValidatorRendersLayerSummary() throws {
        let composition = Composition(layers: [
            CompositionLayer(name: "base", dependencies: [
                ComposedDependency(url: "https://example.com/a.git", requirement: .from("1.0.0"))
            ]),
            CompositionLayer(name: "dev", extends: ["base"], dependencies: [])
        ])

        let output = try CompositionValidator.validate(composition: composition, layer: "dev")
        XCTAssertTrue(output.contains("Validation OK"))
        XCTAssertTrue(output.contains("Selected layer: dev"))
        XCTAssertTrue(output.contains("Layer order: base -> dev"))
    }

    func testCompositionValidatorChoosesSingleLeafByDefault() throws {
        let composition = Composition(layers: [
            CompositionLayer(name: "base", dependencies: [
                ComposedDependency(url: "https://example.com/a.git", requirement: .from("1.0.0"))
            ]),
            CompositionLayer(name: "dev", extends: ["base"], dependencies: [])
        ])

        let output = try CompositionValidator.validate(composition: composition, layer: nil)
        XCTAssertTrue(output.contains("Selected layer: dev"))
    }

    func testUpgradePlannerBuildsOrderedWavesFromLayerPath() throws {
        let composition = Composition(layers: [
            CompositionLayer(name: "core", dependencies: [
                ComposedDependency(url: "https://example.local/core/network.git", requirement: .from("2.0.0"))
            ]),
            CompositionLayer(name: "services", extends: ["core"], dependencies: [
                ComposedDependency(url: "https://example.local/services/cat.git", requirement: .from("3.0.0"))
            ]),
            CompositionLayer(name: "app", extends: ["services"], dependencies: [
                ComposedDependency(url: "https://example.local/app/app.git", requirement: .from("4.0.0"))
            ])
        ])

        let plan = try UpgradePlanner.plan(
            composition: composition,
            from: "core",
            to: "app",
            bump: .major
        )

        XCTAssertEqual(plan.orderedLayers.map(\.layer), ["core", "services", "app"])
        XCTAssertEqual(plan.repositoryCount, 3)
        XCTAssertTrue(plan.rendered.contains("Wave 1: core"))
        XCTAssertTrue(plan.rendered.contains("Wave 3: app"))
    }

    func testUpgradePlanCanRenderJSON() throws {
        let composition = Composition(layers: [
            CompositionLayer(name: "core", dependencies: [
                ComposedDependency(url: "https://example.local/core/network.git", requirement: .from("2.0.0"))
            ]),
            CompositionLayer(name: "app", extends: ["core"], dependencies: [
                ComposedDependency(url: "https://example.local/app/app.git", requirement: .from("4.0.0"))
            ])
        ])

        let plan = try UpgradePlanner.plan(
            composition: composition,
            from: "core",
            to: "app",
            bump: .major
        )
        let json = try plan.rendered(format: .json)
        let data = try XCTUnwrap(json.data(using: .utf8))
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(object["fromLayer"] as? String, "core")
        XCTAssertEqual(object["toLayer"] as? String, "app")
        XCTAssertEqual(object["bump"] as? String, "major")
        XCTAssertEqual(object["affectedLayerCount"] as? Int, 2)
        XCTAssertEqual(object["repositoryCount"] as? Int, 2)
        let waves = try XCTUnwrap(object["waves"] as? [[String: Any]])
        XCTAssertEqual(waves.count, 2)
    }

    func testGitHubRepositoryRefParsesHTTPSAndSSH() {
        XCTAssertEqual(
            GitHubRepositoryRef.parse(from: "https://github.com/openai/openai-cookbook.git"),
            GitHubRepositoryRef(owner: "openai", name: "openai-cookbook")
        )
        XCTAssertEqual(
            GitHubRepositoryRef.parse(from: "git@github.com:apple/swift.git"),
            GitHubRepositoryRef(owner: "apple", name: "swift")
        )
        XCTAssertNil(GitHubRepositoryRef.parse(from: "https://example.local/foo/bar.git"))
    }

    func testDraftPRRequestRendersCommand() {
        let request = DraftPRRequest(
            repository: GitHubRepositoryRef(owner: "openai", name: "demo"),
            base: "main",
            head: "upgrade/core-major-services",
            title: "[MAJOR] core wave services: demo",
            body: "Line 1\nLine 2"
        )

        let command = request.renderedCommand
        XCTAssertTrue(command.contains("gh pr create"))
        XCTAssertTrue(command.contains("--repo openai/demo"))
        XCTAssertTrue(command.contains("--base main"))
        XCTAssertTrue(command.contains("--head upgrade/core-major-services"))
        XCTAssertTrue(command.contains("--draft"))
    }

    func testUpgradePlannerFailsWhenFromIsNotInPath() throws {
        let composition = Composition(layers: [
            CompositionLayer(name: "core", dependencies: []),
            CompositionLayer(name: "services", extends: ["core"], dependencies: []),
            CompositionLayer(name: "app", extends: ["services"], dependencies: [])
        ])

        XCTAssertThrowsError(
            try UpgradePlanner.plan(composition: composition, from: "featureLayer", to: "app", bump: .major)
        ) { error in
            guard case PackageComposeError.usage = error else {
                XCTFail("Expected usage error, got \(error)")
                return
            }
        }
    }

    func testCompositionRetainsLegacyEnvironmentScopedDependencies() throws {
        let url = try makeTempFile(named: "Composition.swift", contents: """
        import Foundation

        let composition = Composition(
            dependencies: [
                .package(url: "https://example.com/global.git", from: "1.0.0"),
                .package(url: "https://example.com/dev.git", exact: "2.0.0", in: ["dev", "staging"])
            ]
        )
        """)

        let composition = try CompositionIO.readComposition(at: url.path)
        XCTAssertEqual(composition.dependencies.count, 2)
        XCTAssertEqual(try composition.dependencies(for: nil).map(\.url), ["https://example.com/global.git"])
        XCTAssertEqual(
            Set(try composition.dependencies(for: "dev").map(\.url)),
            Set(["https://example.com/global.git", "https://example.com/dev.git"])
        )
    }

    func testLayerMergeAllowsExplicitLeafOverride() throws {
        let composition = Composition(layers: [
            CompositionLayer(
                name: "base",
                dependencies: [
                    ComposedDependency(url: "https://example.com/a.git", requirement: .from("1.0.0"))
                ]
            ),
            CompositionLayer(
                name: "platform",
                extends: ["base"],
                dependencies: [
                    ComposedDependency(url: "https://example.com/a.git", requirement: .from("1.2.0"))
                ]
            ),
            CompositionLayer(
                name: "dev",
                extends: ["platform"],
                dependencies: [
                    ComposedDependency(url: "https://example.com/a.git", requirement: .from("2.0.0"))
                ]
            )
        ])

        let resolved = try composition.dependencies(forLayer: "dev")
        XCTAssertEqual(resolved.count, 1)
        XCTAssertEqual(resolved.first?.requirement, .from("2.0.0"))
    }

    func testLayerMergeFailsOnInheritedConflictWithoutLeafOverride() throws {
        let composition = Composition(layers: [
            CompositionLayer(
                name: "baseA",
                dependencies: [
                    ComposedDependency(url: "https://example.com/a.git", requirement: .from("1.0.0"))
                ]
            ),
            CompositionLayer(
                name: "baseB",
                dependencies: [
                    ComposedDependency(url: "https://example.com/a.git", requirement: .from("2.0.0"))
                ]
            ),
            CompositionLayer(
                name: "dev",
                extends: ["baseA", "baseB"],
                dependencies: []
            )
        ])

        XCTAssertThrowsError(try composition.dependencies(forLayer: "dev")) { error in
            guard case PackageComposeError.dependencyConflict = error else {
                XCTFail("Expected dependencyConflict, got \(error)")
                return
            }
        }
    }

    func testLayerCycleFailsValidation() throws {
        let composition = Composition(layers: [
            CompositionLayer(name: "a", extends: ["b"], dependencies: []),
            CompositionLayer(name: "b", extends: ["a"], dependencies: [])
        ])

        XCTAssertThrowsError(try composition.dependencies(forLayer: "a")) { error in
            guard case PackageComposeError.invalidComposition = error else {
                XCTFail("Expected invalidComposition, got \(error)")
                return
            }
        }
    }

    func testPackageComposerRewriteUpdatesMatchingDependencies() throws {
        let composition = Composition(layers: [
            CompositionLayer(
                name: "base",
                dependencies: [
                    ComposedDependency(url: "https://example.com/a.git", requirement: .from("1.2.3"))
                ]
            ),
            CompositionLayer(
                name: "dev",
                extends: ["base"],
                dependencies: [
                    ComposedDependency(url: "https://example.com/b.git", requirement: .exact("2.0.0"))
                ]
            )
        ])

        let input = """
        import PackageDescription

        let package = Package(
            name: "Demo",
            dependencies: [
                .package(url: "https://example.com/a.git", from: "0.9.0"),
                .package(url: "https://example.com/b.git", from: "1.0.0")
            ],
            targets: []
        )
        """

        let rewritten = try PackageComposer.rewrite(
            packageContents: input,
            using: composition.dependencies(for: "dev")
        )

        XCTAssertEqual(rewritten.updatedCount, 2)
        XCTAssertTrue(rewritten.contents.contains(#".package(url: "https://example.com/a.git", from: "1.2.3")"#))
        XCTAssertTrue(rewritten.contents.contains(#".package(url: "https://example.com/b.git", exact: "2.0.0")"#))
    }

    func testPackageManifestRendererGeneratesExecutableManifest() {
        let text = PackageManifestRenderer.render(
            packageName: "demo-package",
            dependencies: [
                ComposedDependency(url: "https://example.com/a.git", requirement: .from("1.0.0")),
                ComposedDependency(url: "https://example.com/b.git", requirement: .exact("2.0.0"))
            ],
            kind: .executable
        )

        XCTAssertTrue(text.contains(#".executable(name: "demo-package", targets: ["demo_package"])"#))
        XCTAssertTrue(text.contains(#".executableTarget("#))
        XCTAssertTrue(text.contains(#"name: "demo_package""#))
        XCTAssertTrue(text.contains(#".package(url: "https://example.com/a.git", from: "1.0.0")"#))
        XCTAssertTrue(text.contains("),\n        .package(url: \"https://example.com/b.git\", exact: \"2.0.0\")"))
    }

    func testPackageGeneratorWritesManifest() throws {
        let outputURL = try tempDirectory().appendingPathComponent("Package.generated.swift")
        let composition = Composition(layers: [
            CompositionLayer(
                name: "base",
                dependencies: [
                    ComposedDependency(url: "https://example.com/a.git", requirement: .from("1.0.0"))
                ]
            )
        ])

        let result = try PackageGenerator.generate(
            composition: composition,
            packageName: "DemoPackage",
            outputPath: outputURL.path,
            kind: .library,
            environment: "base"
        )

        let written = try String(contentsOf: outputURL)
        XCTAssertEqual(result.outputPath, outputURL.path)
        XCTAssertTrue(written.contains(#".library(name: "DemoPackage", targets: ["DemoPackage"])"#))
    }

    func testPackageScaffolderCreatesPackageLayout() throws {
        let root = try tempDirectory().appendingPathComponent("my-app")
        let composition = Composition(layers: [
            CompositionLayer(
                name: "base",
                dependencies: [
                    ComposedDependency(url: "https://example.com/a.git", requirement: .from("1.0.0"))
                ]
            )
        ])

        let result = try PackageScaffolder.scaffold(
            composition: composition,
            packageName: "my-app",
            rootPath: root.path,
            kind: .executable,
            environment: "base"
        )

        XCTAssertEqual(result.rootPath, root.path)

        let packagePath = root.appendingPathComponent("Package.swift").path
        let sourcePath = root.appendingPathComponent("Sources/my_app/main.swift").path
        let testPath = root.appendingPathComponent("Tests/my_appTests/my_appTests.swift").path

        XCTAssertTrue(FileManager.default.fileExists(atPath: packagePath))
        XCTAssertTrue(FileManager.default.fileExists(atPath: sourcePath))
        XCTAssertTrue(FileManager.default.fileExists(atPath: testPath))

        let packageManifest = try String(contentsOfFile: packagePath, encoding: .utf8)
        XCTAssertTrue(packageManifest.contains(#".executable(name: "my-app", targets: ["my_app"])"#))
    }

    func testXcodeProjectGeneratorFallsBackToWorkspace() throws {
        let dir = try tempDirectory()
        let output = dir.appendingPathComponent("Generated.xcworkspace").path

        let message = try XcodeProjectGenerator.generate(
            packagePath: dir.path,
            outputPath: output,
            shell: FailingShell()
        )

        let contents = URL(fileURLWithPath: output).appendingPathComponent("contents.xcworkspacedata")
        XCTAssertTrue(FileManager.default.fileExists(atPath: contents.path))
        XCTAssertTrue(message.contains("Created Xcode workspace"))
    }

    private func tempDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func makeTempFile(named name: String, contents: String) throws -> URL {
        let dir = try tempDirectory()
        let fileURL = dir.appendingPathComponent(name)
        try contents.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }
}

private struct FailingShell: ShellRunning {
    func run(_ launchPath: String, _ args: [String]) throws -> CommandResult {
        CommandResult(exitCode: 1, stdout: "", stderr: "unavailable")
    }
}
