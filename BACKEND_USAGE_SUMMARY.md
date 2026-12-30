# Backend Usage Summary

## System of record

Django REST Framework and PostgreSQL own application accounts and roles,
approved-driver status, trip records and state transitions, fare calculations,
trip history, driver earnings, and the application's payment-confirmation
status. Mobile clients authenticate with Firebase Authentication, exchange
their Firebase ID token for a Django JWT, and use the JWT for protected APIs.

Firebase is still used for authentication, uploaded media, and limited
Realtime Database compatibility data:

- `/users/{firebaseUid}` and `/drivers/{firebaseUid}` contain mobile profile
  data used by existing account screens.
- `/onlineDrivers/{firebaseUid}` contains transient live coordinates and
  presence. Authenticated clients can read the location pool; a driver can
  write only their own record.
- Firebase Storage remains in use for profile and driver-document uploads.

RTDB is not the source of truth for trips, payments, history, or driver
earnings. Older RTDB records may still exist, but the current trip flow does
not read or write them.

## Mobile trip lifecycle

1. Passenger app creates the trip through `POST /api/trips/request/`.
2. An approved driver app polls `GET /api/trips/available/` and accepts with
   `POST /api/trips/{id}/accept/`.
3. The assigned driver updates `arrived`, `started`, and `completed` through
   `POST /api/trips/{id}/status/`.
4. Delivery PIN verification is performed by
   `POST /api/trips/{id}/verify-otp/`.
5. Passenger and driver history are fetched from Django. The passenger confirms
   payment after completion through `POST /api/trips/{id}/payment/`.

The payment endpoint records passenger confirmation in Django. It does not
verify settlement with Telebirr, CBE Birr, or another payment provider.

Driver GPS coordinates are sent to Django for trip availability/location
responses and published to `/onlineDrivers` for live map updates. They are
transient location data, not trip state.

## Other Django responsibilities

- User registration, role-based access, Firebase token exchange, and driver
  approval.
- Landmark lookup and route/fare estimates.
- Driver documents, earnings and commission, receipts, ratings, cancellations,
  delivery PINs, chat, and emergency alerts.
- Admin dashboard APIs and reporting.

## Testing and deployment notes

- The Django test suite and migration checks should be run from `backend/`.
- GitHub Actions builds both APKs and tests the RTDB rules in a cloud emulator.
  This avoids using the developer's local RAM, but does not verify mobile
  runtime behavior on a phone.
- `firebase/database.rules.json` is tested against the emulator in CI. It is
  not deployed by that workflow. See
  `firebase/SECURITY_RULES_DEPLOYMENT.md` for running CI and device checks.
- Do not sync the Render Blueprint blindly. Confirm the live service's database
  persistence, build command, scheduled jobs, and pricing first.
