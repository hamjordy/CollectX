# CollectX

**Your Collection. Your Legacy.**

CollectX is a premium, Android-first digital collection platform for trading card games, built around an original Dark Luxury identity.

## Product direction
- Multi-TCG collection management: Pokémon, One Piece, Yu-Gi-Oh!, Magic: The Gathering and more
- Digital binders, wishlist and graded-card tracking
- Camera-based card identification with transparent confidence and user confirmation
- Market values with source, currency and last-updated date
- Offline access to saved collection data
- Dutch and English foundations

The full competitive feature scope and staged delivery plan is maintained in [the CollectX competitive feature roadmap](docs/COMPETITIVE_FEATURE_ROADMAP.md). It maps publicly described Rare Candy and Unbinder capabilities into an original CollectX implementation; it is not a commitment that every feature is already built.

## Provider architecture
CollectX uses two complementary providers:

- **PokéWallet** is the primary multi-TCG catalogue and market-data provider for card search, card details, sets, images and available prices.
- **Valo.Vision** is the image-recognition provider for identifying cards from camera/gallery photos. Its recognition candidates are matched to PokéWallet catalogue records where possible; the collector confirms the result before saving.

Neither provider replaces the other. PokéWallet catalogue search is not itself image recognition. Valo.Vision recognition is not a substitute for catalogue metadata or price data.

Provider integration specifications:
- [PokéWallet integration](docs/POKEWALLET_INTEGRATION.md)
- [Valo.Vision integration](docs/VALO_VISION_INTEGRATION.md)

## Security requirements
- Provider API keys must remain server-side secrets. Never embed them in Flutter source, APK assets, remote config or Git.
- Flutter communicates with authenticated CollectX backend endpoints; the backend calls the providers.
- Do not ask users to paste API keys into chat or commit them to the repository.
- Apply per-user rate limits, request validation, timeouts, caching and safe error handling.
- Show price source, currency and observation/update time. Never invent missing prices.
- Require user confirmation before a recognized card is added to a collection.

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
The Flutter foundation, local offline collection, scanner screen and Valo.Vision Supabase Edge Function are present. The Valo scanner has not yet been verified end-to-end on a physical Android device. A JWT-protected PokéWallet Supabase Edge Function is deployed for catalogue search, sets and card details across 12 games. Live upstream calls still require the POKEWALLET_API_KEY secret in this CollectX project and a signed-in user; Flutter now initializes Supabase, provides email/password registration and sign-in with an offline-only entry path, and includes a PokéWallet catalogue search screen for all 12 configured game slugs. The catalogue requires a real signed-in user and the POKEWALLET_API_KEY secret in this CollectX Supabase project. Provider response fields are rendered defensively; exact market-price mapping still needs validation against live API responses. Signed-in collection data now syncs additively to the user's private Supabase collection and is merged back into local offline storage. The first sync is deliberately non-destructive: card deletion propagation, conflict resolution for simultaneous edits, and full metadata parity (such as rarity and images) remain follow-up work. Do not treat cloud sync or either provider flow as production-ready until end-to-end tests with valid credentials and multiple devices pass.

## Quality gates
Changes should pass static analysis and automated tests. Release readiness additionally requires Android device testing, persistence/sync checks, security review and regression testing.
