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
| Trip creation, acceptance, status, and history | Django | Mobile apps and web passenger/driver screens use Django; these flows do not read/write RTDB trips |
| Payment confirmation status | Django | App-side passenger confirmation, not provider settlement |
| Driver earnings and commission | Django | Persistent backend calculation |
| Landmark search and fare estimation | Django | Uses GIS/routing APIs |
| Live driver map coordinates | Mobile: Firebase RTDB; web: Django | Web locations come from recent driver heartbeats; mobile RTDB presence remains transient |
| Passenger account-screen profile data | Firebase RTDB | `/users/{firebaseUid}` remains owner-managed |
| Driver account-screen profile data | Django | Mobile profile reads/writes use `/api/auth/profile/`; Firebase Storage still holds images |
| Driver document metadata | Django | `/api/auth/driver/documents/upload/` stores Firebase Storage URLs and labels |
| Live mobile driver presence | Firebase RTDB | `/onlineDrivers/{firebaseUid}` remains the map's transient location feed; Django heartbeat also updates backend coordinates |
| Push delivery | Firebase Cloud Messaging | Does not own trip state |
| Admin dashboard | Django APIs | The overview uses protected Django KPIs; public visitors do not receive admin aggregates |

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
6. Mobile and web passenger/driver history screens query Django; Firebase does
   not hold their authoritative trip or payment record.

The mobile app and web driver console poll the available-trip endpoint; their
dispatch does not rely on Firebase `/tripRequest`. Live driver coordinates are
still published to `/onlineDrivers` by mobile drivers. The web driver console
sends periodic authenticated heartbeats, and its passenger map reads recent
approved-driver locations from `GET /api/auth/nearby-drivers/`.

The Next.js dashboard overview uses the protected Django KPI endpoint. The
public landing page does not display administrative fleet, trip, or revenue
aggregates; these values are not exposed through Firebase or an anonymous API.

## Security and testing boundary

The current RTDB rules allow owners to access passenger profile records and
authenticated clients to read the online-driver pool. The mobile app still
writes transient driver status/device-token values under `/drivers`, and older
Firebase profile records are retained; they are no longer the active driver
profile source. Because passenger clients currently read the full location
pool, location visibility is limited to authenticated clients, not to trip
participants only.

The rules file has not yet passed Firebase Realtime Database Emulator tests.
Validate the allow/deny cases in
`firebase/SECURITY_RULES_DEPLOYMENT.md` before publishing.

Backend unit tests do not replace the remaining cloud/device checks: Firebase
rules emulator tests, Firebase sign-in/token exchange, and passenger/driver
trip walkthroughs must still be performed before release.
