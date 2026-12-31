# Software Requirements Specification

## Smart Bajaj Ride-Hailing and Delivery System

| Document property | Value |
|---|---|
| Version | 1.0 |
| Status | Draft for advisor and stakeholder review |
| Product area | Debre Markos, Ethiopia |
| Currency | Ethiopian Birr (ETB) |
| Languages | English and Amharic |
| System scope | `BajajRideHalingAndDelivery` only |

This specification describes the current product scope and requirements based
on the source code and project documentation in this folder. It distinguishes
implemented source behavior from integrations or deployment behavior that
still need external credentials, approval, or live verification. It is not a
claim that every feature has been accepted in production.

## 1. Introduction

### 1.1 Purpose

This document specifies the functional and non-functional requirements for the
Smart Bajaj Ride-Hailing and Delivery System. It is intended for the project
advisor, municipal transport stakeholders, developers, testers, and deployment
operators. It provides a common basis for implementation review, acceptance
testing, and future maintenance.

### 1.2 Product scope

The system supports passengers requesting Bajaj rides or parcel deliveries,
drivers accepting and completing those services, and authorized administrators
operating the service. It is designed for Debre Markos and includes local
landmarks, ETB pricing, and English/Amharic interfaces.

The system includes:

- A Flutter passenger application.
- A Flutter driver application.
- A Next.js web administration console.
- A Django REST API and PostgreSQL data store.
- Firebase Authentication where configured, Realtime Database for live driver
  location/presence and compatibility profile data, Firebase Storage for
  driver files, and Firebase Cloud Messaging for push notifications.
- GIS landmark and road-network services, including fare estimates and a
  separate route-optimization endpoint.

SMS delivery, provider-verified mobile-money payments, external emergency
dispatch, weather-based pricing, carbon reporting, and corporate accounts are
not included in the current release scope.

### 1.3 Definitions and abbreviations

| Term | Meaning |
|---|---|
| Bajaj | Three-wheeled taxi used for passenger transport and local delivery |
| Passenger | A user who requests a ride or delivery |
| Driver | An approved operator who receives and completes trip requests |
| Administrator | An authorized staff user with one or more administrative permissions |
| Trip | A ride or delivery record with pickup, destination, fare, and lifecycle status |
| ETB | Ethiopian Birr |
| FCM | Firebase Cloud Messaging |
| GIS | Geographic information system |
| OTP | One-time passcode used to verify a delivery handover |
| RBAC | Role-based access control |
| RTDB | Firebase Realtime Database |
| SRS | Software Requirements Specification |

## 2. Overall Description

### 2.1 Product perspective

The product is a multi-client service backed by a central API. Mobile clients
provide passenger and driver workflows; the administration console provides
operational and safety management. Django and PostgreSQL are authoritative
for backend accounts and roles, trips, trip status, fares, payments recorded
by the application, rewards, and administrative records. Firebase Realtime
Database carries live driver location/presence and compatibility profile
data; it is not the system of record for trips or payments. Firebase identity,
storage, and push workflows depend on deployment configuration. These systems
are not assumed to synchronize every profile field.

### 2.2 User classes

| User class | Main responsibilities |
|---|---|
| Passenger | Register/sign in, manage profile and favorites, estimate fares, request and track trips, pay using an available method, communicate with the driver, submit ratings, and use safety or lost-item reporting |
| Driver | Register and submit documents, await approval, manage online status and location, accept eligible requests, progress trips, verify delivery handovers, view earnings and history, and report emergencies |
| Operations administrator | Monitor trips and fleet activity, review drivers, inspect operational reports and performance, and manage routing data where permitted |
| Financial administrator | Manage tariffs, promotional codes, and reward settings, and access authorized financial reports |
| Safety administrator | Review and resolve SOS and cancellation-review cases and triage lost-and-found reports |
| System administrator | Manage accounts and permissions, configure integrations, and operate the deployment |
| Delivery recipient | Receive a parcel and provide the delivery code to the assigned driver; does not require a system account |

Administrative responsibilities are enforced by backend permissions. A user
with the general administrator role is not automatically entitled to every
administrative action.

### 2.3 Operating environment

- Passenger and driver clients are Flutter mobile applications.
- The administration console is a Next.js web application.
- The API is implemented with Django and Django REST Framework.
- PostgreSQL is the configured persistent relational database.
- Firebase services are external runtime dependencies where enabled.
- Map display and tile access depend on the configured map provider and network.
- Server timestamps use timezone-aware storage; the configured application
  timezone is Africa/Addis_Ababa.

