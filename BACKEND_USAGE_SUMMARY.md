# Backend Usage Summary

## System of record

Django REST Framework and PostgreSQL own application accounts and roles,
approved-driver status, trip records and state transitions, fare calculations,
trip history, driver earnings, and the application's payment-confirmation
status. Mobile clients authenticate with Firebase Authentication, exchange
their Firebase ID token for a Django JWT, and use the JWT for protected APIs.
The Next.js web passenger and driver screens authenticate with Django
credentials and use Django JWTs directly.

Firebase is still used for authentication, uploaded media, and limited
Realtime Database compatibility data:

- `/users/{firebaseUid}` retains passenger profile data.
- `/drivers/{firebaseUid}` may contain legacy driver profiles and transient
  status/device-token values. Active driver profile fields are stored in
  Django; `/onlineDrivers/{firebaseUid}` still carries live coordinates.
- `/onlineDrivers/{firebaseUid}` contains transient live coordinates and
  presence. Authenticated clients can read the location pool; a driver can
  write only their own record.
- Mobile driver profile/document images continue to use Firebase Storage.
- Web driver registration uploads the same required image set through Django
  multipart registration and stores those files under `MEDIA_ROOT`.

RTDB is not the source of truth for trips, payments, history, or driver
earnings. Mobile and web passenger/driver trip flows use Django. The Next.js
admin overview uses protected Django KPIs; the public landing page does not
expose administrative fleet, trip, or revenue aggregates.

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

Mobile driver coordinates are sent to Django and published to `/onlineDrivers`
for live map updates. The web driver console sends periodic Django heartbeats,
and the web passenger map reads recent approved-driver locations from Django.
Coordinates are transient location data, not trip state.

The web passenger and driver screens use the same Django trip endpoints for
booking, dispatch, status updates, history, delivery PIN verification, payment
confirmation, and earnings. Web driver presence and the passenger nearby-driver
map use Django (`POST /api/auth/heartbeat/` and
`GET /api/auth/nearby-drivers/`); mobile live presence continues to use Firebase
RTDB.

## Other Django responsibilities

- User registration, role-based access, Firebase token exchange, and driver
  approval.
- Landmark lookup and route/fare estimates.
- Driver documents, earnings and commission, receipts, ratings, cancellations,
  delivery PINs, chat, and emergency alerts.
- Admin dashboard APIs and reporting.

## Legacy driver profile import

The one-time command imports a Firebase Realtime Database JSON export of
`/drivers`. Keep that export outside the repository because it contains
personal data. It does not import photos or credentials: old photo URLs are
not guaranteed to be scoped to the driver's Firebase UID. Imported accounts
are linked by Firebase UID, receive unusable Django passwords, and remain
pending; records marked blocked become suspended. Existing non-empty Django
profile fields are preserved, and identity conflicts are reported and skipped.

Run a read-only preview first from `backend/`:

```sh
venv/bin/python manage.py import_legacy_driver_profiles --file /secure/path/drivers.json
```

Only after reviewing the preview, backing up the intended database, and
confirming its connection settings, explicitly add `--apply`. The command
requires the vehicle catalog migration to have been applied to that database.
This project change does not run the importer or apply database migrations.

## Driver image storage

Web sign-up requires profile and vehicle photos plus front/back ID, license,
and vehicle-registration images. Files are limited to JPEG, PNG, or WebP and
8 MB each. Download endpoints require the driver owner or fleet-admin role.
`MEDIA_ROOT` is configurable; the current Render Blueprint does not provision
persistent media storage, so production deployments must configure a durable
storage volume/backend before relying on uploaded files.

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
