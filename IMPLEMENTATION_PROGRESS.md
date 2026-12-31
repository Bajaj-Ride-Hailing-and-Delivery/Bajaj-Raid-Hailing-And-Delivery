# Implementation Progress: 20 Planned Features

This status reflects the repository code and checks run in this workspace.
GitHub Actions has a successful APK-release run for commit
`2f18bacc06fee48dbb9c2f7c30587b6cef9292c7`; that run does not include the
current uncommitted workspace changes or Firebase Rules Emulator tests.
Production Firebase and real-device workflows remain unverified.

> **Current stabilization work is in progress:** authentication defaults,
> Decimal money fields, fare road-condition propagation, API bootstrap-route
> removal, migrations, focused regression tests, and backend CI are being
> updated in the workspace. These changes have not been tested or deployed,
> and the live Swagger schema may still reflect an older deployment.
>
> The Next.js passenger and driver trip screens now use Django for
> authentication, trips, earnings, driver heartbeats, and nearby-driver
> locations. The admin overview now uses protected Django KPIs, and the public
> landing page no longer shows administrative aggregates. These changes are
> source-only and unverified locally under the low-RAM constraint.

## User-selected enhancements 1–19

These are the current statuses for the separately selected enhancement list;
the older 1–21 roadmap below remains as historical project context.

| # | Feature | Current status |
|---|---|---|
| 1 | CSV exports for trips, driver earnings, and revenue | Implemented with date filters, admin authorization, formula-safe values, and tests. Earnings use the current 10% commission estimate; “paid” revenue still reflects passenger-confirmed payment, not a payment provider settlement. |
| 2 | SMS notifications | Not integrated: provider account and credentials are still required. |
| 3 | Payment integration | Not integrated: official merchant API access and credentials are still required. Existing in-app payment confirmation is not provider verification. |
| 4 | Push notifications | Existing FCM code is used for trip/chat/scheduled notices; SOS now sends best-effort app notifications to the other trip participant and active admin accounts. Live delivery was not verified in this workspace. |
| 5 | Activity audit log | Implemented with an admin feed and mutation/export events. |
| 6 | RBAC | Implemented with permission-specific API checks, predefined Django groups, and a migration assigning existing `role=admin` users to `Full Admin`. |
| 7 | Driver performance analytics | Implemented as a fleet-authorized API and admin table using completed/cancelled trips, completion rate, ratings, and recorded wallet/commission totals. |
| 8 | Scheduled rides | Existing flow retained; dispatch and notification deduplication tests pass. |
| 9 | Ride sharing / carpooling | Implemented as an opt-in, two-trip match: both pickup and drop-off must be within 1 km, pickup times within 15 minutes, both passengers and the driver must accept, and each passenger keeps the full fare. The backend synchronizes assignment/status/completion, handles decline/expiry/cancellation, and limits partner contact details to the assigned driver. Passenger and driver apps display the proposal and shared route in English and Amharic. Focused backend tests pass; live delivery and device UI testing remain deployment checks. |
| 10 | Promo codes | Existing source implementation retained; focused reward tests pass. |
| 11 | Emergency SOS enhancements | Implemented coordinate validation, best-effort push to trip counterpart/admins, an admin safety queue, resolution tracking, and audit events. The app explicitly does not claim to contact emergency services. |
| 12 | Driver incentives | Existing configurable weekly incentive implementation retained; focused reward tests pass. |
| 13 | Passenger loyalty | Existing configurable loyalty credit implementation retained; focused reward tests pass. |
| 14 | Visible English/Amharic switch | Present in passenger drawer and driver settings/profile; this change adds matching English/Amharic lost-item labels. Localization getter parity was checked. |
| 15 | Weather-based pricing | Excluded. |
| 16 | AI route optimization | Implemented as a deterministic multi-objective optimizer with no paid AI provider. It compares Dijkstra and A* candidates using distance, travel time, peak-hour congestion, surface quality, and road condition. It exposes `POST /api/gis/optimize-route/` as a separate endpoint; normal trip fare estimates continue to use the existing Dijkstra route. |
| 17 | Carbon footprint | Excluded. |
| 18 | Corporate accounts | Future work. |
| 19 | Lost and found | Implemented with trip-participant reports, a safety-staff queue, status updates, audit events, and mobile trip-history entry points. Reporter contact details are not exposed to the other participant. |

## Feature status

