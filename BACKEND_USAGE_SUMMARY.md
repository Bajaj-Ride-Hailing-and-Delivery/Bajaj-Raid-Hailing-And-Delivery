# Backend Usage Summary - Smart Bajaj System
## Firebase vs Django+PostgreSQL

**Project:** BajajRideHalingAndDelivery  
**Last Updated:** December 9, 2026

---

## 🔥 FIREBASE REALTIME DATABASE

### What Firebase Handles: **Real-Time Features (Live Updates)**

#### 1. Driver Locations
- Updates every 3-5 seconds as drivers move
- Shows drivers on live map
- Path: `/onlineDrivers/{driverId}`

#### 2. Trip Matching
- Passenger creates trip → Driver sees it instantly
- Real-time trip status notifications
- Path: `/tripRequest/{tripId}`

#### 3. Trip Status Updates
- Driver accepts → Passenger notified immediately
- Driver arrived → Passenger sees notification
- Trip started/completed → Both sides updated
- Status: `new` → `accepted` → `arrived` → `ontrip` → `ended`

#### 4. Online Drivers
- Shows which drivers are available right now
- Online/offline presence detection
- Path: `/onlineDrivers/{driverId}`

#### 5. GeoFire Search
- Find drivers within 3km radius
- Spatial indexing for fast queries
- Path: `/driversAvailable/{driverId}`

#### 6. Admin Dashboard Live Monitoring
- See all online drivers in real-time
- Fleet telemetry updates
- Monitors all 6 Firebase paths

#### 7. Tariff Broadcasting
- Admin updates prices → All apps receive instantly
- Path: `/tariff`

---

### Firebase Database Structure

```json
{
  "drivers": {
    "driver123": {
      "id": "driver123",
      "name": "Abebe Kebede",
      "phone": "+251911234567",
      "earnings": "450.00",
      "deviceToken": "fcm-token-xyz",
      "blockStatus": "no"
    }
  },
  
  "onlineDrivers": {
    "driver123": {
      "latitude": 10.3357,
      "longitude": 37.7285,
      "carType": "Bajaj RE",
      "carNumber": "AA-3-12890",
      "name": "Abebe Kebede"
    }
  },
  
  "driversAvailable": {
    "driver123": {
      "l": [10.3357, 37.7285],
      "g": "s65f3ge8h"
    }
  },
  
  "users": {
    "user456": {
      "id": "user456",
      "name": "Almaz Tesfaye",
      "phone": "+251922345678",
      "email": "almaz@example.com",
      "blockStatus": "no"
    }
  },
  
  "tripRequest": {
    "trip789": {
      "fareAmount": "45.00",
      "pickUpAddress": "Piassa",
      "dropOffAddress": "Bole",
      "pickUpLatLng": {"lat": 10.3357, "lng": 37.7285},
      "dropOffLatLng": {"lat": 10.3450, "lng": 37.7400},
      "userName": "Almaz Tesfaye",
      "userId": "user456",
      "driverId": "driver123",
      "status": "accepted",
      "time": "2026-12-09T14:30:00Z"
    }
  },
  
  "tariff": {
    "baseFare": 20.0,
    "costPerKm": 10.0,
    "costPerMinute": 2.0,
    "currency": "ETB"
  }
}
```

---

### Why Firebase for These Features?

✅ Sub-second latency (<1 second updates)  
✅ Real-time synchronization across all apps  
✅ Built-in GeoFire for spatial queries  
✅ No polling required (WebSocket-like)  
✅ Offline support with local caching  
✅ 60+ concurrent connections for dashboards  

---

## 🐘 DJANGO + POSTGRESQL

### What Django Handles: **Permanent Storage & Complex Logic**

#### 1. Landmark Catalog (158 Locations)
- Search landmarks by name (English & Amharic)
- Filter by Kebele sector
- Find nearest landmark to GPS coordinates
- API: `/api/gis/landmarks/?search=piassa`

#### 2. GIS Routing Engine
- Dijkstra shortest path algorithm
- Road network with 50+ junctions, 100+ segments
- Road conditions (Good, Damaged, Rough, Poor)
- Road surfaces (Asphalt, Cobblestone, Gravel)
- API: `/api/gis/estimate-fare/`

#### 3. User Account Management
- Register users (passenger, driver, admin)
- Login with JWT token authentication
- Profile management
- Role-based access control
- APIs: `/api/auth/register/`, `/api/auth/login/`

#### 4. Trip History
- All past trips stored permanently
- Search by date, driver, passenger, status
- Paginated results
- SQL JOINs for complex queries
- API: `/api/trips/history/`

#### 5. Driver Earnings & Wallet
- Track driver wallet balance
- Calculate 10% municipal commission
- Financial transaction history
- Daily/weekly earnings reports
- API: `/api/trips/earnings/`