### 2.4 Constraints and assumptions

1. Users need internet access for account, booking, dispatch, payment
   confirmation, and server-synchronized trip operations. Locally available
   landmark data may support some browsing while offline; booking is not an
   offline transaction.
2. The driver must have location permission and a working location source to
   publish live coordinates.
3. FCM delivery requires correctly configured Firebase credentials and device
   tokens. Source code does not guarantee live notification delivery.
4. SMS and payment-provider integrations require provider selection, official
   API access, credentials, and any required commercial approval.
5. Drivers must pass administrative review before being allowed to provide
   service.
6. Tariff and reward values are configurable operational data and may change
   under authorized administration.
7. The initial service area and landmark catalogue are Debre Markos-focused;
   multi-city operation is not a current requirement.
8. No production availability target, service-level agreement, or data-retention
   period has been approved. These require stakeholder decisions before
   production acceptance.

## 3. System Features and Functional Requirements

Each requirement uses “shall” to state required product behavior. The status
column describes evidence in the current source, not independent production
acceptance.

### 3.1 Accounts, authentication, and driver approval

| ID | Requirement | Current source status |
|---|---|---|
| FR-001 | The system shall support passenger, driver, and administrator account roles. | Implemented |
| FR-002 | The system shall authenticate users through the configured application authentication flow and issue backend credentials for protected API operations. | Implemented; live identity-provider behavior depends on deployment configuration |
| FR-003 | The system shall allow users to view and update permitted profile details, including contact and emergency-contact information where supplied. | Implemented |
| FR-004 | The system shall allow a prospective driver to submit vehicle and identity details and upload required driver documents. | Implemented |
| FR-005 | The system shall keep a driver unavailable for trip service until the driver profile is approved; authorized staff shall be able to approve, reject, or suspend a driver. | Implemented |
| FR-006 | The system shall allow an approved driver to toggle online availability and update location; stale drivers shall be removed from active availability by the configured heartbeat/offline process. | Implemented; production scheduling and live synchronization require deployment verification |
| FR-007 | The system shall support authenticated account sign-out and token refresh where configured. | Implemented |

### 3.2 Landmarks, location, and routing

| ID | Requirement | Current source status |
|---|---|---|
| FR-008 | The system shall provide searchable Debre Markos landmarks in English and Amharic, with category and kebele filtering where available. | Implemented |
| FR-009 | The system shall allow a user to select pickup and destination points from the map or available landmarks and show their locations on a map. | Implemented |
| FR-010 | The system shall provide nearest-landmark lookup for supplied coordinates. | Implemented |
| FR-011 | The routing service shall calculate an estimated route, distance, duration, and fare using the available road network and shall use a documented fallback when a road-network path cannot be found. | Implemented |
| FR-012 | The system shall expose route optimization as a distinct service operation that can score route candidates using distance, estimated time, road characteristics, congestion assumptions, and a requested optimization goal. | Implemented as a separate endpoint; it is not the default trip-booking/fare-estimate route |
| FR-013 | Authorized routing administrators shall be able to inspect and maintain road-network data. | Implemented |

The route optimizer is deterministic and heuristic-based. It is not a
machine-learning model, does not use a paid AI provider, and does not promise
that candidates will differ when the underlying algorithms return the same
route.

### 3.3 Fare calculation, bidding, and booking

| ID | Requirement | Current source status |
|---|---|---|
| FR-014 | The system shall calculate ride and delivery fare estimates in ETB using the active tariff, including base fare, distance, duration, applicable road adjustment, peak multiplier, and minimum fare. | Implemented |
| FR-015 | The system shall show the passenger the estimated fare before confirming a request. | Implemented |
| FR-016 | The system shall validate a submitted bid against configured fare rules before accepting it. | Implemented |
| FR-017 | The system shall allow a passenger to request a passenger ride or a parcel delivery, recording pickup, destination, coordinates, and applicable service details. | Implemented |
| FR-018 | The system shall store the fare estimate at booking separately from the final fare and shall record an actual-route fare adjustment when calculated. | Implemented |
| FR-019 | If a material fare adjustment requires passenger confirmation, the system shall record acceptance or rejection and apply the corresponding fare outcome. | Implemented |
| FR-020 | The system shall allow eligible passengers to save, select, and remove favorite locations. | Implemented |
| FR-021 | The system shall allow an eligible passenger to request a ride for a future pickup time and make it available for dispatch according to the configured scheduled-trip window. | Implemented; dispatch timing requires deployment verification |

