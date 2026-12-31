# Smart Bajaj - Deployment and Completion Guide

> **Current API:** `https://bajaj-raid-hailing-and-delivery.onrender.com`. Earlier Render logs showed the web service live and migrations applied, but that alone does not verify Firebase rules, persistent storage, cron jobs, admin security, or mobile flows.
>
> The current workspace has uncommitted backend stabilization changes and has
> not passed CI. Do not deploy these changes or apply their migrations to the
> live database until CI passes, a backup is verified, and the migration is
> reviewed and applied to staging first.

## Required before inviting real users

1. Deploy only a reviewed, CI-verified release to the existing Render service. Do not create another service or sync a Blueprint until you confirm whether its database and Cron jobs already exist.
2. Confirm the existing service's `DATABASE_URL` points to persistent PostgreSQL with backups. The checked-in Blueprint currently defines a free, temporary database.
   Keep `DATABASE_SSL_REQUIRE=true` for hosted PostgreSQL. Django checks persistent database connections before reuse so a dropped SSL connection is discarded and re-opened instead of failing an API request.
3. Confirm the build log reports **158 landmarks seeded**. The backend dataset is now packaged at `backend/gis_routing/data/debre_markos_landmarks.json`; the seeder no longer depends on the old parent folder or creates demo accounts.
4. Set `DJANGO_ADMIN_USERNAME`, `DJANGO_ADMIN_EMAIL`, and a strong `DJANGO_ADMIN_PASSWORD` in the Render web service environment. In the Render Shell, run:

   ```bash
   python manage.py create_admin --reset-existing-password
   python manage.py retire_demo_accounts --keep-username YOUR_ADMIN_USERNAME
   ```

   Replace `YOUR_ADMIN_USERNAME` with the configured username. Remove the temporary password environment variable after success. Do not use the old demo passwords.
5. Keep the Firebase Secret File named `firebase-service-account.json` and `FIREBASE_SERVICE_ACCOUNT_KEY=/etc/secrets/firebase-service-account.json` on the web service. The rules in `firebase/database.rules.json` are written for the current `/users`, `/drivers`, and `/onlineDrivers` client paths, but have not yet passed the Firebase Rules Emulator workflow. **Do not deploy them to production until that workflow passes and the mobile path behavior has been checked.** Never commit the service-account JSON.
6. After shipping app versions without the public demo-login buttons, remove any demo-only Firebase Authentication users created by older app versions.
7. Confirm the driver-offline, scheduled-trip, and maintenance-reminder Cron jobs exist and run in Render. The Blueprint's Cron services use paid compute; review costs before creating them. Maintenance reminders also require the Firebase Secret File.
8. Set `DJANGO_ALLOWED_HOSTS` to the actual Render hostname and any custom API domains, keep `DJANGO_DEBUG=False`, and set `CORS_ALLOWED_ORIGINS` to exact HTTPS dashboard origins.
9. Only then test login, trips, driver location, FCM, and scheduled jobs with staging accounts and physical Android devices or a cloud build. Do not run Flutter builds or emulators on the low-RAM computer.

The existing Render service was configured manually in logs shared on Dec 26, 2026; its Python version and build command differed from the checked-in Blueprint. Review the live settings before syncing a Blueprint, which could create duplicate resources and paid Cron jobs.

## ✅ What's Ready

### Backend (Django REST API)
- Backend models and endpoints for the documented features are present.
- Render logs previously showed migrations applied and the service live.
- Portable landmark seeding and demo-account handling have been corrected in source; these changes still need to be deployed and confirmed in Render logs.

### Flutter Apps
- Passenger and driver apps are present and have Django API service methods.
- Complete feature flows have not yet been verified on devices; localization files alone do not confirm full Amharic UI coverage.

---

## 📋 Deployment Checklist

### 1️⃣ Update the existing Render backend

The API is already live. Deploy to the existing service rather than creating a
duplicate. Before changing settings, confirm its database, hostname, build
command, and whether its Cron jobs already exist. `backend/render.yaml` is a
template that declares a temporary free database and paid Cron services; do not
sync it blindly into a live account.

#### A. Create Database (Choose one):

**Option A: Neon.tech (Recommended)**
1. Go to https://neon.tech
2. Sign up / Log in
3. Create project: "smart-bajaj-db"
4. Copy connection string:
   ```
   postgresql://user:password@ep-xxx.aws.neon.tech:5432/smart_bajaj_db?sslmode=require
   ```

**Option B: Render PostgreSQL**
1. Render Dashboard → New + → PostgreSQL
2. Name: `bajaj-db`, Region: Oregon; choose a persistent plan for production
3. Copy Internal Database URL