| Step | Feature | Current status |
|---|---|---|
| 1 | Firebase security rules | Rules deny unauthenticated access, restrict user/driver profile access by UID, validate driver coordinates, and reject unexpected online-location fields. Emulator tests and CI workflow are authored; this workspace has not run the emulator, and production rule deployment has not been performed. |
| 2 | Time-based fare | Implemented in Django fare calculation and routing. |
| 3 | FCM notifications | Both mobile apps register FCM tokens with Django; trip/chat/scheduled notices use server-side FCM. Live delivery is unverified because service-account credentials are not present in this workspace. |
| 4 | Payment selection | Cash, Telebirr, and CBE Birr remain selectable. Cash/digital payment confirmation is a passenger assertion recorded by Django; digital transfers happen outside the app and are not verified or settled by a provider. The payment dialog says this explicitly. Provider integration is deferred at the user's request until official merchant API access is available. |
| 5 | Bid validation | Django validation is implemented and covered by backend tests. |
| 6 | Driver offline detection | Django heartbeat updates `last_seen_at`; approved online drivers stale beyond 5 minutes are marked offline by a scheduled Render cron. Passenger map now ignores and periodically removes driver locations older than 5 minutes. Mobile heartbeat and Firebase offline cleanup exist, but production scheduling and live Firebase synchronization remain unverified. |
| 7 | Cancellation penalties | Matches the chosen policy: a 1-hour block at 3 cancellations in 24 hours, plus a durable admin review flag at 5 cancellations in 7 days. |
| 8 | Actual-route fare adjustment | Driver GPS samples are accumulated while a trip is started. Django recalculates before completion; passengers accept/reject material changes before payment. Accepted changes update trip fare and driver net/commission totals. If usable GPS samples are missing, the booked fare remains. |
| 9 | Driver earnings dashboard | Enhanced Django earnings endpoint is connected to the driver earnings screen. |
| 10 | Driver approval workflow | Django approval endpoints and the Next.js admin review queue exist. |
| 11 | Passenger history filters | Passenger screen uses Django filters for date, trip type, payment method, status, and minimum driver rating. |
| 12 | Scheduled rides | Passenger can choose a future pickup time; approved online drivers within 10 km receive a non-actionable heads-up 15–30 minutes ahead, and trips become available within 15 minutes of pickup. |
| 13 | Favorite locations | Passenger can save, select, and delete favorite destinations using Django APIs. |
| 14 | Driver demand heat map and baseline prediction | Existing historical demand summary remains. Added a protected next-hour forecast that averages pickup requests by roughly 500 m coordinate cell for the same weekday/hour over the previous four weeks, displayed on the admin heat-map page. This is a seasonal-average baseline, not a trained ML model; CI/deployment verification is pending. |
| 15 | Amharic UI | English/Amharic resources and persisted language selection are available in both mobile apps. Passenger and driver registration, OTP, blocked-account, profile setup, booking, destination search, history, favorites, referrals, emergency/tariff, sign-out, map, live-trip, payment, and chat screens are localized. Driver dashboard, earnings, trip history, settings/profile, help, delivery handover, maintenance, registration, profile-update, and legacy email-auth screens are localized. Default location fallbacks and retry actions are localized. Remaining non-Amharic provider/attribution labels and locale-neutral technical/currency names remain appropriate; a final hard-coded-text audit is still needed. |
| 16 | In-app chat | Passenger and driver screens use Django polling and quick replies. Chat history is deleted on trip completion; new messages are blocked afterward. Server push alerts the other trip participant and opens chat when tapped; live delivery remains unverified. |
| 17 | Referrals | Referral rewards are credited to both users' wallet balances and ledger; credits automatically reduce future fares, with cancellation refunds and unused-credit reconciliation after fare adjustment. |
| 18 | Trip protection | Disabled pending insurer approval. Django now rejects API requests that opt in, so no unapproved protection fee is charged. |
| 19 | Vehicle maintenance reminders | Driver can edit oil-change, inspection, and insurance dates. The daily command sends one oil reminder after 90 days since the recorded change and inspection/insurance reminders 7 days before expiry. The oil reminder advises following the vehicle manual. |
| 20 | A* comparison | A* router and comparison endpoint/tests exist. |
| 21 | Promo codes, passenger loyalty, and driver incentives | Source implementation added: capped percentage promo codes with admin management and passenger entry; configurable loyalty wallet credits and weekly paid-trip driver milestones with admin settings and budget limits. All reward programs default to inactive. Passenger/driver screens show loyalty and incentive status. Payment remains the existing manual passenger confirmation, not provider-verified settlement. Six focused Django reward tests pass. |

## Verification completed

- Current enhancement work: 24 focused Django tests passed across report
  exports/audit, RBAC, rewards, SOS, driver performance, and lost-and-found.
  The SOS tests were rerun after tightening notification recipients; all 4
  passed. The two scheduled-ride regression tests also passed, and
  `makemigrations --check --dry-run` reports no model drift.