Fare values, multipliers, and allowed bid rules are operational settings and
must be displayed consistently to the passenger and driver. The configured
tariff in source currently has a 20 ETB standard base fare, 25 ETB delivery
base fare, 10 ETB per kilometer, 2 ETB per minute, 30 ETB minimum, and a 1.2
peak multiplier; administrators may change supported tariff fields.
Fare and wallet amounts are stored to two decimal places. The API currently
returns decimal amounts as JSON numbers for compatibility with existing
clients.

### 3.4 Dispatch, trip lifecycle, and carpooling

| ID | Requirement | Current source status |
|---|---|---|
| FR-022 | The system shall expose eligible unassigned requests to available approved drivers and prevent more than one driver from accepting the same request. | Implemented |
| FR-023 | The system shall allow the assigned driver to progress the trip through requested, accepted, arrived, started, and completed states, or to cancel where the lifecycle permits. | Implemented |
| FR-024 | The system shall show the passenger trip status and assigned driver details when a driver has been assigned. | Implemented |
| FR-025 | The system shall record cancellations, their actor and reason where supplied, and apply the configured cancellation controls and review workflow. | Implemented |
| FR-026 | The system shall allow a passenger to rate a completed trip and shall maintain driver rating/performance information. | Implemented |
| FR-027 | Carpooling shall be opt-in and limited to compatible passenger rides; delivery requests shall not be matched for carpooling. | Implemented |
| FR-028 | A carpool match shall require pickup points within 1 km, destination points within 1 km, and pickup times within 15 minutes. | Implemented |
| FR-029 | Both passengers shall explicitly accept a proposed match and the assigned driver shall accept the shared trip before it is confirmed. | Implemented |
| FR-030 | A carpool match shall support decline, expiry, cancellation, and completion handling, and shall synchronize assignment and trip progression for both passenger trip records. | Implemented |
| FR-031 | A carpool passenger shall pay their own full fare; no carpool discount is included in the initial rules. | Implemented |
| FR-032 | The system shall disclose partner identity/contact information only to the assigned driver when the match has been confirmed, and shall not disclose it to the other passenger. | Implemented |

### 3.5 Delivery and payment

| ID | Requirement | Current source status |
|---|---|---|
| FR-033 | A delivery request shall record package notes and recipient details required for handover. | Implemented |
| FR-034 | The system shall generate a four-digit delivery code and require successful code verification before a driver can complete delivery. | Implemented |
| FR-035 | The system shall record the selected payment method and payment status for a trip. | Implemented |
| FR-036 | The system shall clearly distinguish passenger-reported payment confirmation from provider-verified settlement. | Required behavior; provider settlement is not integrated |
| FR-037 | The system shall support cash, Telebirr, CBE Birr, and eligible internal wallet credits as recorded payment options. | Implemented as recorded/manual methods; external mobile-money transactions are not verified |
| FR-038 | The system shall not claim that a Telebirr or CBE Birr transfer was verified or settled unless an approved provider integration confirms it. | Implemented as a product constraint |

The system does not currently integrate an official payment gateway. A
passenger's in-app confirmation is not proof of an external transfer. Wallet
credits are internal application credits and are not equivalent to a payment
provider balance.

### 3.6 Messaging, notifications, and passenger programs

| ID | Requirement | Current source status |
|---|---|---|
| FR-039 | The passenger and assigned driver shall be able to exchange trip-related chat messages while the trip is eligible for chat. | Implemented |
| FR-040 | The system shall register device notification tokens and request push notifications for supported trip, chat, scheduled-trip, and safety events. | Implemented in source; live delivery is unverified |
| FR-041 | The system shall not represent SMS notifications as available until an SMS provider and credentials are configured. | Deferred |
| FR-042 | The system shall support referral codes and record referral wallet credits according to configured reward rules. | Implemented |
| FR-043 | The system shall support percentage promo codes with activation dates, expiry, redemption limits, passenger limits, trip-type eligibility, and a maximum discount. | Implemented; promotions default to inactive |
| FR-044 | The system shall support configurable passenger loyalty credits, including per-trip and monthly caps. | Implemented; loyalty defaults to inactive |
| FR-045 | The system shall support configurable driver weekly trip incentives subject to a weekly budget and per-driver award rules. | Implemented; incentives default to inactive |