#### 6. Admin Dashboard Features
- KPI overview (total trips, revenue, drivers)
- Demand heatmap by Kebele
- Driver approval workflow
- Suspend/block users
- Trip logs with search
- APIs: `/api/trips/admin/kpi-overview/`, `/api/trips/admin/trip-logs/`

#### 7. Rating System
- Passenger rates driver (1-5 stars)
- Written reviews
- Average rating calculation
- API: `/api/trips/{id}/rate/`

#### 8. Emergency SOS Alerts
- Panic button logs
- GPS coordinates of emergency
- Active alert monitoring
- API: `/api/trips/{id}/sos/`, `/api/trips/admin/sos-alerts/`

#### 9. Document Verification
- Driver uploads: License, Kebele ID, Vehicle photos
- Admin approval workflow (Pending → Approved/Rejected)
- Document storage with metadata
- API: `/api/auth/driver/documents/upload/`

#### 10. Delivery OTP Verification
- 4-digit PIN for parcel handshake
- Cryptographically secure generation
- Brute force protection
- API: `/api/trips/{id}/verify-otp/`

#### 11. Trip Receipts
- Generate ETB receipt with breakdown
- Fare calculation with road condition surcharge
- Downloadable JSON format
- API: `/api/trips/{id}/receipt/`

---

### Django Database Models (11 Tables)

```
users_user                → Passengers, Drivers, Admins
users_driverprofile       → Driver profiles, wallet, ratings
users_driverdocument      → Uploaded documents (license, ID)
gis_routing_landmark      → 158 Debre Markos locations
gis_routing_junction      → Road intersections
gis_routing_roadsegment   → Road network with conditions
gis_routing_roadclass     → Road types (Primary, Secondary)
trips_trip                → All trip records
trips_tripstatelog        → Audit trail (state transitions)
trips_emergencyalert      → SOS panic button logs
trips_rating              → Passenger reviews
trips_tariff              → Pricing configuration
trips_cancellationlog     → Trip cancellation reasons
```

---

### Why Django for These Features?

✅ Complex SQL queries (JOINs, GROUP BY, aggregations)  
✅ ACID transactions for financial data  
✅ Full-text search with indexes  
✅ Graph algorithms (Dijkstra routing)  
✅ Role-based access control (Admin, Driver, Passenger)  
✅ File upload handling  
✅ Immutable audit logs  
✅ RESTful API with OpenAPI documentation  

---

## 🤝 FEATURES USING BOTH BACKENDS

### Trip Request Lifecycle (Hybrid Approach)

```
STEP 1: Passenger Creates Trip
  ├─ Firebase RTDB:
  │   └─ Write /tripRequest/{id} with status="new"
  │      Purpose: Real-time driver notification
  │
  └─ Django API:
      └─ POST /api/trips/request/
         Purpose: Create permanent record in PostgreSQL

STEP 2: Driver Accepts Trip
  ├─ Firebase RTDB:
  │   └─ Update /tripRequest/{id}/status = "accepted"
  │      Purpose: Instant passenger notification
  │
  └─ Django API:
      └─ POST /api/trips/{id}/accept/
         Purpose: Audit log in trips_tripstatelog

STEP 3: Driver Arrives at Pickup
  ├─ Firebase RTDB:
  │   └─ Update status = "arrived"
  │
  └─ Django API:
      └─ POST /api/trips/{id}/status/ (status=arrived)

STEP 4: Trip Started
  ├─ Firebase RTDB:
  │   └─ Update status = "ontrip"
  │
  └─ Django API:
      └─ POST /api/trips/{id}/status/ (status=started)

STEP 5: Trip Completed
  ├─ Firebase RTDB:
  │   └─ Update status = "ended"
  │
  └─ Django API:
      └─ POST /api/trips/{id}/status/ (status=completed)
         ├─ Calculate 10% commission
         ├─ Update driver wallet
         ├─ Create receipt
         └─ Log final state

STEP 6: Passenger Rates Driver
  └─ Django API ONLY:
      └─ POST /api/trips/{id}/rate/
         ├─ Save to trips_rating
         └─ Update driver average_rating
```

---

## 📊 QUICK COMPARISON TABLE

| Feature | Firebase | Django | Why Split? |
|---------|----------|--------|------------|
| **Live driver locations** | ✅ **Primary** (every 3-5s) | ❌ Not used | Real-time tracking needs <1s updates |
| **Trip matching** | ✅ Real-time status | ✅ Permanent record | Instant notifications + audit trail |
| **Landmark search** | ❌ Not supported | ✅ **Primary** (158 locations) | Complex search requires SQL indexes |
| **Route calculation** | ❌ Not supported | ✅ **Primary** (Dijkstra) | Graph algorithms need computation |
| **Trip history** | ⚠️ Current trips only | ✅ **All history** | SQL pagination & filtering |
| **Driver wallet** | ⚠️ Display cache | ✅ **Source of truth** | Financial ACID transactions |
| **Admin reports** | ❌ Not supported | ✅ **Primary** | SQL aggregations (SUM, AVG, COUNT) |
| **Ratings** | ❌ Not used | ✅ **Primary** | Persistent reviews with queries |
| **SOS alerts** | ❌ Not used | ✅ **Primary** | Critical safety logs |
| **Tariff updates** | ✅ Broadcast | ✅ Version history | Real-time sync + audit trail |

