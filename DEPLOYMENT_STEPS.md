# 🚀 Smart Bajaj - Complete Deployment Guide

## ✅ What's Ready

### Backend (Django REST API)
- ✅ All database models fixed (10 gaps)
- ✅ All endpoints implemented (6 new endpoints)
- ✅ Migrations generated (ready to apply)
- ✅ Deployment files created:
  - `backend/build.sh` (build script)
  - `backend/render.yaml` (Render config)
  - `backend/.env.production` (production template)

### Flutter Apps
- ✅ Passenger app: 33 files, Firebase + Django hybrid
- ✅ Driver app: 56 files, Firebase + Django hybrid
- ✅ Firebase config (google-services.json) copied
- ✅ API service layer implemented for both apps

---

## 📋 Deployment Checklist

### 1️⃣ Deploy Backend to Render.com (30 minutes)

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
2. Name: `bajaj-db`, Region: Oregon, Plan: Free
3. Copy Internal Database URL

#### B. Push Code to GitHub

```bash
cd /home/temesgen/Documents/Meter_taxi_debremarkos/BajajRideHalingAndDelivery

# Initialize git if not already
git init
git add .
git commit -m "Initial commit: Smart Bajaj complete system"

# Create GitHub repository and push
git remote add origin https://github.com/YOUR_USERNAME/smart-bajaj.git
git branch -M main
git push -u origin main
```

#### C. Deploy on Render.com

1. **Go to Render Dashboard:** https://dashboard.render.com
2. Click **"New +"** → **"Web Service"**
3. Connect GitHub repository
4. Configure:
   - **Name:** `bajaj-backend`
   - **Region:** Oregon (Free)
   - **Branch:** `main`
   - **Root Directory:** `backend`
   - **Environment:** Python 3
   - **Build Command:** `./build.sh`
   - **Start Command:** `gunicorn config.wsgi:application`
   - **Plan:** Free

5. **Add Environment Variables:**
   ```
   DJANGO_SECRET_KEY=<click "Generate">
   DJANGO_DEBUG=False
   DJANGO_ALLOWED_HOSTS=bajaj-backend.onrender.com,*.onrender.com
   DATABASE_URL=<paste_your_database_url>
   PYTHON_VERSION=3.12.0
   WEB_CONCURRENCY=4
   ```

6. Click **"Create Web Service"**
7. Wait for deployment (~5-10 minutes)
8. Your backend will be live at: `https://bajaj-backend.onrender.com`

#### D. Test Backend API

```bash
# Health check
curl https://bajaj-backend.onrender.com/api/

# Test registration
curl -X POST https://bajaj-backend.onrender.com/api/auth/register/ \
  -H "Content-Type: application/json" \
  -d '{"username":"testdriver","phone_number":"+251912345678","password":"test123","full_name":"Test Driver","role":"driver"}'
```

---

### 2️⃣ Update Flutter Apps API URLs (5 minutes)

Once backend is deployed, update API base URLs:

**File 1:** `passenger_app/lib/services/api_service.dart`
```dart
// Change from:
static const String baseUrl = 'https://bajaj-raid-hailing-and-delivery.onrender.com/api';

// To your actual Render URL:
static const String baseUrl = 'https://bajaj-backend.onrender.com/api';
```

**File 2:** `driver_app/lib/services/api_service.dart`
```dart
static const String baseUrl = 'https://bajaj-backend.onrender.com/api';
```

---

### 3️⃣ Test Flutter Apps Locally (15 minutes)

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

### 4️⃣ Configure Firebase (Already Done ✅)

- ✅ `google-services.json` copied to both apps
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

**Generated (not yet applied):**
- `users/migrations/0004_*.py` - fcm_token, emergency_contact, vehicle_photo, suspended
- `trips/migrations/0005_*.py` - road adjustment fields, fare_estimate, cancelled_by
- `gis_routing/migrations/0002_*.py` - nearest_junction FK

**Will apply automatically on first Render deployment** via `build.sh`

---

## ⚠️ Important Notes

### Free Tier Limitations
- **Render:** Spins down after 15min inactivity, ~30-60s cold start
- **Neon.tech:** Auto-suspend after 5min inactivity
- **Solution:** Use UptimeRobot to ping every 5 minutes

### CORS Configuration
Current settings allow all origins. For production:
```python
CORS_ALLOWED_ORIGINS = [
    'https://bajaj-backend.onrender.com',
    'https://your-admin-dashboard.vercel.app',
]
```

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
- [ ] Demo login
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
