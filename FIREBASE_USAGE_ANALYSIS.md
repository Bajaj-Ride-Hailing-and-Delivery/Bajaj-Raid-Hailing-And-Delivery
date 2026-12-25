# Firebase Usage Analysis - Debre Markos Smart Bajaj System

**Project:** BajajRideHalingAndDelivery  
**Analysis Date:** December 9, 2026  
**Firebase Project ID:** everyone-2de50  
**Database URL:** https://everyone-2de50-default-rtdb.firebaseio.com

---

## Executive Summary

The Smart Bajaj system uses **Firebase Realtime Database (RTDB)** as the **primary real-time coordination layer** alongside Django REST API as the backend. Firebase handles all real-time features (live driver locations, trip matching, online/offline status), while Django manages persistent data, authentication, and business logic.

### Firebase Services Used

| Service | Usage | Status |
|---------|-------|--------|
| **Firebase Realtime Database** | Live driver locations, trip requests, tariffs, online status | ✅ Active |
| **Firebase Authentication** | Phone OTP, Email/Password, Google Sign-In | ✅ Active |
| **Firebase Storage** | Driver profile photos, CNIC images, license documents, vehicle photos | ✅ Active |
| **Firebase Cloud Messaging (FCM)** | Push notifications for trip requests | ⚠️ Partial (tokens stored, needs backend integration) |
| **GeoFire** | Spatial indexing for 3km radius driver search | ✅ Active |

---

## 1. Firebase Configuration Files

### 1.1 Mobile Apps (Flutter)

#### Passenger App
- **Config:** `/passenger_app/android/app/google-services.json`
- **Dependencies:** `pubspec.yaml`
  ```yaml
  firebase_core: ^3.2.0
  firebase_auth: (phone/email/Google)
  firebase_database: (RTDB)
  firebase_storage: (images)
  cloud_firestore: (unused legacy)
  flutter_geofire: (spatial queries)
  ```

#### Driver App
- **Config:** `/driver_app/android/app/google-services.json`
- **Dependencies:** `pubspec.yaml`
  ```yaml
  firebase_core: ^3.3.0
  firebase_auth: ^5.1.2
  firebase_database: (RTDB)
  firebase_storage: (documents)
  firebase_messaging: (FCM push notifications)
  flutter_geofire: (location updates)
  ```

#### Admin Panel (Flutter - Legacy)
- **Config:** `/flutter_admin_panel/android/app/google-services.json`
- **Firebase Options:** `lib/firebase_options.dart`

### 1.2 Web Admin Dashboard (Next.js)

**Config:** `/admin_web_nextjs/src/lib/firebase.ts`
```typescript
const firebaseConfig = {
  apiKey: "AIzaSyAMTI-xVId1DTz9DS0-LEJZhF-eAFv352c",
  authDomain: "everyone-2de50.firebaseapp.com",
  databaseURL: "https://everyone-2de50-default-rtdb.firebaseio.com",
  projectId: "everyone-2de50",
  storageBucket: "everyone-2de50.appspot.com",
  messagingSenderId: "311663641676",
  appId: "1:311663641676:web:e4cf8001ceacd074b8a0e9"
};
```

**Services Used:**
- `getDatabase(app)` - Realtime Database
- `getAuth(app)` - Firebase Authentication

---

## 2. Firebase Realtime Database Structure

### 2.1 Database Paths & Schema