### 3.7 Safety, lost property, and vehicle operations

| ID | Requirement | Current source status |
|---|---|---|
| FR-046 | A passenger or driver shall be able to trigger an SOS alert for an eligible trip with validated location coordinates. | Implemented |
| FR-047 | The system shall record the SOS event and notify the trip counterpart and authorized safety administrators through configured push channels. | Implemented in source; live delivery is unverified |
| FR-048 | Authorized safety staff shall be able to review and resolve an SOS case and record a resolution note. | Implemented |
| FR-049 | The SOS interface shall not claim that emergency services were contacted unless an actual emergency-service integration confirms it. | Required behavior |
| FR-050 | A trip participant shall be able to submit a lost-and-found report linked to the trip after the service. | Implemented |
| FR-051 | The system shall limit lost-item reporter contact details and case information to authorized parties and shall provide staff with a case status workflow. | Implemented |
| FR-052 | The system shall support driver maintenance and document-expiry reminders using the configured schedule and recorded dates. | Implemented; scheduled execution must be verified in deployment |

### 3.8 Administration, reporting, and audit

| ID | Requirement | Current source status |
|---|---|---|
| FR-053 | The administration console shall provide authorized views of operational trips, drivers, passengers, fleet activity, and system dashboards. | Implemented |
| FR-054 | The system shall enforce administrative capabilities at the backend using specific permissions for reports, operational data, driver fleet, financial settings, safety cases, audit logs, and routing data. | Implemented |
| FR-055 | Authorized staff shall be able to manage tariffs, driver approvals, promo codes, reward settings, and permitted routing data. | Implemented |
| FR-056 | Authorized staff shall be able to view driver performance measures derived from recorded trips, ratings, cancellations, and financial ledger values. | Implemented |
| FR-057 | Authorized staff shall be able to export trip, driver-earnings, and revenue reports in CSV format with supported filters. | Implemented |
| FR-058 | The system shall record important administrative and operational actions in an audit log and provide a permission-protected audit view. | Implemented |
| FR-059 | The system shall provide authorized staff with SOS, lost-and-found, and cancellation-review queues and case-resolution actions. | Implemented |
| FR-060 | The system shall provide an operational demand heat map using available trip/request data. | Implemented |
| FR-064 | The system shall estimate next-hour pickup demand per approximate map cell using the average of requests in the same weekday/hour from the previous four weeks. | Implemented in source; baseline forecast, pending CI and deployment validation |

FR-064 counts each persisted trip request, regardless of its later status, in
approximately 500 m coordinate cells. It averages only matching periods
since the first recorded trip, so unavailable pre-history is not treated as
zero demand. It is a seasonal-average baseline, not a trained machine-learning
forecast; sparse history can make the estimate unreliable.

Report revenue and earnings values are calculated from the application's
recorded fare, commission, wallet, and payment-status data. They are not a
substitute for bank, payment-provider, or municipal accounting settlement
records.

### 3.9 Localization

| ID | Requirement | Current source status |
|---|---|---|
| FR-061 | Passenger and driver interfaces shall provide a visible English/Amharic language choice and persist the user's selection where supported. | Implemented |
| FR-062 | The administration console shall provide an English/Amharic language switch for supported content. | Implemented |
| FR-063 | Fare, wallet, report, and trip displays shall use ETB consistently. | Implemented |

## 4. External Interface Requirements

### 4.1 User interfaces

1. The passenger application shall provide account/profile, map and landmark
   selection, fare estimate, trip request, live status, payment selection,
   history, rating, chat, safety, and applicable reward workflows.
2. The driver application shall provide registration/document submission,
   approval status, online availability, trip request details, trip-state
   controls, navigation/location display, delivery verification, earnings,
   history, chat, safety, and maintenance information.
3. The administration console shall provide permission-appropriate operational
   dashboards, driver review, trip/fleet views, reports, audit, routing,
   financial/reward settings, and safety case management.
4. User interfaces shall provide loading, empty, success, and actionable error
   states for network-dependent operations.

### 4.2 Software interfaces

