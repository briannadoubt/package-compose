# PetStack Demo

This demo models a deep app architecture:

`Core -> Services -> Domains -> DomainKit -> Features -> FeatureKit -> RoutePresentation -> App`

## Package Layout

- `Core/Network`: network shim package.
- `Core/Components`: shared SwiftUI components.
- `Services`: `CatService`, `DogService`.
- `DomainKit`: `Fetcher` target exposed by `DomainKit` product.
- `Domains`: `CatDomain`, `DogDomain`.
- `FeatureKit`: shared action panel that calls both domains.
- `Features`: `PetsFeature`.
- `RoutePresentation`: simple SwiftUI router.
- `App`: SwiftUI app target using `RoutePresentation`.

## Composition

`Composition.swift` describes governance layers and release versions:

- `core`
- `services`
- `domains`
- `domainkit`
- `features`
- `featurekit`
- `routePresentation`
- `app`

## Validate Layer Resolution

```bash
swift run --package-path /Users/bri/dev/package-compose package-compose validate \
  --composition /Users/bri/dev/package-compose/demo/PetStack/Composition.swift \
  --layer app
```

This prints:

- selected layer
- inherited order
- fully resolved dependency set

## Build Upgrade Waves (Core Major Bump Planning)

```bash
swift run --package-path /Users/bri/dev/package-compose package-compose plan-upgrade \
  --composition /Users/bri/dev/package-compose/demo/PetStack/Composition.swift \
  --from core \
  --to app \
  --bump major
```

This prints ordered waves (`core`, `services`, `domains`, ...) and direct repositories to update/release in each wave.

To preview exact `gh` commands without creating PRs:

```bash
swift run --package-path /Users/bri/dev/package-compose package-compose open-upgrade-prs \
  --composition /Users/bri/dev/package-compose/demo/PetStack/Composition.swift \
  --from core \
  --to app \
  --bump major \
  --yes \
  --dry-run
```

## Build The App

```bash
swift build --package-path /Users/bri/dev/package-compose/demo/PetStack/App
```

## Why This Helps With Core Major Bumps

When `Core` bumps major:

1. Change `core` versions once in `Composition.swift`.
2. Run `validate --layer app`.
3. Fix only explicit layer conflicts where needed (usually bottlenecks like `DomainKit`/`FeatureKit`).
4. Regenerate or resolve manifests for impacted repos.

You avoid manually hunting every transitive consumer first; layer resolution tells you where to act.