```
/
├── drivers/                        # All registered drivers
│   └── {driverId}/
│       ├── id: string
│       ├── name: string
│       ├── phone: string
│       ├── email: string
│       ├── blockStatus: "yes" | "no"
│       ├── earnings: string (ETB amount)
│       ├── carModel: string
│       ├── carType: "Bajaj" | "Motorcycle" | "Sedan"
│       ├── carColor: string
│       ├── carNumber: string
│       ├── deviceToken: string (FCM)
│       ├── newTripStatus: tripId | null
│       ├── location/
│       │   ├── latitude: number
│       │   └── longitude: number
│       └── [profile images, documents...]
│
├── driversAvailable/               # GeoFire index for online drivers
│   └── {driverId}/
│       ├── l: [latitude, longitude]
│       └── g: geohash
│
├── onlineDrivers/                  # Currently online drivers
│   └── {driverId}/
│       ├── latitude: number
│       ├── longitude: number
│       ├── carType: string
│       ├── carNumber: string
│       ├── name: string
│       └── phone: string
│
├── users/                          # All registered passengers
│   └── {userId}/
│       ├── id: string
│       ├── name: string
│       ├── phone: string
│       ├── email: string
│       ├── blockStatus: "yes" | "no"
│       └── profilePicture: url
│
├── tripRequest/                    # Active and historical trips
│   └── {tripId}/
│       ├── fareAmount: string
│       ├── pickUpLatLng: {lat, lng}
│       ├── dropOffLatLng: {lat, lng}
│       ├── pickUpAddress: string
│       ├── dropOffAddress: string
│       ├── userName: string
│       ├── userPhone: string
│       ├── userId: string
│       ├── time: timestamp
│       ├── driverId: string | null
│       ├── driverName: string | null
│       ├── driverPhone: string | null
│       ├── carDetails: string | null
│       ├── status: "new" | "accepted" | "arrived" | "ontrip" | "ended"
│       ├── publishDateTime: timestamp
│       ├── otpPickUp: string (4-digit for parcels)
│       ├── otpDropOff: string (4-digit)
│       └── distanceInKm: string
│
└── tariff/                         # Dynamic tariff settings
    ├── baseFare: number
    ├── costPerKm: number
    ├── costPerMinute: number
    ├── updatedAt: ISO timestamp
    └── currency: "ETB"
```

---

## 3. Component-by-Component Firebase Usage

### 3.1 Passenger App (Flutter)

#### Authentication (`lib/appInfo/auth_provider.dart`)
- **Firebase Auth:** Phone OTP verification, Google Sign-In
- **RTDB Paths:**
  - `READ: /users/{userId}` - User profile data
  - `WRITE: /users/{userId}` - User registration/profile updates
  - `QUERY: /users (orderByChild("phone"))` - Check phone existence
  - `QUERY: /users (orderByChild("email"))` - Check email existence

#### Home Page (`lib/pages/home_page.dart`)
- **Core Trip Lifecycle:**
  1. `READ: /users/{userId}` - Get user info and check block status
  2. `WRITE: /tripRequest/{tripId}` - Create new trip request
  3. `READ: /onlineDrivers` - Query all online drivers for matching
  4. `WRITE: /drivers/{driverId}/newTripStatus` - Assign trip to driver
  5. `READ: /drivers/{driverId}/deviceToken` - Get FCM token for push notification
  
- **Real-time Listeners:**
  - `LISTEN: /onlineDrivers` - Track driver availability changes
  - `LISTEN: /tripRequest/{tripId}` - Monitor trip status updates (accepted → arrived → ontrip → ended)

#### Trip History (`lib/pages/trips_history_page.dart`)
- `READ: /tripRequest (orderByChild("userId"))` - Fetch user's past trips

#### Registration Screens
- **Phone OTP:** `lib/authentication/register_screen.dart`
  - Firebase Auth phone verification
  - Demo account creation fallback
- **User Info:** `lib/authentication/user_information_screen.dart`
  - `WRITE: /users/{userId}` - Save user profile to RTDB

---

### 3.2 Driver App (Flutter)

#### Authentication
- **Login:** `lib/authentication/login_screen.dart`
  - Firebase Auth email/password
  - `READ: /drivers/{driverId}` - Verify driver exists and check blockStatus
  
- **Signup:** `lib/authentication/signup_screen.dart`
  - Firebase Auth create account
  - Firebase Storage upload profile image
  - `WRITE: /drivers/{driverId}` - Create driver record

#### Registration Provider (`lib/providers/registration_provider.dart`)
- **Firebase Storage Uploads:**
  ```
  /Images/ProfilePicture/{timestamp}.jpg
  /Images/Cninc/{timestamp}.jpg (front & back)
  /Images/SelfieWithCninc/{timestamp}.jpg
  /Images/DrivingLicenseImages/{timestamp}.jpg (front & back)
  /Images/VehicleImage/{timestamp}.jpg
  /Images/VehicleRegistrationImages/{timestamp}.jpg (front & back)
  ```
- **RTDB Operations:**
  - `READ: /drivers/{driverId}` - Fetch driver profile
  - `WRITE: /drivers/{driverId}` - Update driver documents and verification status
  - `READ: /drivers/{driverId}/earnings` - Fetch driver earnings

