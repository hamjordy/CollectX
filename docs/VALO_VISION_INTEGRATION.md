# Valo.Vision integration for CollectX

Status: integration selected; credentials and a server-side proxy are still required.

## Provider decision
CollectX uses Valo.Vision for photo-based card identification. Do not add a second recognition provider unless the project owner explicitly changes this decision.

Official documentation:
- API guide: https://valotcg.com/developers/guides/build-a-card-scanner-with-an-api
- API reference: https://valotcg.com/developers/docs/reference
- Coverage: https://valotcg.com/developers/vision

## Current free access
The current API guide and terms state that the Valo.Vision trial grants 20 scans once per verified organization, requires a verified email, and does not require a credit card. The trial is non-commercial. The free Valo.Data Sandbox is a separate allowance (500 credits/month according to current terms); a scan does not itself return prices.

Paid Vision Starter is listed at €9/month for 1,000 scans/month with a commercial licence. Confirm current terms in the Valo portal before enabling a public/revenue-generating release.

## API contract
Base URL: `https://api.valotcg.com`

Recognition:
- `POST /vision/v1/scans`
- `multipart/form-data`: `image` file, `game` slug, optional `language`
- `Authorization: Bearer <API_KEY>`
- Supported photo formats: JPEG, PNG, WebP; maximum 8 MB and 40 megapixels; shortest side at least 480 px.
- Use an HTTP timeout of at least 30 seconds.

For a binder-page scan:
- `POST /vision/v1/scans/multi`
- Maximum 12 readable cards per image.

Recognition response handling:
- `matched`: show the top candidate, but require confirmation when finish confidence is low.
- `ambiguous`: show up to five ranked candidates and require the collector to choose.
- `no_match`: offer retake and manual card search.
- Never display similarity score as a probability or certainty percentage.
- Never claim the API authenticates a card, detects counterfeits, grades condition, or verifies a grading certificate.

Pricing (separate Valo.Data request):
- `GET /data/v1/cards/{card_id}/prices`
- Only show quotes with a non-null amount.
- Preserve source, metric, variant, currency and `observed_at` timestamp.
- A valid price request costs Valo.Data credits; a valid scan costs a Vision scan.

## Security architecture (required)
- Never embed the Valo API key in Flutter source, assets, remote config, or a released APK.
- Never ask the user to paste the secret key into chat or commit it to Git.
- Flutter must upload the selected image and game/language to a CollectX-owned authenticated backend endpoint.
- The backend stores the Valo key as a server-side secret, calls Valo.Vision, validates the response, and returns only the fields needed by the app.
- Apply authentication, per-user rate limits, upload size/type checks, request timeouts, quota handling and privacy-safe logging.
- Do not persist card photos unless the user explicitly opts in. Valo states that submitted photos are processed in memory and not retained.
- Keep manual card search available when the API is unavailable or a game/language pair is not open.

## Implementation acceptance criteria
1. Camera/gallery image capture and retake work on a physical Android device.
2. Invalid, oversized, too-small and unsupported images show useful errors without losing the user's place in the flow.
3. Matched, ambiguous and no_match responses each have tested UI states.
4. The user must confirm the selected candidate before it is added to the collection.
5. The selected candidate retains game, card ID, name, set/edition, card number, language, rarity and variant where supplied.
6. Repeated scans do not silently create duplicate entries; quantity/duplicate handling is explicit.
7. API key is server-side only; automated tests prove it is absent from the APK and client logs.
8. Tests cover 403 vision_not_available, 429 quota_exceeded/rate limits, 503 vision_busy, timeouts and malformed responses.
9. Do not mark the scanner GREEN until an end-to-end scan has been completed on a real Android device with provider credentials and the result saved into the local collection.