- Targeted ESLint passed for the new SOS and lost-and-found admin pages, driver
  performance page, sidebar, and API client. Full TypeScript checking still
  fails only at the existing `src/app/page.tsx:383` translation-key type error.
- Passenger and driver English/Amharic localization getter keys match. Changed
  Dart files were formatted, but no Flutter build/analyzer was run under the
  low-RAM constraint.
- Django backend suite: **46 tests passed** using a temporary SQLite test database because local PostgreSQL is not running.
- Django `check`: passed; migration consistency check reports no model changes.
- Focused referral-wallet booking/refund and scheduled-notice tests passed, including notice deduplication.
- Targeted cancellation, fare-adjustment, chat-lifecycle, and oil-reminder tests passed.
- The Firebase rules test lockfile is installable with `npm ci`. Emulator execution is not yet verified locally because the installed Java is 17 and the current Firebase CLI requires Java 25; the GitHub workflow now provisions Java 25.
- Passenger FCM registration source analyzes without issues; driver FCM registration source analyzes without Dart errors. Existing analyzer infos remain in the broader home/API screens.
- New passenger history, favorites, referral, and chat UI components plus the
  driver maintenance and chat components: `dart analyze` reported no issues.
- Changed passenger and driver files analyze without Dart errors; analyzer exits
  nonzero on existing warnings/infos in those screens. No emulator or device
  build was run.
- Delivery package notes now persist through the passenger request, Django API/model, and driver trip request; covered by backend regression tests.
- Passenger and driver language preference persistence tests pass; their new
  settings sources and focused tests analyze without issues.
- Django rejects `insurance_opted=true` until coverage is approved; the scheduled-trip regression test verifies the opt-in is rejected.
- No local emulator, build, test, or analyzer has been run since the user's low-RAM instruction. The recent Firebase rules, stale-location filtering, and localization changes are source-reviewed only and still need CI/device verification before release.
- The focused reward test module passes 6 tests on an in-memory SQLite database, and Django reports no model/migration drift. The Firebase Admin key is absent locally, so startup logs show its expected initialization warning; tests do not require Firebase delivery.
- Targeted ESLint passes for the new admin page, its sidebar, and API client. Full TypeScript checking still reports a type error in the existing `src/app/page.tsx`; the reward page and sidebar produced no TypeScript diagnostics. Mobile Flutter builds/analyzers remain unrun per the low-RAM constraint.
- No reward migrations have been applied to production; deploy only after review and approval.
- A prior source-only consistency check for driver localization passed with matching English/Amharic keys, every key declared and implemented, no unresolved `strings.*` getters, and no localized getters inside `const Text` widgets. Later source additions have not been run through a build or analyzer.
- The OTP screens in both mobile apps now obtain `AppLocalizations` inside `verifyOTP` as well as `build`, avoiding the known callback-scope compile issue. This fix has not been compiled locally.
- The replacement Firebase Admin credential now initializes successfully in the live Render startup logs. Live FCM delivery to a physical or test device remains unverified.
- Source audit completed for active user-facing literals: intentional locale-neutral names/codes and language-option labels remain; active mixed-language map tooltips and the Passenger "Or" separator are localized.
- Passenger and Driver English/Amharic ARB key sets match exactly: 205 Passenger keys and 230 Driver keys. This is a key-consistency check, not a local Dart build/analyzer result.
- GitHub Actions APK-release workflow run
  [#78](https://github.com/temesgenzelalem/smart_meter_taxi_debremarkos_city-/actions/runs/51838813888)
  completed successfully for the earlier commit above. It does not validate
  changes made only in this workspace.

## Remaining release blockers

- Source implementation phase: complete under the documented scope. No TODO/FIXME/UnimplementedError markers were found in app/backend Dart/Python source; remaining work is post-push verification and external approvals/credentials.
- Keep Telebirr/CBE provider settlement deferred until the user obtains official merchant API access and asks to resume integration. Current selections and manual confirmation remain, but the app does not verify external transfers.
- Decide and approve insurance provider/coverage terms before exposing a
  protection fee as insurance (user chose to keep this disabled meanwhile).
- Provide Firebase credentials securely in the deployment environment and
  verify live FCM delivery; never commit the service-account JSON file.
- Run the Firebase Rules Emulator job in GitHub Actions when the user approves remote CI; do not run it on the user's PC. No production rule deployment has been done.
- Perform real-phone walkthroughs after obtaining CI APK artifacts.
- Revoke and rotate the Firebase service-account key that was previously embedded in passenger-app source; deleting the file does not remove it from existing Git history.
- Review the full uncommitted file list and stage only the intended Bajaj project files. Do not push an unreviewed blanket stage.

No commit or push has been made. Local emulator/device testing remains avoided
because the development PC has limited RAM.
