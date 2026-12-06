# Android v1.0.0-beta.13

Improves date filtering, back navigation, Statistics chart interactions, and partner expense splitting:

- **Rolling up-to-today date ranges:** Transactions and Statistics now default to the most up-to-date whole month ending today (and support whole-week and whole-year windows up to today), with a range-highlighted month calendar in Select Period instead of a single-day marker.
- **True previous-page back navigation:** Tracks navigation history across bottom tabs, drawer routes, and Statistics-to-Entries drilldowns so pressing Back returns to the previous screen rather than jumping straight to Home.
- **Interactive Statistics chart:** Removes the bulky Period Details dropdown; hovering/holding keeps live value tooltips, while tapping any day, month, or year pins a compact floating popup showing values and a **View entries** button alongside a column/line highlight.
- **Live split amounts:** Shared expense forms (Quick Add Transaction and Recurring Rules) now calculate and display exact per-person monetary amounts alongside each partner's percentage in real time.
- **New app launcher icon:** Replaced the legacy red launcher icon with a new obsidian-navy interlocking glass rings icon across all Android adaptive and legacy mipmap densities.

- Static analysis clean (`flutter analyze`: 0 issues). 91 tests passed, with one opt-in live-backend test skipped.
- Version code 13 (`1.0.0-beta.13+13`), application ID `com.duowallet.app`; signed with existing release certificate (`461e7e571415bb4e25d21c05ea062937a41a6f8721ae056b4340f64ac872c72c`) and production configuration.
- APK SHA-256: `257c2992aa2a15034252b57da66cf6d3a3f87d847e2472a58060458e16b2c8f2`.
- Physical-device installation and live sync still require user verification.

# Android v1.0.0-beta.12

Replaces monogram brand badges with 185 real official bank and merchant logos bundled offline (`app/assets/brands/*.png`) so every account, transaction, and recurring bill renders crisp authentic brand marks with zero network dependency.

Expands the catalog to 41 Hungarian, Romanian, and European banks/fintechs/brokers (including Banca Transilvania / BT Pay, BCR / George, BRD, ING Bank, CEC Bank, Salt Bank, Garanti BBVA, Alpha Bank, Libra Internet Bank, Exim Banca Românească, Vista Bank, Intesa Sanpaolo / First Bank, Edenred, Pluxee, TradeVille, OTP, K&H, MBH, Erste, Raiffeisen, UniCredit, Revolut, Wise, N26, and more) and 144 merchants across Hungary, Romania, and major European supermarkets and online stores (Lidl, Kaufland, Carrefour, Mega Image, Profi, Penny, Auchan, Rewe, Edeka, Billa, Mercadona, Albert Heijn, Biedronka, eMAG, Amazon, MediaMarkt, Alza, Altex, Flanco, Dedeman, IKEA, Zalando, Wolt, Glovo, Bolt, Cărturești, and more), with Romanian and Hungarian diacritic-insensitive search and matching.

- Static analysis clean (`flutter analyze`: 0 issues). 89 tests passed, with one opt-in live-backend test skipped; includes full asset integrity verification for all 185 brand PNGs.
- Version code 12 (`1.0.0-beta.12+12`), application ID `com.duowallet.app`; signed with existing release certificate (`461e7e571415bb4e25d21c05ea062937a41a6f8721ae056b4340f64ac872c72c`) and production configuration.
- APK SHA-256: `b0d3352ba7ab8d499458ddf7ef954675989344500772da5f0db9b83311e9085c`.
- Physical-device installation and live sync still require user verification.

# Android v1.0.0-beta.11

Adds an offline catalog of 88 Hungarian, European, and global banks & merchants (OTP Bank, Revolut, Wise, K&H, Erste, MBH, Raiffeisen, MÁK/PMÁP, Lidl, Aldi, Spar, Wolt, Foodora, MVM Next, Telekom, MOL, IKEA, Netflix, Spotify, and more) with official brand logo badges, searchable pickers in Add Account and Quick Add Transaction, automatic category matching, and automatic brand recognition across all ledgers.

Replaces generic icons with 16 custom-generated tactile 3D place and category icons (`app/assets/icons/*.png`), replaces the Dashboard date/greeting header with a pinned always-visible top bar showing a live Total Balance pill and quick Search, and adds reduced-motion-safe micro-animations (tactile press scaling, animated progress bars, tabular number transitions, staggered card entrances, and animated navigation pill).

