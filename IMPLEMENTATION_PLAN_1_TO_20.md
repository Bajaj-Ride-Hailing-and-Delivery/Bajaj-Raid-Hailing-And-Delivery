# Implementation Plan: 20 Planned Features
## BajajRideHalingAndDelivery

**Created:** December 26, 2024  
**Current implementation status:** See [IMPLEMENTATION_PROGRESS.md](./IMPLEMENTATION_PROGRESS.md); the original percentage is not verified.
**Target:** Complete and verify the agreed feature set
**Estimated Total Time:** 15-18 working days  

This file preserves the original implementation requirements. Its per-feature
implementation notes are not a current completion report; use the progress
document as the source of truth.

---

## Implementation Priority Matrix

### 🔴 **P0: CRITICAL (Must Do Immediately)** - 7 days

#### **STEP 1: Firebase Security Rules** ⏱️ 1 day
**Status:** ⚠️ Rules and emulator tests are authored; CI dependencies are locked and the workflow provisions Node 24/JDK 25. GitHub CI and production deployment remain unverified.
**Risk:** 🔴 CRITICAL - Production Firebase rules have not been verified/deployed.
**Files to Create/Edit:**
- `firebase/database.rules.json` (NEW)
- Deploy rules via Firebase Console

**What to Implement:**
- Authentication-based read/write rules
- User can only read their own data
- Drivers can only update their own profile
- Trips readable by passenger and assigned driver only
- Admin full access

**Success Criteria:**
- ✅ Unauthenticated users cannot read/write
- ✅ Users can only access their own trips
- ✅ Drivers cannot modify other driver's data

---

#### **STEP 2: Time-Based Fare Component** ⏱️ 1 day
**Status:** ✅ Implemented in Django fare calculation and routing.
**Risk:** 🟡 HIGH - Drivers lose money on slow trips  
**Files to Edit:**
- `backend/trips/models.py` - Add `per_minute_rate_etb` to Tariff model
- `backend/trips/models.py` - Update `calculate_fare()` method
- `backend/trips/migrations/` - Create migration
- `backend/gis_routing/routing_engine.py` - Pass duration to calculate_fare()

**Current Formula:**
```python
fare = base_fare + (distance_km × per_km_rate) + road_condition_surcharge + surge
```

**New Formula:**
```python
fare = base_fare + (distance_km × per_km_rate) + (duration_minutes × per_minute_rate) + road_condition_surcharge + surge
```

**Success Criteria:**
- ✅ Tariff model has `per_minute_rate_etb` field (default: 2.0 ETB/min)
- ✅ calculate_fare() accepts `duration_minutes` parameter
- ✅ Longer trips (same distance) cost more
- ✅ Migration applied successfully

---

#### **STEP 3: FCM Server-Side Integration** ⏱️ 3 days
**Status:** ⚠️ Django sender and trip notifications exist; live FCM delivery is unverified without deployment credentials.
**Risk:** 🟡 HIGH - Drivers miss trip notifications  
**Files to Edit:**
- `backend/requirements.txt` - Add `firebase-admin`
- `backend/notifications/fcm_service.py` (NEW)
- `backend/notifications/views.py` - Create send_notification endpoint
- `backend/trips/views.py` - Trigger notifications on trip events
- `backend/users/views.py` - Trigger notifications on driver assignment

**What to Implement:**
- Firebase Admin SDK initialization
- `send_to_device()` function
- `send_to_topic()` function for broadcasts
- Notification on: trip request, driver accepted, driver arrived, trip started, trip completed
- Error handling and retry logic

**Success Criteria:**
- ✅ Drivers receive real-time notifications on new trips
- ✅ Passengers notified when driver accepts/arrives
- ✅ Notifications work even when app is in background
- ✅ Failed notifications logged

---

#### **STEP 4: Payment Method Selection (Cash/Telebirr/CBE Birr)** ⏱️ 1 day
**Status:** ⚠️ Cash, Telebirr, and CBE Birr selection/confirmation are implemented; provider settlement needs official merchant API docs/access, which are not yet available.
**Risk:** 🟡 MEDIUM - Cannot track digital payments  
**Files to Edit:**
- `backend/trips/models.py` - Add PAYMENT_METHODS choices
- `backend/trips/serializers.py` - Add payment_method to request serializer
- `backend/trips/views.py` - Accept payment_method in trip creation
- `passenger_app/lib/models/trip_request.dart` - Add payment method field
- `passenger_app/lib/screens/fare_estimate_screen.dart` - Add payment method selector UI
- `driver_app/lib/screens/trip_details_screen.dart` - Display payment method

**Payment Methods:**
- Cash (ETB)
- Telebirr
- CBE Birr
- Wallet