---

## 🎯 ONE-SENTENCE SUMMARY

**Firebase = Real-time (locations, notifications, live updates)**  
**Django = Everything else (search, routing, history, money, admin, security)**

---

## 📱 WHICH APPS USE WHAT?

### Passenger App (Flutter)
- **Firebase:** Create trip, listen for driver acceptance, view live driver location
- **Django:** Search landmarks, calculate fare, view trip history, rate driver

### Driver App (Flutter)
- **Firebase:** Update location every 3-5s, listen for trip assignments, update trip status
- **Django:** Register, upload documents, view earnings, verify delivery OTP

### Admin Dashboard (Next.js)
- **Firebase:** Monitor all online drivers, view live trips, update tariff
- **Django:** View KPIs, approve drivers, search trip logs, manage users

---

## 💾 DATA FLOW EXAMPLE

### Example: Driver Completes a Ride

```
1. Driver clicks "Complete Trip" button

2. Driver App sends to Firebase:
   PUT /tripRequest/{tripId}
   { status: "ended" }
   
   → Passenger app receives notification instantly ✅

3. Driver App calls Django API:
   POST /api/trips/{tripId}/status/
   { status: "completed" }
   
   Django Backend:
   ├─ Validates trip belongs to this driver
   ├─ Calculates: Fare = 45 ETB
   ├─ Calculates: Commission = 4.5 ETB (10%)
   ├─ Updates: driver.wallet_balance_etb += 40.5 ETB
   ├─ Creates: TripStateLog (audit trail)
   └─ Returns: Receipt JSON
   
   → Driver sees updated wallet balance ✅

4. Passenger App calls Django API:
   POST /api/trips/{tripId}/rate/
   { score: 5, comment: "Great driver!" }
   
   Django Backend:
   ├─ Saves to trips_rating table
   ├─ Recalculates driver.average_rating
   └─ Returns: Success
   
   → Driver rating updated ✅
```

---

## 🔑 DECISION RULES

### Use Firebase When:
✅ Need updates faster than 1 second  
✅ Multiple users need to see same data live  
✅ Data is temporary (current status)  
✅ Broadcasting to all apps (tariff updates)  

### Use Django When:
✅ Need to search or filter data  
✅ Need calculations (routing, fares, commission)  
✅ Data must be permanent (history, receipts)  
✅ Need admin controls and permissions  
✅ Working with money (wallet, payments)  

### Use BOTH When:
✅ Trips (real-time matching + permanent records)  
✅ Driver profiles (live cache + verified source)  
✅ Tariff (instant broadcast + version history)  

---

## 💰 COST BREAKDOWN

### Current Usage (50 drivers, 200 passengers)
- **Firebase:** $0 (Free tier, but at 100% capacity ⚠️)
- **Django + PostgreSQL:** $14/month
- **Total:** $14/month

### Projected (100 drivers, 500 passengers)
- **Firebase:** $25/month (Blaze plan)
- **Django + PostgreSQL:** $45/month
- **Total:** $70/month

**What Each Handles:**
- Firebase: ~1 million location updates/month
- Django: ~500K API calls/month
- PostgreSQL: 10K trip records, 158 landmarks, 100 drivers

---

## ⚠️ IMPORTANT NOTES

### Data Consistency
- **Driver earnings:** Django is the source of truth, Firebase shows cached value
- **Trip status:** Updated in both (Firebase for real-time, Django for audit)
- **User profiles:** Django is the source of truth, Firebase shows cached data

### Security Issues
- ⚠️ Firebase RTDB currently has **NO SECURITY RULES** (open to public)
- ✅ Django API has proper authentication & role-based permissions
- 🔴 **URGENT:** Implement Firebase security rules to prevent data breach

### Backup Status
- ✅ Django/PostgreSQL: Automated daily backups on Render.com
- ❌ Firebase: No automated backups configured (manual export needed)

---

## 🚀 CONCLUSION

This project uses a **hybrid architecture** where:
- **Firebase handles real-time coordination** (live tracking, instant notifications)
- **Django handles business logic** (routing, money, admin, security)

Both backends are essential and work together to create a complete ride-hailing system.

**Cost:** ~$70/month at scale (100 drivers, 500 passengers)  
**Performance:** <1 second for real-time updates, <500ms for API calls  
**Scalability:** Supports 100+ drivers, 1000+ passengers  

---

**For detailed technical analysis, see:**
- `FIREBASE_USAGE_ANALYSIS.md` (13 sections, Firebase deep-dive)
- `FIREBASE_VS_DJANGO_BACKEND_COMPARISON.md` (12 sections, full comparison)

**Last Updated:** December 9, 2026