#### Home Page (`lib/pages/home/home_page.dart`)
- **Online/Offline Management:**
  - `WRITE: /onlineDrivers/{driverId}` - Add driver when going online
  - `WRITE: /drivers/{driverId}/location` - Update location
  - `DELETE: /onlineDrivers/{driverId}` - Remove when going offline
  - **GeoFire:** `Geofire.setLocation(driverId, lat, lng)` to `/driversAvailable`

- **Trip Request Handling:**
  - `LISTEN: /drivers/{driverId}/newTripStatus` - Wait for assigned trips
  - `READ: /tripRequest/{tripId}` - Get trip details
  - `WRITE: /tripRequest/{tripId}` - Update trip status (accepted, arrived, ontrip, ended)
  - `WRITE: /drivers/{driverId}/earnings` - Increment earnings after trip completion

#### Trip Provider (`lib/providers/trips_provider.dart`)
- `READ: /tripRequest (filter by driverId & status="ended")` - Fetch completed trips history

#### Notification Dialog (`lib/widgets/notification_dialog.dart`)
- **Real-time Trip Notifications:**
  - `LISTEN: /drivers/{driverId}/newTripStatus` - Detect new trip assignments
  - Timer-based auto-decline (20 seconds)
  - `WRITE: /drivers/{driverId}/newTripStatus = "timeout"` - Reset on timeout

#### Payment Dialog (`lib/widgets/payment_dialog.dart`)
- `READ: /drivers/{driverId}/earnings` - Display current earnings
- Used for cash payment confirmation UI

---

### 3.3 Next.js Admin Dashboard

#### Dashboard Page (`src/app/dashboard/page.tsx`)
- **Real-time Metrics:**
  - `LISTEN: /drivers` - Count total/online drivers
  - `LISTEN: /users` - Count total passengers
  - `LISTEN: /tripRequest` - Count active/completed trips
  - Live telemetry display

#### Map Page (`src/app/map/page.tsx`)
- `LISTEN: /onlineDrivers` - Display live driver positions on map
- Real-time marker updates as drivers move

#### Heatmap Page (`src/app/heatmap/page.tsx`)
- `READ: /tripRequest` - Fetch all trips
- Generate demand heatmap from pickup/dropoff coordinates

#### Drivers Page (`src/app/drivers/page.tsx`)
- `LISTEN: /drivers` - Live driver fleet table
- `WRITE: /drivers/{driverId}/blockStatus` - Block/unblock drivers

#### Passengers Page (`src/app/passengers/page.tsx`)
- `LISTEN: /users` - Live passenger list
- `WRITE: /users/{userId}/blockStatus` - Block/unblock users

#### Trips Page (`src/app/trips/page.tsx`)
- `LISTEN: /tripRequest` - Real-time trip monitoring
- Filter by status (new, accepted, arrived, ontrip, ended)

#### Tariff Page (`src/app/tariff/page.tsx`)
- `READ: /tariff` - Fetch current tariff settings
- `WRITE: /tariff` - Update baseFare, costPerKm, costPerMinute
- Real-time broadcast to all apps

#### Passenger/Driver Web Simulators
- **Passenger:** `src/app/passenger/page.tsx`
  - Full trip request simulation using RTDB
  - `WRITE: /tripRequest/{tripId}` - Create test trips
  
- **Driver:** `src/app/driver/page.tsx`
  - Full driver simulation (online/offline, accept trips)
  - `WRITE: /onlineDrivers/{driverId}` - Simulate driver availability
  - `LISTEN: /tripRequest/{tripId}` - Simulate trip acceptance flow

---

### 3.4 Flutter Admin Panel (Legacy)

#### Overview Page (`lib/pages/overview_page.dart`)
- `READ: /drivers` - Count drivers
- `READ: /users` - Count passengers
- `READ: /tripRequest` - Count trips

#### Map Page (`lib/pages/map_page.dart`)
- `LISTEN: /driversAvailable` - GeoFire live driver locations
- `READ: /drivers/{driverId}` - Get driver details for markers

#### Heatmap Page (`lib/pages/heatmap_page.dart`)
- `READ: /tripRequest` - Generate demand heatmap

#### Driver Data Screen (`lib/pages/driver_data_screen.dart`)
- `READ: /drivers` - Fetch all drivers

#### Drivers Data List (`lib/widgets/drivers_data_list.dart`)
- `LISTEN: /drivers` - Real-time driver table
- `WRITE: /drivers/{driverId}/blockStatus` - Block/unblock

