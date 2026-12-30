# Implementation Progress: 20 Planned Features

**Updated:** December 30, 2026

This table summarizes implementation status; it is not a declaration that the
whole system is production-ready. [PR #3](https://github.com/Bajaj-Ride-Hailing-and-Delivery/Bajaj-Raid-Hailing-And-Delivery/pull/3)
was merged into `main`. GitHub Actions run
[#88](https://github.com/Bajaj-Ride-Hailing-and-Delivery/Bajaj-Raid-Hailing-And-Delivery/actions/runs/52774090974)
passed the Firebase Realtime Database rules test and built both mobile APKs.
Targeted device checks are recorded below. Production deployment and full
end-to-end workflows remain unverified.

## Feature status

| Step | Feature | Current status |
|---|---|---|
| 1 | Firebase security rules | Rules deny unauthenticated access, restrict user/driver profile access by UID, validate driver coordinates, and reject unexpected online-location fields. The Firebase Rules Emulator test passed in CI run #88. No production rule deployment has been performed. |
| 2 | Time-based fare | Implemented in Django fare calculation and routing. |
| 3 | FCM notifications | Both mobile apps register FCM tokens with Django; trip/chat/scheduled notices use server-side FCM. The replacement Firebase Admin credential initialized successfully on Render, but live notification delivery is still unverified. |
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
| 14 | Driver demand heat map | Admin heat-map page and Django demand endpoint exist. |
| 15 | Amharic UI | English/Amharic resources and persisted language selection are available in both mobile apps. Passenger and driver registration, OTP, blocked-account, profile setup, booking, destination search, history, favorites, referrals, emergency/tariff, sign-out, map, live-trip, payment, and chat screens are localized. Driver dashboard, earnings, trip history, settings/profile, help, delivery handover, maintenance, registration, profile-update, and legacy email-auth screens are localized. Default location fallbacks and retry actions are localized. Remaining non-Amharic provider/attribution labels and locale-neutral technical/currency names remain appropriate; a final hard-coded-text audit is still needed. |
| 16 | In-app chat | Passenger and driver screens use Django polling and quick replies. Chat history is deleted on trip completion; new messages are blocked afterward. Server push alerts the other trip participant and opens chat when tapped; live delivery remains unverified. |
| 17 | Referrals | Referral rewards are credited to both users' wallet balances and ledger; credits automatically reduce future fares, with cancellation refunds and unused-credit reconciliation after fare adjustment. |
| 18 | Trip protection | Disabled pending insurer approval. Django now rejects API requests that opt in, so no unapproved protection fee is charged. |
| 19 | Vehicle maintenance reminders | Driver can edit oil-change, inspection, and insurance dates. The daily command sends one oil reminder after 90 days since the recorded change and inspection/insurance reminders 7 days before expiry. The oil reminder advises following the vehicle manual. |
| 20 | A* comparison | A* router and comparison endpoint/tests exist. |

## Verification completed

- GitHub Actions run
  [#88](https://github.com/Bajaj-Ride-Hailing-and-Delivery/Bajaj-Raid-Hailing-And-Delivery/actions/runs/52774090974)
  passed all three jobs: Firebase Realtime Database rules, Passenger APK build,
  and Driver APK build. It built commit
  `542429c7b77ef71ed4dc6bdd735adc186d302a37`, merged through
  [PR #3](https://github.com/Bajaj-Ride-Hailing-and-Delivery/Bajaj-Raid-Hailing-And-Delivery/pull/3).
- On a Samsung SM-A127F running Android 13, Passenger Google sign-in reached the map. The About page no longer displays the developer attribution; the support contact remains.
- On the same device, Driver registration and Basic Information opened without the previous crash. The signed-in account email populated after restart, and the phone field remained editable. No personal registration data was entered or submitted.
- These device checks cover the tested screens and sign-in path only; they do not verify complete driver onboarding, document upload/submission, trip completion, or live notification delivery.
- Django backend suite: **46 tests passed** using a temporary SQLite test database because local PostgreSQL is not running.
- Django `check`: passed; migration consistency check reports no model changes.
- Focused referral-wallet booking/refund and scheduled-notice tests passed, including notice deduplication.
- Targeted cancellation, fare-adjustment, chat-lifecycle, and oil-reminder tests passed.
- The Firebase rules test lockfile is installable with `npm ci`. Emulator execution is not yet verified locally because the installed Java is 17 and the current Firebase CLI requires Java 25; the GitHub workflow now provisions Java 25.
- Passenger FCM registration source analyzes without issues; driver FCM registration source analyzes without Dart errors. Existing analyzer infos remain in the broader home/API screens.
- New passenger history, favorites, referral, and chat UI components plus the
  driver maintenance and chat components: `dart analyze` reported no issues.
- Earlier focused analyzer runs found no Dart errors in changed files, though
  existing warnings/infos remain in some screens. No local Flutter build,
  analyzer, or Firebase emulator run was performed for this merge because of
  the PC's RAM constraint; CI run #88 compiled both apps and ran the rules test.
- Delivery package notes now persist through the passenger request, Django API/model, and driver trip request; covered by backend regression tests.
- Passenger and driver language preference persistence tests pass; their new
  settings sources and focused tests analyze without issues.
- Django rejects `insurance_opted=true` until coverage is approved; the scheduled-trip regression test verifies the opt-in is rejected.
- A prior source-only consistency check for driver localization passed with matching English/Amharic keys, every key declared and implemented, no unresolved `strings.*` getters, and no localized getters inside `const Text` widgets.
- The OTP screens in both mobile apps obtain `AppLocalizations` inside
  `verifyOTP` as well as `build`, avoiding the known callback-scope compile
  issue; the merged apps compiled in CI.
- The replacement Firebase Admin credential now initializes successfully in the live Render startup logs. Live FCM delivery to a physical or test device remains unverified.
- Source audit completed for active user-facing literals: intentional locale-neutral names/codes and language-option labels remain; active mixed-language map tooltips and the Passenger "Or" separator are localized.
- Passenger and Driver English/Amharic ARB key sets match exactly: 205 Passenger keys and 230 Driver keys. This is a key-consistency check, not a local Dart build/analyzer result.
- The previous APK workflow run #78 is superseded for the merged PR by run #88 above.

## Remaining release blockers

- Complete a controlled end-to-end walkthrough with test accounts, covering driver document submission/approval and a full passenger trip; the device checks above did not submit personal documents or complete a trip.
- Keep Telebirr/CBE provider settlement deferred until the user obtains official merchant API access and asks to resume integration. Current selections and manual confirmation remain, but the app does not verify external transfers.
- Decide and approve insurance provider/coverage terms before exposing a
  protection fee as insurance (user chose to keep this disabled meanwhile).
- Verify live FCM delivery using a controlled test device. The Firebase Admin
  credential is configured on Render; never commit its service-account JSON.
- Review and deploy Firebase Realtime Database rules to production only after
  approval; CI tests passing does not mean production rules were deployed.
- Resolve Firebase phone-auth region/policy restrictions before retrying SMS
  OTP; do not retry while the service is blocked or rate-limited.
- Revoke and rotate the Firebase service-account key that was previously embedded in passenger-app source; deleting the file does not remove it from existing Git history.
