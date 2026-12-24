# PokéWallet integration decision

Status: PokéWallet is selected for catalogue and market data. Valo.Vision is separately selected for photo recognition. The `pokewallet` Supabase Edge Function is deployed and its source is committed. Live upstream requests still require `POKEWALLET_API_KEY` in CollectX Supabase and a signed-in CollectX user; the Flutter search UI is not connected yet. Do not treat the provider as end-to-end verified.

## Provider
PokéWallet is the selected card catalogue, image and market-data provider for CollectX. Valo.Vision remains the selected photo-recognition provider; it complements PokéWallet rather than replacing it.

Official documentation:
- API: https://pokewallet.io/api-docs
- Games: https://pokewallet.io/games
- Dashboard: https://pokewallet.io/dashboard

## Coverage
The provider documents 12 games: Pokémon, One Piece, Magic: The Gathering, Yu-Gi-Oh!, Lorcana, Flesh and Blood, Dragon Ball, Digimon, Star Wars, Vanguard, Riftbound and Cyberpunk.

## Free plan and limits
- €0; 100 requests/hour and 1,000 requests/day.
- Search, card details, sets and images are available on the free tier across games.
- Price data exposed by free card endpoints includes TCGPlayer USD and CardMarket EUR where available, refreshed daily.
- Advanced price history and set analytics require Pro (€20/month) for Pokémon and One Piece, or Ultra (€29/month) for the other games.
- A 7-day Pro trial is available from the dashboard. Do not activate a paid plan without explicit owner approval.
- Limits are shared across games.

## Important scanner distinction
PokéWallet is a card data and pricing API, not documented as an image-recognition/scanning API. Do not label camera-based identification as implemented by PokéWallet. CollectX can use:
1. Camera/gallery capture in Flutter.
2. OCR/barcode/visual feature extraction locally or through a separately approved recognition provider.
3. PokéWallet search to retrieve and rank catalogue candidates.
4. User confirmation before adding a card.

A photo capture plus text search is not an AI card recognition result. Keep manual search available and clearly label recognition confidence.

## API usage and security
- Base URL: https://api.pokewallet.io
- API key header: X-API-Key
- Never embed API keys in Flutter, APK assets, source control, or logs.
- Put the key in a server-side secret store and proxy requests through an authenticated CollectX backend.
- Apply per-user rate limits, response validation, timeouts, caching and graceful 401/403/429 handling.
- Do not persist card photos unless the user explicitly opts in.

## Initial endpoints
- GET /games
- GET /search?q=... for Pokémon catalogue search
- GET /cards/{id}
- GET /sets and game-specific catalogue routes documented by provider
- GET /images/{id}?size=high
- Pokémon and One Piece data routes documented separately in the API reference.

## Acceptance criteria
1. Search and browse work for every game supported by the API.
2. Card identity includes printing/set/card number/language/variant where returned.
3. Prices display source, currency and observed/update date; missing values are shown as unavailable, never invented.
4. Image loading has caching and graceful fallback.
5. API errors and quota exhaustion do not crash the app.
6. No API key appears in the APK or repository.
7. Do not mark the scanner GREEN until camera capture, actual image-based identification, user confirmation and save-to-collection are tested end-to-end. PokéWallet catalogue search alone does not satisfy this criterion.


## CollectX backend proxy

The deployed `pokewallet` Edge Function accepts authenticated GET requests with `action=search|sets|set|card`, `game=<slug>`, and the corresponding `q`, `set`, or `id` parameter. It supports all 12 documented game slugs, caps pagination and response size, applies a 20-second upstream timeout, and returns upstream rate-limit headers. It requires a real Supabase Auth user (the public anon key alone is not sufficient) and reads `POKEWALLET_API_KEY` only from server-side function secrets. Never put that key in Flutter or GitHub.

Example after sign-in: `GET /functions/v1/pokewallet?game=pokemon&action=search&q=charizard&limit=20`.

Before live use, add the `POKEWALLET_API_KEY` secret to the CollectX Supabase project and complete the Flutter Auth/search integration. The function currently has no per-user quota ledger; upstream PokéWallet limits remain the final quota boundary.