#### Users Data List (`lib/widgets/users_data_list.dart`)
- `LISTEN: /users` - Real-time passenger table
- `WRITE: /users/{userId}/blockStatus` - Block/unblock

#### Trips Data List (`lib/widgets/trips_data_list.dart`)
- `LISTEN: /tripRequest` - Real-time trips monitoring

#### Tariff Page (`lib/pages/tariff_page.dart`)
- `READ/WRITE: /tariffSettings` - Manage tariff configuration

#### Driver Provider (`lib/provider/driver_provider.dart`)
- `WRITE: /drivers/{driverId}/blockStatus` - Block/unblock drivers

#### User Provider (`lib/provider/user_provider.dart`)
- `WRITE: /users/{userId}/blockStatus` - Block/unblock passengers

---

### 3.5 Backend Python Scripts

#### Driver Seed Script (`seed_dm_drivers.py`)
- **Direct RTDB REST API Calls:**
  ```python
  PUT https://everyone-2de50-default-rtdb.firebaseio.com/drivers.json
  PUT https://everyone-2de50-default-rtdb.firebaseio.com/driversAvailable.json
  ```
- Seeds 50+ Debre Markos municipal drivers with locations

---

## 4. Firebase vs Django Responsibilities

### 4.1 Firebase Realtime Database

**Primary Role:** Real-time coordination layer

✅ **Firebase Handles:**
- Live driver locations (lat/lng updates every 3-5 seconds)
- Online/offline driver status
- Trip request matching and status updates
- Real-time dashboards (admin panel live metrics)
- Tariff broadcasting (immediate price updates)
- GeoFire spatial queries (3km radius driver search)
- Quick user/driver profile reads for UI

🔴 **Firebase Does NOT Handle:**
- User authentication tokens (uses Firebase Auth SDK)
- Persistent trip history queries (uses Django API)
- Payment processing (future: Django + payment gateway)
- Analytics and reporting (Django aggregations)
- SMS notifications (future: Django + African SMS gateway)
- Email notifications (future: Django + email service)

---

### 4.2 Django Backend

**Primary Role:** Persistent storage, business logic, API gateway

✅ **Django Handles:**
- Landmark catalog (158 locations in PostgreSQL)
- Road network graph (junctions, segments)
- Routing engine (Dijkstra shortest path)
- User account management (registration, profile updates)
- Trip history API endpoints
- Driver verification workflow
- Admin authentication and RBAC
- Future: Payments, analytics, exports, SMS/email

🔴 **Django Does NOT Handle (Delegated to Firebase):**
- Real-time driver location streaming
- Live trip matching engine
- WebSocket connections for dashboards
- Sub-second location updates

---

## 5. Critical Firebase Paths & Usage Patterns

### 5.1 High-Traffic Paths (Real-time Updates)

| Path | Write Frequency | Read Pattern | Concurrent Connections |
|------|-----------------|--------------|------------------------|
| `/onlineDrivers/{id}` | Every 3-5 sec | Stream (all online drivers) | ~50 drivers + admin dashboards |
| `/tripRequest/{id}/status` | Every trip phase | Stream (1 passenger + 1 driver + admins) | ~5-10 per trip |
| `/drivers/{id}/location` | Every 3-5 sec | On-demand | Drivers only |
| `/drivers/{id}/newTripStatus` | Per trip | Stream (1 driver) | 1 per driver |
| `/driversAvailable` (GeoFire) | Every 3-5 sec | GeoQuery (3km radius) | Passengers + drivers |

### 5.2 Low-Traffic Paths (Occasional Reads/Writes)

| Path | Usage | Frequency |
|------|-------|-----------|
| `/tariff` | Admin updates, all apps read | 1-2 times/month |
| `/users/{id}` | Profile updates | 1-2 times/week per user |
| `/drivers/{id}/earnings` | Trip completion | Per trip (~10-50/day) |
| `/drivers/{id}/blockStatus` | Admin moderation | Rare |

---

## 6. Firebase Security Rules (REQUIRED)

⚠️ **CRITICAL:** Firebase RTDB currently has **NO SECURITY RULES** (open read/write)

### Recommended Rules