| Interface | Purpose |
|---|---|
| Django REST API | Authentication exchange, profiles, trips, dispatch, fares, rewards, reports, audit, safety cases, and routing |
| PostgreSQL | Authoritative persistent records for backend users/roles, trips, fares, rewards, routing, and audit |
| Firebase Authentication | Optional application identity flow; the backend issues JWT credentials for protected APIs |
| Firebase Realtime Database | Live driver location/presence and compatibility profile data; not the source of truth for trip state or payments |
| Firebase Cloud Messaging | Best-effort application push notifications |
| Firebase Storage | Driver document or vehicle-image storage where configured |
| Map/tile provider | Map display, tile retrieval, and geospatial user interaction |

The API is versioned in its documentation as v1.0 and uses JSON request and
response bodies for REST operations. Authenticated requests use backend
credentials, including JWT bearer tokens where required. Public endpoints,
privileged endpoints, and user-owned resources shall have explicit access
policies.

### 4.3 Hardware interfaces

- Mobile devices shall provide display, touch input, network access, and GPS
  when location-aware features are used.
- Driver devices shall be able to receive notifications when notification
  permissions and Firebase configuration allow.
- No dedicated vehicle hardware is required by the current scope.

### 4.4 Communications interfaces

- Client-to-backend communication shall use HTTPS in production.
- Firebase communication shall use the configured Firebase SDKs and project
  security rules.
- Push delivery is asynchronous and is not a guaranteed substitute for
  in-app status refresh.
- No SMS transport is specified until a provider is selected.

## 5. Data Requirements

### 5.1 Core data entities

The system shall persist or manage the following logical entities:

- User and role; driver profile and approval state; driver documents.
- Driver current availability, location, heartbeat, earnings, and performance
  counters.
- Landmark, kebele/category, road junction, road segment, and road condition.
- Trip, payment method/status, fare estimate/final fare, route, and lifecycle
  history.
- Delivery recipient details, package notes, delivery code, and verification
  state.
- Carpool match, passenger consent, driver acceptance, and match lifecycle.
- Favorite location, rating, chat message, and cancellation record.
- Wallet transaction, referral, promo redemption, loyalty setting, and driver
  incentive award.
- Emergency alert, lost-and-found case, activity audit event, and notification
  token/log.

### 5.2 Data integrity and privacy

1. Each trip shall be associated with its passenger and, when assigned, its
   driver.
2. A trip shall follow only permitted lifecycle transitions.
3. Carpool matches shall relate two distinct ride trips and shall not reveal
   partner contact details to the other passenger.
4. Delivery codes, emergency locations, recipient contact data, identity
   documents, and lost-item reports shall be accessible only to parties with a
   legitimate role in the workflow.
5. Financial/reward adjustments shall be represented in the appropriate trip
   fields and ledger records so that balances and reports can be reconciled.
6. Audit events shall identify the actor when known, action, affected object,
   time, and relevant non-secret metadata.
7. Passwords, signing keys, Firebase service-account credentials, and payment
   credentials shall not be exposed in client-visible responses or committed
   to source control.
8. Collection, retention, deletion, and disclosure periods for personal data
   require approval by the responsible institution and are not specified by
   this source-derived baseline.

## 6. Business Rules

| ID | Rule |
|---|---|
| BR-001 | Fares are denominated in ETB and use the active tariff; the configured tariff enforces a minimum fare. |
| BR-002 | A bid must satisfy the backend's minimum, maximum-premium, and increment validation rules before it is accepted. |
| BR-003 | A driver must be approved and available to receive/accept eligible work. |
| BR-004 | Trip lifecycle transitions are sequential; a completed or cancelled trip cannot be restarted. |
| BR-005 | A parcel delivery cannot be completed until the recipient's delivery code is successfully verified. |
| BR-006 | In-app payment status records an application assertion unless a verified provider integration is added. |
| BR-007 | Carpool participation is voluntary, requires both passenger consents and driver acceptance, and does not discount either passenger's fare. |
| BR-008 | Promo codes are subject to active dates, expiry, total and per-passenger redemption caps, trip-type eligibility, and discount caps. |
| BR-009 | Loyalty and driver incentive programs remain inactive until authorized staff configure and enable them. |
| BR-010 | SOS is an application alert and staff workflow; it does not imply contact with police, ambulance, or other emergency services. |
| BR-011 | Insurance/protection fees shall not be charged or represented as insurance until coverage and provider terms are approved. |

## 7. Non-Functional Requirements

