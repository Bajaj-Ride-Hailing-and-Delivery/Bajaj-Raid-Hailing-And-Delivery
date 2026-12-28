# Firebase Usage Analysis

This describes the current app integration after moving trip state to Django.
It replaces older analysis that described Firebase Realtime Database as the
trip-dispatch and history system.

## Firebase services still used

### Firebase Authentication

The passenger and driver apps use Firebase Authentication for sign-in. The
apps exchange the signed-in user's Firebase ID token at
`POST /api/auth/firebase/exchange/` and use the returned Django JWT for
application APIs. Django roles and driver approval determine access to trip
operations; client-writable Realtime Database profile fields do not grant
backend privileges.

### Realtime Database

Current mobile RTDB paths:

| Path | Use | Client access |
| --- | --- | --- |
| `/users/{firebaseUid}` | Passenger profile data used by account screens | Owner reads/writes own record |
| `/drivers/{firebaseUid}` | Driver profile data and online/offline display status | Owner reads/writes own record |
| `/onlineDrivers/{firebaseUid}` | Transient driver coordinates and presence | Any authenticated client reads; owner writes own record |

The passenger map reads `/onlineDrivers` to display nearby drivers. The driver
app updates its own location there, including while assigned to a trip. The
Django heartbeat also supplies driver coordinates to the trip API.

The current mobile trip flow does not use RTDB for trip creation, dispatch,
acceptance, status, payment, or history. Paths such as `/tripRequest`,
`/tripRequests`, `/driversAvailable`, `/activeTrips`, `/driverLocations`, and
`/tariff` in older documentation/rules describe legacy or unused flows. Do not
delete legacy database content solely because the current clients no longer
use it; inspect production data and backups first.

### Firebase Storage and Cloud Messaging

Firebase Storage is used for driver profile and document images. Firebase
Cloud Messaging is used by the backend notification integration; trip
assignment itself is discovered through the driver's authenticated Django API
feed, which the app polls.

## Django responsibilities

Django is authoritative for user roles, driver approval, trips, trip status,
fare and earnings calculations, trip history, delivery PIN verification, and
the app's payment-confirmation status. Payment confirmation is not payment
provider settlement verification.

The main mobile trip endpoints are:

- `POST /api/trips/request/`
- `GET /api/trips/available/`
- `POST /api/trips/{id}/accept/`
- `GET /api/trips/{id}/`
- `POST /api/trips/{id}/status/`
- `POST /api/trips/{id}/verify-otp/`
- `POST /api/trips/{id}/confirm-payment/`
- `GET /api/trips/history/`

## Realtime Database rules

`firebase/database.rules.json` denies unauthenticated access, limits profile
records to their owner, and validates driver coordinate writes. Authenticated
clients can read the complete online-driver pool because the passenger map
currently subscribes to that path. These rules have not yet been tested in the
Realtime Database Emulator. Follow
`firebase/SECURITY_RULES_DEPLOYMENT.md` and do not publish until its allow/deny
cases pass.

## Known boundary

The account screens still read and write passenger and driver profile data in
RTDB for compatibility. These profiles are not authoritative for trip/payment
permissions; Django's authenticated account and role are. Migrating all
profile reads/writes to Django is a separate cleanup from the completed
trip-state migration.