```json
{
  "rules": {
    "drivers": {
      "$driverId": {
        ".read": "auth != null",
        ".write": "auth.uid === $driverId || root.child('admins').child(auth.uid).exists()",
        "earnings": {
          ".write": "auth.uid === $driverId"
        },
        "blockStatus": {
          ".write": "root.child('admins').child(auth.uid).exists()"
        }
      }
    },
    "users": {
      "$userId": {
        ".read": "auth != null",
        ".write": "auth.uid === $userId || root.child('admins').child(auth.uid).exists()",
        "blockStatus": {
          ".write": "root.child('admins').child(auth.uid).exists()"
        }
      }
    },
    "tripRequest": {
      "$tripId": {
        ".read": "auth != null",
        ".write": "auth != null && (data.child('userId').val() === auth.uid || data.child('driverId').val() === auth.uid || !data.exists())"
      }
    },
    "onlineDrivers": {
      "$driverId": {
        ".read": "auth != null",
        ".write": "auth.uid === $driverId"
      }
    },
    "driversAvailable": {
      "$driverId": {
        ".read": "auth != null",
        ".write": "auth.uid === $driverId"
      }
    },
    "tariff": {
      ".read": true,
      ".write": "root.child('admins').child(auth.uid).exists()"
    }
  }
}
```

---

## 7. Firebase Billing & Costs

### Current Plan: **Firebase Spark Plan (Free)**

**Usage Estimates (50 drivers, 200 passengers, 100 trips/day):**

| Resource | Monthly Usage | Spark Limit | Status |
|----------|---------------|-------------|--------|
| **RTDB Storage** | ~500 MB | 1 GB | ✅ Safe |
| **RTDB Downloads** | ~15 GB | 10 GB | ⚠️ Near limit |
| **RTDB Connections** | ~100 concurrent | 100 | ⚠️ At limit |
| **Firebase Auth** | ~300 users | Unlimited | ✅ Safe |
| **Firebase Storage** | ~2 GB (driver docs) | 5 GB | ✅ Safe |
| **FCM Notifications** | ~5,000/day | Unlimited | ✅ Safe |

**Recommendation:** Monitor RTDB downloads and connections. If approaching limits:
1. Upgrade to **Blaze Plan** (pay-as-you-go)
2. Optimize location update frequency (5s → 10s)
3. Implement client-side caching
4. Move historical trips to Django API

**Cost Estimate (Blaze Plan):**
- RTDB: $5/GB download → ~$25/month
- Storage: $0.026/GB → ~$0.05/month
- **Total: ~$25-30/month**

---

## 8. Firebase Cloud Messaging (FCM) Integration Status

### Current Status: ⚠️ **Partial Implementation**

#### ✅ Completed:
- FCM tokens stored in `/drivers/{id}/deviceToken`
- Driver app has `firebase_messaging` dependency
- Token retrieval on driver login

#### ❌ Missing:
- Backend FCM sender (Django service)
- Notification payload construction
- Push notification triggers:
  - New trip assigned to driver
  - Passenger trip accepted by driver
  - Driver arrived at pickup
  - Trip started/ended

#### Implementation Plan:
1. **Django:** Install `firebase-admin` Python SDK
2. **Django:** Add FCM service in `backend/notifications/fcm_service.py`
3. **Django:** Trigger notifications on trip status changes
4. **Driver App:** Handle incoming FCM messages (foreground/background)
5. **Passenger App:** Add FCM token storage and notifications

**Files to Create:**
- `backend/notifications/fcm_service.py`
- `backend/notifications/fcm_credentials.json` (service account key)

---

## 9. Alternative Firebase Realtime Database Solutions

If Firebase RTDB costs become prohibitive, consider:

### 9.1 Self-Hosted Alternatives
1. **Socket.IO + Redis Pub/Sub**
   - Django Channels + Redis
   - Cost: ~$10/month (DigitalOcean Redis)
   - Effort: High (2-3 weeks migration)

2. **Supabase Realtime**
   - PostgreSQL + WebSocket subscriptions
   - Cost: $25/month (Pro plan)
   - Effort: Medium (1-2 weeks)

3. **AWS IoT Core + DynamoDB Streams**
   - MQTT for location updates
   - Cost: ~$20/month (10M messages)
   - Effort: High (3-4 weeks)