| ID | Requirement | Verification / current note |
|---|---|---|
| NFR-001 Security | Protected operations shall require authentication; authorization shall be enforced by the backend, not only hidden in the UI. | Verify role/permission matrix through API tests and deployment configuration |
| NFR-002 Security | Production traffic shall use HTTPS; secrets shall be provided through deployment configuration rather than source files. | Verify deployment and secret rotation |
| NFR-003 Privacy | Users shall only access their own account and trip information, except for explicitly authorized counterpart/admin workflows. | Verify endpoint-level object ownership and access tests |
| NFR-004 Integrity | Trip state, payment status, fare adjustments, rewards, and carpool consent shall be persisted consistently and protected from duplicate processing. | Verify transactional/idempotency cases |
| NFR-005 Localization | User-visible supported flows shall be available in English and Amharic; currency displays shall use ETB. | Verify localization completeness and device walkthrough |
| NFR-006 Usability | Passenger and driver workflows shall be operable on mobile touch screens, with clear status and recovery/error feedback. | Device acceptance testing required |
| NFR-007 Availability | The service shall clearly report when network-dependent operations cannot complete and shall not show false success. | Verify offline/timeout handling |
| NFR-008 Performance | Landmark search, route estimates, and active-trip refresh shall remain responsive under the deployment's expected load. | Numeric response-time and concurrency targets are TBD pending stakeholder agreement and load testing |
| NFR-009 Scalability | The backend and database shall support growth in users, trips, landmarks, and audit events without changing core workflows. | Capacity target and retention strategy are TBD |
| NFR-010 Maintainability | API schemas, migrations, role permissions, and operational settings shall be version-controlled and documented. | Review release and migration process |
| NFR-011 Observability | Operational failures and integration errors shall be visible to operators without logging credentials or unnecessary sensitive data. | Verify production logs and alerting |
| NFR-012 Compatibility | Mobile clients, admin web, backend API, database, and Firebase project configuration shall use compatible deployed versions. | Verify CI and release artifacts |

The source configures anonymous and authenticated API throttle rates of 100 and
300 requests per minute respectively, JWT access-token lifetime of two hours,
and refresh-token lifetime of seven days. These are configuration values, not
load-tested service-level guarantees.

## 8. Principal Use Cases

### UC-01: Request and complete a passenger ride

1. Passenger signs in and selects pickup and destination.
2. System shows an estimated route and fare.
3. Passenger optionally selects a scheduled pickup, promo code, or carpool
   opt-in when eligible.
4. Passenger confirms the request.
5. Eligible drivers receive/see the request; one driver accepts it.
6. Passenger follows driver and trip status; driver advances the lifecycle.
7. The trip completes, fare/payment status is recorded, and the passenger may
   rate the driver.

**Exceptions:** No eligible driver, invalid fare input, passenger cancellation,
driver cancellation, stale network connection, fare-adjustment rejection, or
carpool decline/expiry.

### UC-02: Request and complete a parcel delivery

1. Passenger selects delivery service and enters pickup, destination, package
   note, and recipient details.
2. System estimates the delivery fare and creates the request.
3. An eligible driver accepts and transports the parcel.
4. Recipient provides the delivery code.
5. Driver submits the code; the system verifies it and permits completion only
   on success.

**Exceptions:** Invalid/repeated code attempts, cancellation, or recipient
unavailability. SMS delivery of the code is not part of the current scope.

### UC-03: Propose and confirm a carpool

1. Two passengers independently opt in to eligible ride requests.
2. The system matches requests meeting pickup, destination, and time limits.
3. Each passenger reviews and accepts or declines the proposal.
4. Only after both accept does the shared request become available to a driver.
5. The driver accepts; both passenger trips are assigned and progress together.
6. Each passenger retains their own full fare and trip/payment record.

### UC-04: Review and onboard a driver

1. Driver submits registration and required documents.
2. System records the profile as awaiting review.
3. A staff member with fleet-management permission reviews the submission.
4. Staff approves, rejects with a reason, or suspends the driver.
5. Only an approved and online driver is eligible for dispatch.

### UC-05: Handle a safety alert

1. A trip participant triggers SOS with current coordinates.
2. System records the alert and sends configured best-effort notifications.
3. Authorized safety staff review the case and record resolution information.
4. The system retains the case/audit record.

**Boundary:** This flow does not contact emergency services.

### UC-06: Administer fares and review/export operations

