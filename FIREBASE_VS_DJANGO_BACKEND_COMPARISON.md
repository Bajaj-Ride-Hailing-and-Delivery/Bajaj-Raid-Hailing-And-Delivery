# Firebase and Django Responsibilities

## Current architecture

Firebase Authentication provides mobile sign-in. The apps exchange Firebase
ID tokens for Django JWTs. Django and PostgreSQL are authoritative for
application roles, driver approval, trips, trip status, fares, earnings, trip
history, and payment-confirmation state.

Firebase remains responsible for authentication, image/document storage, push
delivery, and the limited RTDB paths still used by the mobile apps.

| Capability | Owner | Notes |
| --- | --- | --- |
| User sign-in | Firebase Authentication | ID token is exchanged with Django |
| Application role and driver approval | Django | RTDB profile fields do not grant API access |
| Trip creation, acceptance, status, and history | Django | RTDB trip paths are not used by current mobile flows |
| Payment confirmation status | Django | App-side passenger confirmation, not provider settlement |
| Driver earnings and commission | Django | Persistent backend calculation |
| Landmark search and fare estimation | Django | Uses GIS/routing APIs |
| Live driver map coordinates | Firebase RTDB and Django heartbeat | `/onlineDrivers/{firebaseUid}` is transient |
| Passenger/driver account-screen profile data | Firebase RTDB (legacy compatibility) | `/users/{firebaseUid}` and `/drivers/{firebaseUid}` |
| Profile/document media | Firebase Storage | Backend document APIs also persist driver-document metadata |
| Push delivery | Firebase Cloud Messaging | Does not own trip state |
| Admin dashboard | Django APIs | No Firebase RTDB trip database |

## Django-backed trip flow

1. Passenger creates a ride or delivery at `POST /api/trips/request/`.
2. Approved drivers poll `GET /api/trips/available/` and accept through
   `POST /api/trips/{id}/accept/`.
3. The assigned driver reports `arrived`, `started`, and `completed` using
   `POST /api/trips/{id}/status/`.
4. Delivery completion requires backend verification through
   `POST /api/trips/{id}/verify-otp/`.
5. The passenger sees the Django trip status and confirms payment through
   `POST /api/trips/{id}/payment/`.
6. Both history screens query Django; Firebase does not hold the authoritative
   trip or payment record.

The driver app polls the available-trip endpoint; it does not rely on Firebase
`/tripRequest` dispatch. Live driver coordinates are still published to
`/onlineDrivers` for passenger map updates, while Django heartbeat data is
included in trip API responses.

## Security and testing boundary

The current RTDB rules allow owners to access their own profile records and
authenticated clients to read the online-driver pool. Driver location writes
are restricted to the authenticated driver's UID and validated. Because
passenger clients currently read the full location pool, location visibility
is limited to authenticated clients, not to trip participants only.

The rules file has not yet passed Firebase Realtime Database Emulator tests.
Validate the allow/deny cases in
`firebase/SECURITY_RULES_DEPLOYMENT.md` before publishing.

Backend unit tests do not replace the remaining cloud/device checks: Firebase
rules emulator tests, Firebase sign-in/token exchange, and passenger/driver
trip walkthroughs must still be performed before release.