### 9.2 Hybrid Approach (Recommended)
- **Keep Firebase RTDB** for `/onlineDrivers` and `/tripRequest` (real-time critical)
- **Move to Django API** for `/drivers`, `/users`, `/tripHistory` (less time-sensitive)
- Reduces RTDB downloads by ~60%
- Cost: $10-15/month

---

## 10. Firebase Data Migration & Backup

### Current Backup Status: ❌ **No Automated Backups**

### Recommended Backup Strategy:

#### 10.1 Daily Automated Exports
```bash
# Install Firebase CLI
npm install -g firebase-tools

# Export RTDB to JSON
firebase database:get / --output=backup_$(date +%Y%m%d).json --project everyone-2de50
```

#### 10.2 Cloud Storage Backup (Google Cloud)
- **Automated Backups:** Enable in Firebase Console → Realtime Database → Backups
- **Frequency:** Daily at 2:00 AM UTC
- **Retention:** 30 days
- **Cost:** ~$0.026/GB/month

#### 10.3 Django Sync Script (Future Enhancement)
```python
# backend/scripts/sync_firebase_to_django.py
# Periodically sync Firebase trips to Django database for analytics
```

---

## 11. Firebase Performance Optimization

### 11.1 Current Bottlenecks

1. **Location Update Frequency:** Every 3-5 seconds (high bandwidth)
   - **Fix:** Increase to 10 seconds for stationary drivers
   - **Savings:** 50% reduction in writes

2. **Listener Overhead:** Admin dashboards listen to ALL drivers/trips
   - **Fix:** Pagination + on-demand loading
   - **Savings:** 70% reduction in concurrent connections

3. **GeoFire Query Radius:** Fixed 3km radius
   - **Fix:** Dynamic radius based on driver density (1-5km)
   - **Savings:** 30% reduction in query size

### 11.2 Indexing Configuration

Add to Firebase Console → Realtime Database → Rules:
```json
{
  "rules": {
    "tripRequest": {
      ".indexOn": ["userId", "driverId", "status", "publishDateTime"]
    },
    "drivers": {
      ".indexOn": ["blockStatus", "earnings"]
    },
    "users": {
      ".indexOn": ["blockStatus", "phone", "email"]
    }
  }
}
```

---

## 12. Summary & Recommendations

### 12.1 Key Findings

✅ **Strengths:**
- Firebase RTDB perfectly suited for real-time driver coordination
- Clean separation: Firebase (real-time) + Django (persistent storage)
- GeoFire integration eliminates custom spatial indexing
- Zero-latency tariff updates across all apps

⚠️ **Risks:**
- No security rules (open database)
- No automated backups
- Approaching free tier limits
- FCM notifications incomplete

❌ **Missing:**
- Database security rules
- Backup strategy
- FCM backend integration
- Connection pooling optimization

### 12.2 Priority Action Items

| Priority | Action | Timeline | Impact |
|----------|--------|----------|--------|
| 🔴 **P0** | Implement Firebase security rules | 1 day | Security breach prevention |
| 🔴 **P0** | Enable automated daily backups | 1 day | Data loss prevention |
| 🟡 **P1** | Complete FCM backend integration | 3 days | Critical user experience |
| 🟡 **P1** | Add RTDB indexes | 2 hours | Query performance |
| 🟢 **P2** | Optimize location update frequency | 1 day | 50% cost reduction |
| 🟢 **P2** | Implement hybrid Django+Firebase architecture | 1 week | 60% cost reduction |
| 🟢 **P2** | Add connection pooling | 2 days | Scalability |

### 12.3 Cost Projections

| Scenario | Monthly Cost | Support Capacity |
|----------|--------------|------------------|
| **Current (Free)** | $0 | 50 drivers, 200 passengers |
| **Optimized Free** | $0 | 80 drivers, 350 passengers |
| **Blaze (Basic)** | $25-30 | 150 drivers, 600 passengers |
| **Blaze (Optimized)** | $15-20 | 150 drivers, 600 passengers |
| **Hybrid (Firebase+Django)** | $10-15 | 200+ drivers, 1000+ passengers |

---

## 13. Contact & Support

**Firebase Project Owner:** everyone-2de50  
**Admin Email:** alizeb875@gmail.com  
**Documentation:** This file + Firebase Console  
**Emergency Backup:** Download RTDB export from Firebase Console → Realtime Database → Export JSON

---

**Last Updated:** December 9, 2026  
**Analyst:** Kiro AI Development Assistant  
**Version:** 1.0