1. Staff signs in and receives only the capabilities granted by backend
   permissions.
2. Authorized staff update tariff or reward settings, or review operational
   data.
3. Staff with report permission select supported filters and export CSV.
4. Sensitive administrative changes and exports create audit events.

## 9. Acceptance Criteria

The system is ready for stakeholder acceptance when the following are
demonstrated in a configured test or staging environment:

1. Passenger and driver authentication, profile access, and role restrictions
   work end to end.
2. A driver cannot receive trips before approval and cannot accept a trip that
   another driver has already accepted.
3. Passenger ride and delivery requests calculate and display a fare before
   submission; completed trips retain their fare and payment records.
4. Trip status changes follow the allowed sequence, including cancellation
   behavior.
5. A delivery cannot complete with an invalid or absent delivery code.
6. Carpool matching enforces the 1 km pickup and destination limits, the
   15-minute pickup-time limit, both passenger consents, driver acceptance,
   and full fare per passenger.
7. Passenger/driver trip and partner data is restricted to the correct
   participants; an unrelated user cannot retrieve it.
8. Promo, loyalty, referral, and incentive ledger updates do not duplicate
   under retries and honor their configured limits.
9. SOS, lost-and-found, reports, audit, and administration endpoints enforce
   their permission and participant rules.
10. English/Amharic switching is usable in both mobile apps and supported
    admin pages.
11. Firebase push delivery, scheduled jobs, map integration, and backend/mobile
    synchronization are verified with deployment credentials and test devices.
12. Any payment-provider or SMS claims remain disabled until their respective
    external integrations are approved and verified.

No local build, test suite, load test, or live-device verification is implied
by this document. Those checks must be recorded separately for the release
candidate.

## 10. Scope Boundaries and Deferred Work

| Capability | Scope decision |
|---|---|
| CSV exports for trips, earnings, and revenue | Included |
| Activity audit log | Included |
| Backend-enforced administrative permissions | Included |
| Driver performance analytics | Included |
| Scheduled rides | Included |
| Opt-in carpool matching | Included |
| Promo codes, passenger loyalty, and driver incentives | Included; default inactive pending configuration |
| Emergency SOS handling | Included; no emergency-service dispatch |
| Trip-linked lost and found | Included |
| Separate heuristic route-optimization API | Included; not default booking fare routing |
| Push notifications | Source integration included; production delivery must be verified |
| SMS notifications | Deferred until provider and credentials are selected |
| Provider-verified Telebirr/CBE Birr or card payment | Deferred until official merchant access and credentials are available |
| Insurance/protection fee | Disabled until insurer approval and coverage terms are available |
| Weather-based pricing | Excluded |
| Carbon-footprint tracking | Excluded |
| Corporate accounts | Future work |
| Multi-city rollout | Future work |

## 11. Traceability and Source References

This SRS was prepared against the current project source and the following
supporting documents. Older implementation guides may describe superseded
behavior; where they conflict with source or the status table, the requirement
and limitations in this SRS take precedence pending stakeholder approval.

- [Implementation progress](./IMPLEMENTATION_PROGRESS.md) — feature status and
  verification caveats.
- [SRS vs. implementation comparison](./SRS_VS_IMPLEMENTATION_COMPARISON.md) —
  historical comparison with the original project report; its completion
  percentages and gap analysis are not current acceptance evidence.
- Backend API routing is defined in `backend/config/urls.py`,
  `backend/trips/urls.py`, `backend/users/urls.py`, and
  `backend/gis_routing/urls.py`.
- Core persistent entities are defined in `backend/users/models.py`,
  `backend/trips/models.py`, and `backend/gis_routing/models.py`.

## 12. Items Requiring Advisor/Stakeholder Approval

Before treating this draft as a baselined contract, confirm:

1. The official service area, operating hours, and whether multi-city support is
   excluded for the project defense.
2. Fare values, peak periods, road adjustments, bid limits, commission rate,
   cancellation policy, and who may change each value.
3. Numerical performance, availability, concurrency, and recovery targets.
4. Personal-data retention, deletion, disclosure, and incident-response rules.
5. Driver document requirements and the authorized approval/rejection roles.
6. The responsible workflow for SOS response and lost-and-found resolution.
7. Promo, loyalty, and incentive budgets and the authority to activate them.
8. Whether SMS or payment-provider integrations are authorized for a later
   release, and the selected providers.