#### B. Confirm the correct code is on GitHub

The dedicated Bajaj Git repository is inside the Bajaj project folder. Push the
project from that repository; do not push from its parent folder, which contains
the older project and unrelated files.

#### C. Deploy on Render.com

1. Open the existing Bajaj service in the Render Dashboard.
2. Verify the repository is `Bajaj-Ride-Hailing-and-Delivery/Bajaj-Raid-Hailing-And-Delivery`, branch `main`.
3. Keep **Root Directory** as `backend`; use **Build Command** `./build.sh` and **Start Command** `gunicorn config.wsgi:application`.

4. **Confirm Environment Variables:**
   ```
   DJANGO_SECRET_KEY=<configured secret>
   DJANGO_DEBUG=False
   DJANGO_ALLOWED_HOSTS=bajaj-raid-hailing-and-delivery.onrender.com
   CORS_ALLOWED_ORIGINS=https://your-admin-dashboard-domain
   DATABASE_URL=<persistent_database_url>
   PYTHON_VERSION=3.12.0
   WEB_CONCURRENCY=2
   ```
   Upload `firebase-service-account.json` as a Secret File for the web service and
   maintenance-reminder Cron job; set its path with
   `FIREBASE_SERVICE_ACCOUNT_KEY=/etc/secrets/firebase-service-account.json`.

5. Save and deploy. The existing backend URL is `https://bajaj-raid-hailing-and-delivery.onrender.com`.

#### D. Test Backend API

```bash
# Health check
curl https://bajaj-raid-hailing-and-delivery.onrender.com/

# Test registration
curl -X POST https://bajaj-raid-hailing-and-delivery.onrender.com/api/auth/register/ \
  -H "Content-Type: application/json" \
  -d '{"username":"testdriver","phone_number":"+251912345678","password":"test123","full_name":"Test Driver","role":"driver"}'
```

---

### 2️⃣ Update Flutter Apps API URLs (5 minutes)

Both apps currently use
`https://bajaj-raid-hailing-and-delivery.onrender.com/api`. Change this only if
the backend hostname actually changes.

### Configure Google Maps APIs

The Android builds read `GOOGLE_MAPS_API_KEY` from the GitHub Actions repository
secret of the same name. Add a key restricted in Google Cloud to the passenger
and driver Android application IDs and their signing certificate fingerprints;
enable only the Maps, Places, and Directions APIs the apps use. Do not put the
key in Dart source or commit it. The key is included in the installed APK, so
Android application restrictions are essential.

Local Android builds need the value in the environment for the manifest and as
a Dart define for Google API calls:

```bash
GOOGLE_MAPS_API_KEY="$GOOGLE_MAPS_API_KEY" flutter build apk --release \
  --dart-define=GOOGLE_MAPS_API_KEY="$GOOGLE_MAPS_API_KEY"
```

Without the key, local landmark search and map tile layers remain available,
but Google Places/geocoding/directions requests are disabled. The street-map
fallback uses OpenStreetMap tiles and does not require a Google key.

---

### 3️⃣ Test Flutter Apps (avoid local builds on low-RAM PCs)

Use a cloud build service or a physical Android phone instead of building or
running emulators on a low-RAM computer.

#### Passenger App
```bash
cd passenger_app
flutter pub get
flutter run
```

**Test flow:**
1. Register with phone number
2. OTP verification (Firebase)
3. Search pickup/dropoff landmarks
4. Request trip
5. Track driver location (Firebase RTDB)

#### Driver App
```bash
cd driver_app
flutter pub get
flutter run
```

**Test flow:**
1. Register with phone/license/vehicle
2. Complete profile verification
3. Toggle online status
4. Accept trip request
5. Update trip status
6. View earnings

---

### 4️⃣ Configure and secure Firebase

- Confirm Android client configuration and Admin SDK key belong to the same Firebase project.
- Publish `firebase/database.rules.json` in Firebase Console and verify the active rules.
- ⚠️ For iOS builds, also add `GoogleService-Info.plist`

**Firebase Features Used:**
- Real-time Database (driver location, trip status)
- Authentication (Phone OTP, Google Sign-In)
- Cloud Messaging (push notifications)
- Geofire (nearby driver search)

---

### 5️⃣ Deploy Admin Dashboard (Next.js) - Optional

If you have admin dashboard:
```bash
cd admin_dashboard
npm install
npm run build

# Deploy to Vercel
vercel --prod
```

---

## 🎯 Architecture Summary

### Hybrid Firebase + Django