- Static analysis clean (`flutter analyze`: 0 issues). 89 tests passed, with one opt-in live-backend test skipped.
- Version code 11 (`1.0.0-beta.11+11`), application ID `com.duowallet.app`; signed with existing release certificate (`461e7e571415bb4e25d21c05ea062937a41a6f8721ae056b4340f64ac872c72c`) and production configuration.
- APK SHA-256: `f332b891683bb49f825992d7bd58c3e6b602457147017c2030790a3d30d0f982`.
- Physical-device installation and live sync still require user verification.

# Android v1.0.0-beta.10

Comprehensive UI/UX redesign modeled on modern personal and couples finance apps (layered light surfaces `#F4F6FA` canvas / `#FFFFFF` bordered cards / `#EFF3F8` inset wells, right-aligned tabular figures, left-anchored tinted category and account icons, clean pill filters and bottom navigation active indicator).

Fixes dashboard row stacking on 360dp viewports, removes overlapping extended FABs on Transactions, Accounts, and Categories, fixes floating label collisions in Goals, replaces the missing arrow glyph and broken alignment on Savings & Net Worth, adds compact Y-axis formatting in Statistics, improves Settle-Up hero contrast, and prevents localized Hungarian CTA truncation on 320px screens. Production sessions also hide demo badges and local-only privacy copy.

- Static analysis clean (`flutter analyze`: 0 issues). 86 tests passed, with one opt-in live-backend test skipped.
- All 16 routes verified across 360px/320px widths, 1.0x–2.0x text scales, EN/HU locales, empty/extreme states, and keyboard-open sheets, plus visual screenshot review.
- Version code 10 (`1.0.0-beta.10+10`), application ID `com.duowallet.app`; signed with existing release certificate (`461e7e571415bb4e25d21c05ea062937a41a6f8721ae056b4340f64ac872c72c`) and production configuration.
- APK SHA-256: `bf3090f61ea5f2825bdd8a173e0daf39dd3edad93b9be5e3f3a9d0ebb6e5bc64`.
- Physical-device installation and live sync still require user verification.

# Android v1.0.0-beta.9

Adds gallery profile photos, saved as bounded PNG thumbnails in the existing profile field so they remain available offline and use the existing profile sync and backup. Choose Photo in Household & Profile, select an image, then Save changes. Existing photo URLs remain supported. No database migration or public image bucket is required.

Adds 12 dp between the private cloud backup and restore-review buttons. Drawer primary destinations now navigate to their explicit route; Dashboard returns home even when the Home branch previously displayed Budgets or another supporting screen.

Updates Stats with cash-flow reporting and allows opening the underlying transactions for a chart period. Transactions start in the current month and support preset and custom date ranges.

- Static analysis clean. 86 tests passed, with one opt-in live-backend test skipped.
- Regression checks cover Dashboard navigation from pushed Budgets, photo thumbnail bounds, profile serialization, photo preview/save, and picker cancellation/failure.
- Version code 9; existing release signing configuration and production configuration retained.
- APK SHA-256: `8ce81c1b719b05f0b8667979c6eeff4b6aca73c102b2487613a71359186607c6`.
- Native gallery selection and photo synchronization between physical phones still require user verification.

# Android v1.0.0-beta.5

Small separation refinement to beta.4. Restores visible section dividers (previously covered by opaque Material children), adds white bordered cards only around selected dense workflows, and outlines recurring-item Edit. The light palette, layouts and navigation are retained.

- Analysis clean; 68 tests passed; one opt-in live-backend test skipped.
- All 16 routes checked with narrow screens, enlarged English/Hungarian text, empty/extreme data and keyboard sheets. [Review and screenshots](ui-ux/separation-refinement.md).
- Signed APK built with production configuration; version code 5, existing release signing certificate.
- SHA-256: `3ad21139a72f80b1f5b9124424dcb43a1248d0b9b2962b3da12097726288c747`.
- No backend data, Auth settings or sync behavior changed.

# Android v1.0.0-beta.4

Light-only UI redesign: white page and content surfaces, cobalt actions, navy text and restrained corner radii. Routine cards are replaced by unboxed sections and list rows. Home focuses on spending, settlement, accounts and recent transactions, with inline Add/Transfer actions that do not obscure balances. Dark-mode settings are removed.

Background polling is silent. A remote database notification no longer schedules a new network sync unless there are queued local edits. Errors and pending changes remain visible, with manual sync in Settings.

