# PetStack Demo

This demo models a deep app architecture:

`Core -> Services -> Domains -> DomainLayer -> Features -> FeatureLayer -> PresentationLayer -> App`

## Package Layout

- `Core/Network`: network shim package.
- `Core/Components`: shared SwiftUI components.
- `Services`: `CatService`, `DogService`.
- `DomainLayer`: `Fetcher` target exposed by `DomainLayer` product.
- `Domains`: `CatDomain`, `DogDomain`.
- `FeatureLayer`: shared action panel that calls both domains.
- `Features`: `PetsFeature`.
- `PresentationLayer`: simple SwiftUI router.
- `App`: SwiftUI app target using `PresentationLayer`.

## Composition

`Composition.swift` describes governance layers and release versions:

- `core`
- `services`
- `domains`
- `domainLayer`
- `features`
- `featureLayer`
- `presentationLayer`
- `app`

## Validate Layer Resolution

```bash
swift run --package-path . package-compose validate \
  --composition demo/PetStack/Composition.swift \
  --layer app
```

This prints:

- selected layer
- inherited order
- fully resolved dependency set

## Build Upgrade Waves (Core Major Bump Planning)

```bash
swift run --package-path . package-compose plan-upgrade \
  --composition demo/PetStack/Composition.swift \
  --from core \
  --to app \
  --bump major
```

This prints ordered waves (`core`, `services`, `domains`, ...) and direct repositories to update/release in each wave.

To preview exact `gh` commands without creating PRs:

```bash
swift run --package-path . package-compose open-upgrade-prs \
  --composition demo/PetStack/Composition.swift \
  --from core \
  --to app \
  --bump major \
  --yes \
  --dry-run
```

## Build The App

```bash
swift build --package-path demo/PetStack/App
```

## Why This Helps With Core Major Bumps

When `Core` bumps major:

1. Change `core` versions once in `Composition.swift`.
2. Run `validate --layer app`.
3. Fix only explicit layer conflicts where needed (usually bottlenecks like `DomainLayer`/`FeatureLayer`).
4. Regenerate or resolve manifests for impacted repos.

You avoid manually hunting every transitive consumer first; layer resolution tells you where to act.
