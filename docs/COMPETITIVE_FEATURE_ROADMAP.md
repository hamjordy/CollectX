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

## ValoTCG feature research (additional reference)

Reviewed ValoTCG's official product page, Google Play listing and pricing/features pages on 25 December 2026. Its public feature set includes individual multi-TCG recognition, batch and binder-page scans (up to 9 cards), slab-label recognition, card-condition/grade assessment, card and sealed-product wallets, customizable/shareable wallets, market prices and completed-sales context, price history, graded prices and population data, market analytics, wishlists and price alerts, CSV/PDF exports, an AI collector assistant with cited/date-stamped figures, and sealed-product restock alerts. Availability differs by plan and data source.

Sources:
- https://valotcg.com/en
- https://play.google.com/store/apps/details?id=com.valotcg.mobile
- https://valotcg.com/en/pricing

CollectX implementation requirements inspired by those capabilities:
- [ ] **Batch capture:** scan a binder page or group photo, detect up to 9 candidate cards, let the user crop/review/correct each result, then add selected cards together. Never silently add low-confidence matches.
- [ ] **Slab recognition:** read grading-label text and map it to a card candidate; user confirms company, grade and certification number.
- [ ] **Condition assistant:** guided visual checklist with separate raw-card condition and grading-company scale; show an estimate, not a promised grade.
- [ ] **Sealed inventory:** track sealed boxes, packs, decks and products separately from single cards, with quantity, condition, cost, estimated value and storage location.
- [ ] **Wallets:** multiple named collections/wallets, custom cover/photo, configurable visible columns and read-only share link/QR with revocation.
- [ ] **Market data:** completed sales where licensed/available, asking prices separately labelled, dated price history, raw/graded comparisons, population data and liquidity/volatility indicators only where source data supports them.
- [ ] **Smart wishlist:** target prices, priority, folders and opt-in price notifications.
- [ ] **Collector assistant:** ask questions about owned cards, sets, sealed products and market changes; every numeric claim must show its source, currency and timestamp. If no reliable data exists, say so.
- [ ] **Exports:** CSV and PDF export for cards, sealed products, binders and valuation snapshots.
- [ ] **Sealed restock alerts:** optional notifications for selected products/retailers only if a dependable and permitted stock feed is available; no checkout or purchase flow.

**Explicit CollectX boundary:** do not implement ValoTCG seller dashboards, public storefronts, listing management, Vinted/eBay sales tools, tax reports, sales-margin tracking or any marketplace/payment/cash-out flow in the initial CollectX scope. Focus on collecting, cataloguing, scanning, valuation, organization and private sharing/trading. Do not copy ValoTCG's proprietary code, visual assets, text or exact UI.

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
- [x] Multiple named offline collections with independent local storage and switching.
- [ ] Account-level cloud collections, per-game smart views and cross-device collection switching.
- [ ] Inventory states: owned, incoming, for-trade, loaned and sold/removed.
- [ ] Condition, acquisition date, acquisition cost, notes and storage location.
- [ ] Quantity editing and duplicate/printing-safe merge rules.
- [ ] Bulk import/export (CSV/JSON) with preview, validation and rollback.
- [x] Basic collection search, game/condition filters and sorting by name, quantity, game and estimated value.
- [ ] Saved views and advanced multi-field filters.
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
- [x] Offline-first wishlist for all 12 configured TCG labels.
- [x] Wishlist entries with set, card number, priority, optional target price and notes.
- [x] Duplicate-aware wishlist entries, editing, removal with undo and priority filtering.
- [x] Confirmed move from wishlist to owned collection with local persistence and collection cloud-sync attempt.
- [x] Account wishlist sync across signed-in devices with timestamp conflict handling.
- [x] Cloud deletion tombstones prevent stale devices from restoring removed wishlist cards.
- [ ] Wishlist folders and saved filters.
- [ ] Duplicate-aware missing-card suggestions from complete set checklists.
- [ ] Notifications for wishlist/price changes only when reliable data exists.

**Current wishlist scope:** target prices are manual reminders, not live market quotes. Wishlist sync requires signing in; offline mode remains device-only and queues local changes for the next successful sync. Sync is timestamp-based rather than a full conflict-free replicated data model.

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