**Success Criteria:**
- ✅ Passenger can select payment method before booking
- ✅ Driver sees payment method on trip card
- ✅ Payment method saved in trip record
- ✅ Reports can filter by payment method

---

### 🟡 **P1: HIGH PRIORITY** - 3 days

#### **STEP 5: Bid Validation in Django Backend** ⏱️ 2 days
**Status:** ✅ Django bid validation is implemented and tested.
**Risk:** 🟡 MEDIUM - Passengers can manipulate prices  
**Files to Edit:**
- `backend/trips/models.py` - Add `validate_bid()` method to Tariff
- `backend/trips/views.py` - Add bid validation endpoint
- `backend/trips/serializers.py` - Add bid validation serializer

**Validation Rules:**
- Bid must be ≥ min_fare_etb (30 ETB)
- Bid must be ≤ calculated_fare × 1.5 (max 50% above estimate)
- Bid must be in 5 ETB increments

**Success Criteria:**
- ✅ POST /api/trips/validate-bid/ endpoint works
- ✅ Invalid bids rejected with clear error message
- ✅ Valid bids accepted

---

#### **STEP 6: Driver Offline Detection & Auto-Availability Toggle** ⏱️ 1 day
**Status:** ✅ Heartbeat/offline detection is implemented; production cron behavior still needs verification.
**Risk:** 🟢 LOW - Passengers see offline drivers  
**Files to Edit:**
- `driver_app/lib/services/location_service.dart` - Add heartbeat
- `backend/users/models.py` - Add `last_seen_at` field to DriverProfile
- `backend/users/views.py` - Create heartbeat endpoint
- `backend/users/tasks.py` (NEW) - Celery task to mark drivers offline after 5 minutes

**What to Implement:**
- Driver app sends heartbeat every 60 seconds
- Backend updates `last_seen_at` timestamp
- Celery task runs every 5 minutes, marks drivers offline if `last_seen_at > 5 minutes ago`
- Driver auto-goes online when app reopens

**Success Criteria:**
- ✅ Drivers automatically marked offline after 5 minutes of inactivity
- ✅ Drivers excluded from trip matching when offline
- ✅ Driver status synced to Firebase RTDB

---

### 🟢 **P2: MEDIUM PRIORITY** - 5 days

#### **STEP 7: Trip Cancellation Penalties & Warnings** ⏱️ 1 day
**Status:** ✅ One-hour block at 3 cancellations in 24 hours; admin review at 5 in 7 days.
**Files to Edit:**
- `backend/trips/models.py` - Add cancellation counter to Trip
- `backend/users/models.py` - Add `cancellation_count` to User & DriverProfile
- `backend/trips/views.py` - Increment counter on cancellation
- `backend/trips/views.py` - Return warning message if count > 3

**Penalty System:**
- 1-2 cancellations: Warning message
- 3+ cancellations in 24h: Account temporarily blocked (1 hour)
- 5+ cancellations in 7 days: Manual admin review required

---

#### **STEP 8: Real-Time Trip Fare Update Based on Actual Route** ⏱️ 1 day
**Status:** ✅ Driver GPS measurement, backend recalculation, and passenger accept/reject flow are connected.
**Files to Edit:**
- `backend/trips/views.py` - Add recalculate_fare endpoint
- `driver_app/lib/services/navigation_service.dart` - Track actual distance/time
- `backend/trips/models.py` - Add `actual_distance_km` and `actual_duration_minutes` fields

**What to Implement:**
- Driver app tracks actual GPS distance during trip
- On trip completion, recalculate fare using actual distance/time
- If actual > estimated by >15%, show passenger the difference
- Passenger confirms the adjusted fare

---

#### **STEP 9: Driver Earnings Dashboard Enhancement** ⏱️ 1 day
**Status:** ✅ Django enhanced-earnings endpoint is connected to the driver screen.
**Files to Edit:**
- `backend/users/views.py` - Create earnings statistics endpoint
- `driver_app/lib/screens/earnings_screen.dart` - Enhanced UI

**New Features:**
- Daily/Weekly/Monthly earnings breakdown
- Trip count by payment method (cash vs telebirr)
- Average trip fare
- Peak hour earnings (surge pricing impact)
- Road condition bonus total

---

#### **STEP 10: Admin Dashboard - Driver Approval Workflow** ⏱️ 1 day
**Status:** ✅ Django approval API and admin review UI exist.
**Files to Edit:**
- `backend/users/models.py` - Add `approval_status` field (pending/approved/rejected)
- `backend/users/views.py` - Create approval endpoints
- `admin_dashboard/lib/screens/driver_approval_screen.dart` (NEW)

**Workflow:**
- New driver registration → status = 'pending'
- Admin reviews license, vehicle docs, insurance
- Admin clicks Approve/Reject with reason
- Driver notified via FCM

---