**Firebase Realtime Database:**
- Driver live location updates (every 3 seconds)
- Trip status changes (requested, accepted, picked_up, completed)
- Geofire radius queries (find nearby drivers)
- Push notifications (trip requests, updates)
- Phone OTP authentication

**Django REST API (Render.com):**
- User registration & authentication (JWT)
- Driver profile management (license, vehicle, documents)
- Trip CRUD operations & history
- Fare calculations (base + distance + time + road conditions)
- Earnings analytics
- Landmarks & GIS routing
- Rating system
- SOS alerts

**PostgreSQL (Neon.tech):**
- Users, DriverProfile, PassengerProfile
- Trips, TripStateLog
- Tariff, Landmark, Junction, RoadSegment
- Ratings, AdminActions

---

## 📊 Database Migrations Status

The Render logs shared on Dec 26, 2026 reported “No migrations to apply.” The
next deployment should still run `build.sh` and report the packaged landmarks
seeded successfully.

---

## ⚠️ Important Notes

### Free Tier Limitations
- **Render:** Spins down after 15min inactivity, ~30-60s cold start
- **Neon.tech:** Auto-suspend after 5min inactivity
- **Solution:** Use UptimeRobot to ping every 5 minutes

### CORS Configuration
Debug mode allows local origins for development. Production does not allow all
origins; set `CORS_ALLOWED_ORIGINS` to the exact HTTPS origin(s) of the deployed
admin dashboard in Render.

### API Rate Limiting
- Anonymous: 100 requests/minute
- Authenticated: 300 requests/minute

---

## 🔍 Testing Checklist

### Backend API
- [ ] User registration (passenger & driver)
- [ ] Login with JWT tokens
- [ ] Profile creation & updates
- [ ] Driver toggle online/offline
- [ ] Landmark search & nearest
- [ ] Fare estimation
- [ ] Trip request, accept, update, complete
- [ ] Trip history
- [ ] Earnings calculation
- [ ] Rating submission
- [ ] SOS trigger

### Passenger App
- [ ] Phone OTP login
- [ ] Google Sign-In
- [ ] Confirm the retired demo accounts cannot log in
- [ ] Landmark search with autocomplete
- [ ] Fare estimation before booking
- [ ] Trip request
- [ ] Real-time driver tracking
- [ ] Trip cancellation
- [ ] Rating driver after trip
- [ ] Trip history view
- [ ] SOS button

### Driver App
- [ ] Registration with license & vehicle
- [ ] Profile completion (8 screens)
- [ ] Toggle online/offline
- [ ] Receive trip notifications
- [ ] Accept trip request
- [ ] Navigate to pickup
- [ ] Update trip status (picked_up, completed)
- [ ] View earnings (daily, weekly, monthly)
- [ ] Trip history
- [ ] Profile settings

---

## 🚨 Troubleshooting

### Backend won't deploy
- Check `build.sh` is executable: `chmod +x backend/build.sh`
- Verify DATABASE_URL format includes `?sslmode=require` for Neon
- Check Render logs for specific error

### Flutter apps can't connect to API
- Verify API URL in api_service.dart matches Render deployment
- Check CORS settings in Django allow app requests
- Test API endpoint directly with curl first

### Firebase not working
- Verify `google-services.json` exists in `android/app/`
- Check Firebase project is active
- Ensure Firebase Auth, RTDB, and FCM are enabled

### Migrations fail
- Delete all migration files except `__init__.py`
- Run `python manage.py makemigrations` fresh
- Apply with `python manage.py migrate`

---

## 📞 Next Steps After Deployment

1. ✅ Backend deployed and tested
2. ✅ Flutter apps updated with production URL
3. ✅ End-to-end testing (passenger requests → driver accepts)
4. Configure custom domain (optional)
5. Set up monitoring (Sentry for errors)
6. Enable HTTPS for all endpoints (Render does this automatically)
7. Configure email notifications (SendGrid, Mailgun)
8. Set up automated backups (Neon.tech has this)
9. App store submission (Google Play, Apple App Store)

---

## 🎉 Success Criteria

Your Smart Bajaj system is fully deployed when:
- ✅ Backend API responds at Render URL
- ✅ Passenger can register, request trip, see driver approaching
- ✅ Driver can go online, accept trip, update status
- ✅ Real-time location updates work via Firebase
- ✅ Fare calculation includes all factors (distance, time, road conditions)
- ✅ Earnings dashboard shows driver income
- ✅ Trip history saved in PostgreSQL
- ✅ Admin can manage system (future: Next.js dashboard)

---

**Need help?** Check:
- Render logs: https://dashboard.render.com/logs
- Neon dashboard: https://console.neon.tech
- Django admin: https://bajaj-backend.onrender.com/admin/
