# Implementation Progress: 20 Planned Features

This status reflects the repository code and checks run in this workspace.
GitHub Actions has a successful APK-release run for commit
`2f18bacc06fee48dbb9c2f7c30587b6cef9292c7`; that run does not include the
current uncommitted workspace changes or Firebase Rules Emulator tests.
Production Firebase and real-device workflows remain unverified.

## Feature status

| Step | Feature | Current status |
|---|---|---|
| 1 | Firebase security rules | Rules and emulator tests are authored; the CI dependency lockfile is present and the workflow uses Node 24/JDK 25. CI and production rule deployment have not been run. |
| 2 | Time-based fare | Implemented in Django fare calculation and routing. |
| 3 | FCM notifications | Both mobile apps register FCM tokens with Django; trip/chat/scheduled notices use server-side FCM. Live delivery is unverified because service-account credentials are not present in this workspace. |
| 4 | Payment selection | Cash, Telebirr, and CBE Birr are selectable. Cash/digital payment confirmation is a passenger assertion recorded by Django; digital transfers happen outside the app and are not verified or settled by a provider. The payment dialog now says this explicitly. Provider settlement needs official merchant API documentation/access. |
| 5 | Bid validation | Django validation is implemented and covered by backend tests. |
| 6 | Driver offline detection | Heartbeat and offline-detection groundwork exists. Production scheduling and Firebase synchronization still need verification. |
| 7 | Cancellation penalties | Matches the chosen policy: a 1-hour block at 3 cancellations in 24 hours, plus a durable admin review flag at 5 cancellations in 7 days. |
| 8 | Actual-route fare adjustment | Driver GPS samples are accumulated while a trip is started. Django recalculates before completion; passengers accept/reject material changes before payment. Accepted changes update trip fare and driver net/commission totals. If usable GPS samples are missing, the booked fare remains. |
| 9 | Driver earnings dashboard | Enhanced Django earnings endpoint is connected to the driver earnings screen. |
| 10 | Driver approval workflow | Django approval endpoints and the Next.js admin review queue exist. |
| 11 | Passenger history filters | Passenger screen uses Django filters for date, trip type, payment method, status, and minimum driver rating. |
| 12 | Scheduled rides | Passenger can choose a future pickup time; approved online drivers within 10 km receive a non-actionable heads-up 15–30 minutes ahead, and trips become available within 15 minutes of pickup. |
| 13 | Favorite locations | Passenger can save, select, and delete favorite destinations using Django APIs. |
| 14 | Driver demand heat map | Admin heat-map page and Django demand endpoint exist. |
| 15 | Amharic UI | English/Amharic resources and persisted language selection are available in both mobile apps. Passenger booking, destination search, history, favorites, referrals, emergency/tariff drawer, and about/profile screens are localized. Driver dashboard, earnings, trip history, settings/profile, help, trip chat, delivery handover, maintenance, registration, and profile-update flows are localized. Other older mobile screens still need a full hard-coded-text audit, so app-wide translation remains incomplete. |
| 16 | In-app chat | Passenger and driver screens use Django polling and quick replies. Chat history is deleted on trip completion; new messages are blocked afterward. Server push alerts the other trip participant and opens chat when tapped; live delivery remains unverified. |
| 17 | Referrals | Referral rewards are credited to both users' wallet balances and ledger; credits automatically reduce future fares, with cancellation refunds and unused-credit reconciliation after fare adjustment. |
| 18 | Trip protection | Disabled pending insurer approval. Django now rejects API requests that opt in, so no unapproved protection fee is charged. |
| 19 | Vehicle maintenance reminders | Driver can edit oil-change, inspection, and insurance dates. The daily command sends one oil reminder after 90 days since the recorded change and inspection/insurance reminders 7 days before expiry. The oil reminder advises following the vehicle manual. |
| 20 | A* comparison | A* router and comparison endpoint/tests exist. |

## Verification completed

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
- Local checks/builds were not run after the latest payment-dialog and localization edits, per the user's low-RAM constraint. Use a CI branch/PR build to validate those final edits before merging or releasing.
- The latest localization additions across passenger booking/search/history/favorites/referrals/navigation and driver dashboard/earnings/settings/help/trip/delivery/maintenance flows have not been built or analyzed locally; the user requested GitHub CI validation instead.
- A source-only consistency check for driver localization passed: 190 matching English/Amharic keys, every key declared and implemented, no unresolved `strings.*` getters, and no localized getters inside `const Text` widgets. Registration and profile-update source changes have not been compiled or analyzed.
- GitHub Actions APK-release workflow run
  [#78](https://github.com/temesgenzelalem/smart_meter_taxi_debremarkos_city-/actions/runs/51838813888)
  completed successfully for the earlier commit above. It does not validate
  changes made only in this workspace.

## Remaining release blockers

- Audit and finish app-wide Amharic translation beyond the driver registration/profile-update flows and previously localized screens.
- Integrate a digital payment provider after official merchant API access/docs are available; no provider credentials or documentation were supplied.
- Decide and approve insurance provider/coverage terms before exposing a
  protection fee as insurance (user chose to keep this disabled meanwhile).
- Provide Firebase credentials securely in the deployment environment and
  verify live FCM delivery; never commit the service-account JSON file.
- Run Firebase Rules Emulator tests in GitHub Actions; the successful APK
  workflow run did not include the Rules Emulator job or current local changes.
- Perform real-phone walkthroughs after obtaining CI APK artifacts.
- Revoke and rotate the Firebase service-account key that was previously embedded in passenger-app source; deleting the file does not remove it from existing Git history.
- Review the full uncommitted file list and stage only the intended Bajaj project files. Do not push an unreviewed blanket stage.

No commit or push has been made. Local emulator/device testing remains avoided
because the development PC has limited RAM.
