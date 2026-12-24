# CollectX competitive feature roadmap

**Product promise:** a multi-TCG collector's workspace that combines fast capture, trustworthy collection records, flexible binders, set completion, market context and collector-to-collector sharing.

CollectX may implement comparable user-facing capabilities to other collector apps, but must use its own code, UX, visual assets and brand. Do not copy proprietary source code, artwork, text, or protected interface layouts.

## Reference feature research

Reviewed public product information on 24 December 2026:
- Rare Candy: multi-card scanning, raw and graded scanning, auto-scan, card lookup, collection totals, custom binders, master-set progress, wishlist, price history/insights, grading potential, community and marketplace features.
- Unbinder: camera/search add flow with printing confirmation, custom binders by set/character/illustrator/theme, binder covers and sharing, owned/incoming/missing states, set completion, price references from Cardmarket/TCGplayer/eBay, price history, trade matching and private trading clubs.

Reference pages:
- https://rarecandy.com/
- https://rarecandy.com/blog/rare-candy-collecting-tools
- https://rarecandy.com/blog/pokemon-card-collection-tracker-app
- https://unbinder.app/nl
- https://play.google.com/store/apps/details?id=com.unbinder.app

## CollectX feature scope

### A. Capture and identify
- [x] Camera/gallery scanner foundation using Valo.Vision.
- [x] Candidate review and explicit confirmation before saving.
- [ ] Multi-card scan tray: queue, edit, remove, confirm all; preserve uncertain candidates for manual review.
- [ ] Hands-free auto-scan with configurable cooldown, duplicate-frame suppression and pause/resume.
- [ ] Raw versus graded/slab capture mode.
- [ ] Slab metadata: grading company, grade, certification number and label image.
- [ ] Manual catalogue fallback when recognition fails.
- [ ] Quick card detail sheet with add-to-collection, add-to-wishlist and binder actions.
- [ ] Scan session history and recoverable drafts.

### B. Catalogue and card identity
- [x] PokéWallet catalogue Edge Function foundation for 12 configured TCGs.
- [ ] Verify every supported game's canonical slug and provider coverage against live responses.
- [ ] Normalize provider records into a stable CollectX card/printing model.
- [ ] Distinguish card identity from printing: game, set, collector number, language, finish/variant, rarity and release.
- [ ] Search by name, set, number, artist and provider ID where available.
- [ ] Cache catalogue results and images with freshness metadata.
- [ ] Show source coverage gaps rather than fabricating missing fields.

### C. Collection and inventory
- [x] Local offline collection storage.
- [x] Initial additive signed-in cloud sync.
- [ ] Multiple named collections per user and per-game views.
- [ ] Inventory states: owned, incoming, for-trade, loaned and sold/removed.
- [ ] Condition, acquisition date, acquisition cost, notes and storage location.
- [ ] Quantity editing and duplicate/printing-safe merge rules.
- [ ] Bulk import/export (CSV/JSON) with preview, validation and rollback.
- [ ] Search, sort, filter and saved views.
- [ ] Full metadata parity in local and cloud storage.
- [ ] Safe deletion propagation, conflict resolution and multi-device sync tests.

### D. Digital binders
- [ ] Create, rename, duplicate, archive and delete binders.
- [ ] Custom cover, title, description, visibility and ordering.
- [ ] Add cards from collection/catalogue; move cards between binders.
- [ ] Configurable page sizes and layouts (grid, classic 3x3, showcase).
- [ ] Sort by custom order, set, number, rarity, name or market value.
- [ ] Binder completion, owned/missing/incoming counts and estimated value.
- [ ] Binder share links with read-only/revocable permissions.
- [ ] Binder templates for set, character, artist, game or personal theme.

### E. Sets and wishlists
- [ ] Set checklist with owned, missing and incoming quantities.
- [ ] Master-set progress, including variants/promos where catalogued.
- [ ] Wishlist folders, priority, target price and notes.
- [ ] One-tap move from wishlist to owned after confirmation.
- [ ] Duplicate-aware missing-card suggestions.
- [ ] Notifications for wishlist/price changes only when reliable data exists.

### F. Market intelligence
- [ ] Card price detail with provider, marketplace, currency and last-updated timestamp.
- [ ] Separate raw and graded values; never treat an estimate as guaranteed sale value.
- [ ] Collection valuation history and per-card price history where provider plan permits.
- [ ] Price comparison across licensed/available sources, with condition and currency clearly stated.
- [ ] Acquisition cost, current estimate and realized gain/loss.
- [ ] Price alerts with user-defined thresholds.
- [ ] Grade-potential analysis only when raw and grade-specific comparable data is available; disclose assumptions.

### G. Graded inventory
- [ ] PSA, BGS, CGC, SGC and TAG company metadata where supported.
- [ ] Grade, subgrades, certification ID, scan/photo and verification link.
- [ ] Raw-versus-graded comparison and graded collection totals.
- [ ] Slab-specific scanner review and manual correction.

### H. Community and trading
- [ ] Public/private collector profile with user-controlled visibility.
- [ ] Share collection/binder cards without exposing private inventory fields.
- [ ] Follow collectors and activity feed with mute/block/report controls.
- [ ] Trade binder and want list matching.
- [ ] Trade proposal with offered/requested cards, quantities and status history.
- [ ] Private clubs/groups with invite and member permissions.
- [ ] No marketplace, payments, paid packs or cash-out in the initial product scope.

### I. Reliability, security and accessibility
- [ ] RLS and authorization tests for every user-owned table and share token.
- [ ] Backend rate limits, idempotency, provider caching and request budgets.
- [ ] Offline-first writes with durable sync queue and retry/backoff.
- [ ] Conflict strategy that never silently loses quantity or card metadata.
- [ ] Audit events for destructive inventory changes.
- [ ] Android device tests: camera permissions, gallery, low-memory, rotation and offline.
- [ ] Accessibility: scalable text, screen-reader labels, contrast and touch targets.
- [ ] Dutch and English localization.
- [ ] Backup/export and account deletion/data export workflows.

## Delivery order

1. **Foundation integrity:** canonical card/printing model, schema parity, sync queue, deletion/conflict safety and tests.
2. **Collector core:** collection search/filter/sort, inventory states, full card detail and quick actions.
3. **Binder engine:** custom binders, layouts, completion and safe sharing.
4. **Set completion:** checklists, missing/incoming/owned states and wishlist folders.
5. **Scanner 2.0:** multi-card tray, auto-scan, slab mode and resilient manual fallback.
6. **Market intelligence:** dated source-aware prices, history, collection insights and grading comparisons.
7. **Community & trading:** profiles, trade matching, clubs and sharing controls.
8. **Release hardening:** device matrix, security review, performance, accessibility and recovery testing.

## Acceptance and status rules

- **GREEN:** implementation exists, automated tests pass, and required integration/device evidence is attached.
- **RED:** a reproducible defect or failed test exists.
- **ORANGE:** not implemented, not tested, missing credentials, or evidence is incomplete.

A passing GitHub build only proves the checks in that workflow. It does not prove provider credentials, real card recognition, market-price correctness, physical-device behavior or multi-device synchronization.