#### **STEP 11: Passenger Trip History with Filters** ⏱️ 1 day
**Status:** ✅ Django filters and passenger filter UI are connected.
**Files to Edit:**
- `backend/trips/views.py` - Add filter parameters to trip list endpoint
- `passenger_app/lib/screens/trip_history_screen.dart` - Add filter UI

**Filters:**
- Date range
- Trip type (ride/delivery)
- Payment method
- Status (completed/cancelled)
- Driver rating

---

### 🟢 **P3: LOW PRIORITY (Nice to Have)** - 3-5 days

#### **STEP 12: Scheduled Rides (Book for Later)** ⏱️ 2 days
**Status:** ✅ Booking and 15-minute dispatch window work; approved online drivers within 10 km receive a non-actionable heads-up 15–30 minutes before pickup. Live FCM delivery remains unverified.
**Files to Create:**
- `backend/trips/models.py` - Add `scheduled_for` datetime field
- `backend/trips/tasks.py` - Celery task to dispatch scheduled rides
- `passenger_app/lib/screens/schedule_ride_screen.dart` (NEW)

**Features:**
- Passenger selects date & time (up to 7 days ahead)
- System dispatches trip 15 minutes before scheduled time
- Driver notified 30 minutes in advance

---

#### **STEP 13: Favorite Locations/Routes** ⏱️ 1 day
**Status:** ✅ Passenger save/select/delete UI uses Django APIs.
**Files to Create:**
- `backend/users/models.py` - Create FavoriteLocation model
- `passenger_app/lib/screens/favorite_locations_screen.dart` (NEW)

**Features:**
- Save frequent locations (Home, Work, School)
- One-tap booking to saved locations
- Nickname support ("Mom's House", "Office")

---

#### **STEP 14: Driver Heat Map (Demand Visualization)** ⏱️ 1 day
**Status:** ✅ Admin heat-map UI and Django demand endpoint exist.
**Files to Edit:**
- `admin_dashboard/lib/screens/analytics_screen.dart` - Add heat map
- Use existing trip pickup/dropoff coordinates
- Show demand density by area

---

#### **STEP 15: Multi-Language Support (Amharic UI)** ⏱️ 2 days
**Status:** ⚠️ Passenger and driver apps have a persistent English/Amharic language selector and translated core strings, but most screens remain hard-coded and admin localization is incomplete.
**Files to Edit:**
- `passenger_app/lib/l10n/` - Add Amharic translations
- `driver_app/lib/l10n/` - Add Amharic translations
- `admin_dashboard/lib/l10n/` - Add Amharic translations

**Translations:**
- All UI strings → Amharic
- Keep landmark names bilingual (already done)
- Settings page language selector

---

#### **STEP 16: In-App Chat Between Driver & Passenger** ⏱️ 3 days
**Status:** ⚠️ Django-backed passenger/driver chat and quick replies exist; history is deleted on completion. Server push alerts the other participant and opens chat when tapped; live FCM delivery remains unverified.
**Files to Create:**
- `backend/chat/models.py` (NEW) - ChatMessage model
- `backend/chat/views.py` (NEW) - Chat API
- Firebase RTDB: `/chats/{tripId}/messages`
- `passenger_app/lib/screens/chat_screen.dart` (NEW)
- `driver_app/lib/screens/chat_screen.dart` (NEW)

**Features:**
- Real-time messaging via Firebase RTDB
- Quick replies ("I'm here", "5 minutes away")
- Message history saved in Django
- Auto-delete after trip completion

---

#### **STEP 17: Referral System** ⏱️ 2 days
**Status:** ✅ Both users receive a 10 ETB ledger-backed wallet credit; credits automatically reduce future trip fares and are reconciled on cancellation or fare adjustment.
**Files to Create:**
- `backend/users/models.py` - Add `referral_code` field
- `backend/referrals/models.py` (NEW) - Referral model
- `passenger_app/lib/screens/referral_screen.dart` (NEW)

**Features:**
- Each user gets unique referral code
- New user enters code at signup → both get 10 ETB wallet credit
- Track referral statistics

---

#### **STEP 18: Trip Insurance/Protection Fee (Optional)** ⏱️ 1 day
**Status:** ⏸️ Deferred until the user approves an insurer and coverage terms. Booking API rejects opt-in so the existing model fee cannot be charged as insurance.
**Files to Edit:**
- `backend/trips/models.py` - Add `insurance_opted` boolean
- `backend/trips/models.py` - Add +5 ETB to fare if opted in

**Features:**
- Checkbox at booking: "Add trip protection (5 ETB)"
- Covers lost items, accident medical expenses

---

#### **STEP 19: Driver Vehicle Maintenance Reminders** ⏱️ 1 day
**Status:** ✅ Driver date tracker and scheduled reminders exist, including a one-time 90-day oil-change reminder. Live FCM delivery is unverified.
**Files to Create:**
- `backend/users/models.py` - Add maintenance fields to DriverProfile
- `driver_app/lib/screens/maintenance_tracker_screen.dart` (NEW)