- Flutter analysis: no issues.
- Tests: 68 passed, one opt-in live-backend integration test skipped.
- All 16 routes checked across five language, width and text-scale combinations; empty/extreme records, keyboard sheets and dark-system/light-app behavior checked.
- Screenshots and researched design decisions: [light redesign](ui-ux/light-redesign.md).
- Release APK signature verified with the existing certificate; version code 4, application ID `com.duowallet.app`.
- APK SHA-256: `6f089c3b72d54915e2317dea9ef7ce1e970670d892639ec50cf7b03165bf545b`.
- No physical-device or TalkBack validation. No production data or Auth settings changed for this release.

# Android v1.0.0-beta.3

Simplifies signup and password recovery to one password entry, at least 8 characters, without forced character classes. Sign-in no longer applies signup strength rules. English and Hungarian guidance distinguishes rate limits, unconfirmed email, invalid credentials, server failures and connection timeouts. Signup success explains how existing users can sign in or reset their password.

- Hosted password settings read back after updating: minimum 8, no forced character classes; email verification remains enabled.
- Live disposable-user check: 8 lowercase letters accepted for login; 7-character signup rejected; test account removed without sending email.
- Focused Auth UI and security tests: 11 passed. Flutter analysis: no issues.
- Signed release APK built with existing production configuration. Physical-device install and inbox delivery remain unverified.
- Version code 3; application ID `com.duowallet.app`; signing certificate unchanged from beta.1 and beta.2.
- APK SHA-256: `b7c69d7547e23cd0f6412a548533c3af5ee81d06329d4c269b431c1aae6aafe1`.

# Android v1.0.0-beta.2

Replaces the Flutter launcher logo with original Duo Wallet artwork across Android launcher densities and adaptive icon masks. Version code 2, application ID `com.duowallet.app`, Android 8.0 and newer.

- Release APK built successfully with the existing production configuration.
- APK signature verified; certificate SHA-256 matches beta.1: `461e7e571415bb4e25d21c05ea062937a41a6f8721ae056b4340f64ac872c72c`.
- APK SHA-256: `6945c8246eccd1334b8816a04318f0fa32daf8430b6e26bf6cb4d45d14459d99`.
- Package metadata confirms version `1.0.0-beta.2` (2) and the adaptive launcher resource.
- Physical-device installation and launcher appearance have not been checked.
- Install over the signed beta.1 to retain app data. Existing beta limits below still apply.

# Android v1.0.0-beta.1

First signed beta APK for Android 8.0 (API 26) and newer. Version code 1, application ID `com.duowallet.app`. Install from the repository's GitHub Releases page. Allow installation from the browser or file manager used to open the download.

## Release checks

- Flutter analysis: no issues.
- Flutter tests: 66 passed; one real-service opt-in test skipped in the default suite and passed separately against the hosted backend.
- Hosted Auth/database/private Storage checks: 29 passed. Confirmation and password-reset emails were received by the owner.
- Release APK signature verified with Android `apksigner`; dedicated RSA 3072-bit release certificate, not a debug key.
- Certificate SHA-256: `461e7e571415bb4e25d21c05ea062937a41a6f8721ae056b4340f64ac872c72c`.
- APK SHA-256: `ef9b8e2fed0e0aca1e884dcdd318a654f60a3fb6dcd6774a44cea848463132a1`.
- Staged source and existing Git history scanned for deployment credentials and live identifiers before publication.
- APK scan confirmed administrator key, signing password and keystore files are absent. The public Supabase URL and publishable client key are necessarily compiled into the working client.

## Credential custody

The production configuration and release keystore remain local and ignored by Git. Signing material is stored outside the checkout under the owner's local application-data directory with restricted permissions. Back up the signing directory securely: future APK updates require that same key. No backend, SMTP or signing credentials were uploaded as GitHub repository secrets. GitHub Actions only runs analysis and tests; release binaries are built locally.

## Beta limits

A physical Android device was not connected during release preparation. Verify email confirmation and password-reset callbacks on the same phone that requested them, then verify sign-out/restart and two-phone synchronization before relying on the app as your only financial record. The custom URL callback has a manifest handler and configured redirect, but real-device operation is not yet certified.

Automatic APK updates and biometric app locking are not implemented. Download subsequent releases manually. A previous debug APK uses a different signing certificate and cannot be updated in place by this release; export any local-only data before removing a debug installation. Free-tier backend availability remains subject to Supabase pausing and email-provider limits.
