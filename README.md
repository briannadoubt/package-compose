# package-compose

`package-compose` centralizes Swift package dependency versions in a single `Composition.swift` file and composes them into `Package.swift` files.

## Why

Bumping versions across dependency trees is repetitive and error-prone. `package-compose` gives one place to define versions with true layer inheritance.

## Composition File

Create `Composition.swift`:

```swift
import Foundation

let composition = Composition(
    layers: [
        .layer(
            "base",
            dependencies: [
                .package(url: "https://github.com/Alamofire/Alamofire.git", from: "5.10.2")
            ]
        ),
        .layer(
            "ios",
            extends: ["base"],
            dependencies: [
                .package(url: "https://github.com/apple/swift-log.git", from: "1.6.0")
            ]
        ),
        .layer(
            "dev",
            extends: ["ios"],
            dependencies: [
                .package(url: "https://github.com/pointfreeco/swift-snapshot-testing.git", exact: "1.16.0")
            ]
        )
    ]
)
```

Supported requirement labels:
- `from`
- `exact`
- `branch`
- `revision`
- `upToNextMajor`
- `upToNextMinor`

Layer behavior:
- `extends` composes parent layers into child layers.
- Child layer entries override inherited entries for the same URL.
- If inherited parents disagree on a URL and the child does not override it, composition fails with a conflict error.
- Cycles in `extends` are rejected.

Legacy top-level `dependencies` + optional `in: ["env"]` entries are still supported.

## Commands

```bash
swift run package-compose init
swift run package-compose validate --composition Composition.swift --layer dev
swift run package-compose plan-upgrade --composition Composition.swift --from core --to app --bump major --format json
swift run package-compose open-upgrade-prs --composition Composition.swift --from core --to app --bump major
swift run package-compose open-upgrade-prs --composition Composition.swift --from core --to app --bump major --yes --dry-run
swift run package-compose resolve --composition Composition.swift --package Package.swift --layer dev
swift run package-compose generate-package --name MyPackage --composition Composition.swift --layer dev --output Package.generated.swift --type executable
swift run package-compose scaffold-package --name MyPackage --composition Composition.swift --layer dev --path ./MyPackage
swift run package-compose generate-xcodeproj --path .
```

## Notes

- `generate-xcodeproj` uses `swift package generate-xcodeproj` when available.
- If unavailable on your Swift toolchain, it creates `package-compose.xcworkspace` as an Xcode-openable fallback.
- `validate` performs a dry-run and prints selected layer, inheritance order, and resolved dependencies.
- `plan-upgrade` produces ordered wave-by-wave upgrade steps from one layer to another, with `--format text|json`.
- `open-upgrade-prs` guides you through draft PR creation via `gh` with per-repo confirm/skip/quit prompts.
- `open-upgrade-prs --yes` runs wave creation without prompts.
- `open-upgrade-prs --dry-run` prints exact `gh pr create` commands and does not call GitHub.
- `generate-package` renders a full `Package.swift`-style manifest from your composition for an executable or library package.
- `scaffold-package` creates an entire package folder with `Package.swift`, starter source file, and tests.