**Track:**
- Last oil change date
- Vehicle inspection expiry
- Insurance renewal date
- Remind driver 7 days before expiry

---

#### **STEP 20: A* Algorithm Comparison (Research Feature)** ⏱️ 2 days
**Status:** ✅ A* router and comparison endpoint/tests exist.
**Files to Create:**
- `backend/gis_routing/a_star_router.py` (NEW)
- Add performance comparison tests

**Purpose:**
- Academic comparison (SRS mentions A*)
- Benchmark against Dijkstra
- Document results

---

## Summary Table

| Step | Feature | Priority | Effort | Files | Status |
|------|---------|----------|--------|-------|--------|
| 1 | Firebase Security Rules | 🔴 P0 | 1 day | 1 | ⚠️ CI/deployment unverified |
| 2 | Time-Based Fare | 🔴 P0 | 1 day | 3 | ✅ |
| 3 | FCM Server-Side | 🔴 P0 | 3 days | 4 | ⚠️ Live delivery unverified |
| 4 | Payment Method Selection | 🔴 P0 | 1 day | 6 | ⚠️ UI/recording; provider docs/access needed for settlement |
| 5 | Bid Validation | 🟡 P1 | 2 days | 3 | ✅ |
| 6 | Offline Detection | 🟡 P1 | 1 day | 4 | ✅ Production cron unverified |
| 7 | Cancellation Penalties | 🟢 P2 | 1 day | 3 | ✅ |
| 8 | Real-Time Fare Update | 🟢 P2 | 1 day | 3 | ✅ |
| 9 | Earnings Dashboard | 🟢 P2 | 1 day | 2 | ✅ |
| 10 | Driver Approval | 🟢 P2 | 1 day | 3 | ✅ |
| 11 | Trip History Filters | 🟢 P2 | 1 day | 2 | ✅ |
| 12 | Scheduled Rides | 🟢 P3 | 2 days | 3 | ✅ 10 km heads-up; live FCM unverified |
| 13 | Favorite Locations | 🟢 P3 | 1 day | 2 | ✅ |
| 14 | Driver Heat Map | 🟢 P3 | 1 day | 1 | ✅ |
| 15 | Amharic UI | 🟢 P3 | 2 days | 3 | ⚠️ Partial translations |
| 16 | In-App Chat | 🟢 P3 | 3 days | 4 | ✅ Server push path; live FCM unverified |
| 17 | Referral System | 🟢 P3 | 2 days | 3 | ✅ Spendable wallet credits |
| 18 | Trip Insurance | 🟢 P3 | 1 day | 2 | ⏸️ User deferred pending approved terms |
| 19 | Maintenance Reminders | 🟢 P3 | 1 day | 2 | ✅ Live FCM unverified |
| 20 | A* Algorithm | 🟢 P3 | 2 days | 2 | ✅ |

**Total Estimated Time:** 15-18 working days (3-4 weeks)

---

## Implementation Strategy

### Week 1: Critical Features (P0)
- Day 1: Firebase Security Rules
- Day 2: Time-Based Fare Component
- Day 3-5: FCM Server-Side Integration
- Day 6: Payment Method Selection
- Day 7: Testing & Bug Fixes

### Week 2: High Priority Features (P1) + Medium Priority (P2)
- Day 8-9: Bid Validation
- Day 10: Offline Detection
- Day 11: Cancellation Penalties
- Day 12: Real-Time Fare Update
- Day 13: Earnings Dashboard
- Day 14: Testing

### Week 3: Medium Priority (P2) + Low Priority (P3)
- Day 15: Driver Approval Workflow
- Day 16: Trip History Filters
- Day 17-18: Scheduled Rides
- Day 19: Favorite Locations
- Day 20: Driver Heat Map
- Day 21: Testing

### Week 4: Low Priority Features (P3)
- Day 22-23: Amharic UI Translations
- Day 24-26: In-App Chat
- Day 27-28: Referral System
- Day 29: Trip Insurance + Maintenance Reminders
- Day 30: A* Algorithm Research

---

## Success Metrics

**When all remaining decisions, external checks, and feature gaps are resolved:**
- ✅ **100% SRS Compliance**
- ✅ **Grade A+ System**
- ✅ **Zero critical security vulnerabilities**
- ✅ **Production-ready for Debre Markos deployment**
- ✅ **Full feature parity with RIDE/Feres apps**
- ✅ **Regional Ethiopian payment support (Telebirr/CBE Birr)**

---

Do not treat this plan as proof of production readiness. CI, Firebase emulator
tests, deployment credentials, provider settlement, and real-phone workflows
remain separate verification steps; no release push has been made.
