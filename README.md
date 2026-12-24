# CollectX

**Your Collection. Your Legacy.**

CollectX is a premium, Android-first digital collection platform for trading card games, built around an original Dark Luxury identity.

## Product direction
- Multi-TCG collection management: Pokémon, One Piece, Yu-Gi-Oh!, Magic: The Gathering and more
- Digital binders, wishlist and graded-card tracking
- Card scanning with transparent confidence and user confirmation
- Market values with source and last-updated date
- Offline access to saved collection data
- Dutch and English foundations

## Design tokens
| Token | Hex |
|---|---|
| Midnight Black | `#090A10` |
| Luxury Anthracite | `#191A27` |
| Electric Purple | `#963EFF` |
| Collector Cyan | `#00D9FF` |
| Premium Gold | `#D6B15E` |
| Collector White | `#F1F1F6` |

## Run locally
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Current status
This is the initial application foundation. Scanner integrations, live pricing, authentication, cloud sync and production persistence are not implemented yet.

## Quality gates
Changes should pass static analysis and automated tests. Release readiness additionally requires Android device testing, persistence/sync checks, security review and regression testing.
