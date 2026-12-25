# 🚀 Quick Start Guide - Smart Bajaj Admin Dashboard

## ⚡ 5-Minute Setup

### Step 1: Start the Dashboard

```bash
cd adminNextJs
npm run dev
```

**Dashboard URL**: http://localhost:3000

---

## 🔑 Admin Access

### Method 1: Django Admin Panel (Recommended for first time)

1. **Open**: https://bajaj-raid-hailing-and-delivery.onrender.com/admin/
2. **Login**:
   - Username: `admin`
   - Password: `adminpassword123`
3. **Access Admin Dashboard**: Navigate to http://localhost:3000/dashboard

### Method 2: Direct Dashboard Login

1. **Open**: http://localhost:3000
2. Click "Sign In / Register" button
3. Select "Admin" role
4. **Login**:
   - Username: `admin`
   - Password: `adminpassword123`
5. You'll be redirected to `/dashboard`

---

## 📍 Main Pages & URLs

| Page | URL | Purpose |
|------|-----|---------|
| **Landing Page** | `/` | Public-facing homepage with fare calculator |
| **Dashboard** | `/dashboard` | Main admin overview with KPIs |
| **Analytics** | `/analytics` | Advanced charts and business insights |
| **Notifications** | `/notifications` | Alerts, emergencies, system events |
| **Live Map** | `/map` | Real-time driver & passenger tracking |
| **Heatmap** | `/heatmap` | Demand density visualization |
| **Drivers** | `/drivers` | Driver approval & management |
| **Passengers** | `/passengers` | Passenger directory |
| **Trips** | `/trips` | Trip logs and monitoring |
| **Tariff** | `/tariff` | Pricing configuration |
| **Settings** | `/settings` | System preferences |

---

## 🎯 Common Admin Tasks

### ✅ Approve a New Driver

1. Go to **Drivers** page (`/drivers`)
2. Review pending driver registration
3. Check documents:
   - Driving license
   - Kebele ID
   - Vehicle plate
   - Bajaj model
4. Click **"Approve Driver"** (green button)
   - Or **"Reject Dossier"** with reason

### 💰 Update Pricing

1. Go to **Tariff** page (`/tariff`)
2. Adjust parameters:
   - Base fare (ride/delivery)
   - Per-km rate
   - Minimum fare
   - Road surcharges
3. Test in **Live Fare Simulator** (right panel)
4. Click **"Save Tariff Parameters"**
5. Changes sync instantly to mobile apps

### 📊 View Analytics

1. Go to **Analytics** page (`/analytics`)
2. Select time range: Today / Week / Month
3. Review:
   - Revenue trends
   - Peak hours
   - Top routes
   - Service type distribution

### 🔔 Check Alerts

1. Go to **Notifications** page (`/notifications`)
2. Filter by type:
   - Emergency (SOS alerts)
   - Warning (expirations, low availability)
   - Info (registrations, updates)
   - Success (milestones)
3. Click **"Mark Read"** or **"Delete"**

### 🗺️ Monitor Live Fleet

1. Go to **Live City Map** page (`/map`)
2. View:
   - Online drivers (green markers)
   - Active trips (yellow markers)
   - Passengers (blue markers)
   - 158 curated landmarks
3. Click markers for details

### 📋 Review Trips

1. Go to **Trips** page (`/trips`)
2. Filter by status:
   - Completed
   - Requested
   - Accepted
   - Started
   - Cancelled
3. Search by passenger, driver, or landmark
4. View fare breakdown and distance

---

## 🌍 Language Switching

**Switch between English and Amharic:**

1. Click language switcher in header
2. Or use compact switcher in sidebar
3. All UI elements translate instantly

---

## 🎨 Dashboard Features at a Glance

### Real-time Statistics (Firebase RTDB)
- ✅ Active online drivers
- ✅ Total registered drivers
- ✅ Total passengers
- ✅ Completed trips
- ✅ Gross revenue (ETB)

### Interactive Charts (Recharts)
- 📊 Weekly revenue & trip volume
- 📊 Hourly demand patterns
- 📊 Fleet operational status
- 📊 Top revenue routes

### Neo-Brutalist Design
- 🎨 Bold black borders
- 🎨 Hard shadows
- 🎨 Yellow (#FFC72C) accent
- 🎨 High contrast
- 🎨 Uppercase typography

---

## 🔧 Configuration Files

### Environment Variables (`.env.local`)

Create this file in `adminNextJs/` directory:

```env
# Django Backend API
NEXT_PUBLIC_API_URL=https://bajaj-raid-hailing-and-delivery.onrender.com/api

# Firebase Configuration
NEXT_PUBLIC_FIREBASE_API_KEY=your_key
NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN=your_domain
NEXT_PUBLIC_FIREBASE_DATABASE_URL=https://your_project.firebaseio.com
NEXT_PUBLIC_FIREBASE_PROJECT_ID=your_project_id
NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET=your_bucket
NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID=your_sender_id
NEXT_PUBLIC_FIREBASE_APP_ID=your_app_id
```

> 💡 **Tip**: Get Firebase credentials from your Firebase Console

---

## 🚨 Troubleshooting

### "Cannot connect to backend API"

**Solution**:
1. Check if backend is running: https://bajaj-raid-hailing-and-delivery.onrender.com/api/
2. Verify `NEXT_PUBLIC_API_URL` in `.env.local`
3. Check browser console for CORS errors

### "Firebase connection failed"

**Solution**:
1. Verify Firebase credentials in `.env.local`
2. Check Firebase Console → Realtime Database → Rules
3. Ensure database is in "test mode" or has proper rules

### "Login failed"

**Solution**:
1. Verify admin credentials:
   - Username: `admin`
   - Password: `adminpassword123`
2. Check if JWT tokens are saved in browser localStorage
3. Try clearing localStorage and logging in again

### "Page not found"

**Solution**:
1. Ensure dev server is running: `npm run dev`
2. Check that you're accessing `http://localhost:3000`
3. Verify the page URL is correct (see table above)

### "Real-time stats not updating"

**Solution**:
1. Check Firebase connection in browser console
2. Go to **Settings** page → System Information
3. Verify "Firebase RTDB: Connected" status
4. Check if drivers/trips exist in Firebase RTDB

---

## 📱 Mobile App Integration

### How Admin Changes Sync to Mobile Apps

1. **Tariff Changes**: 
   - Admin updates pricing in `/tariff`
   - Backend saves to PostgreSQL
   - Mobile apps fetch new tariff on next trip request

2. **Driver Approval**:
   - Admin approves driver in `/drivers`
   - Backend updates driver status
   - Driver receives approval notification
   - Driver can now go online in mobile app

3. **Real-time Updates**:
   - Driver goes online → Firebase RTDB updated → Dashboard shows immediately
   - Trip requested → Firebase updated → Dashboard tracks in real-time
   - Location updates → Firebase → Live map shows movement

---

## 🎓 Admin User Roles

### Current Setup (Single Admin)
- Full access to all features
- Can approve/reject drivers
- Can modify tariffs
- Can view all data
- System configuration access

### Future Enhancement (RBAC)
- **Super Admin**: Full access
- **Operations Manager**: Driver approval, trip monitoring
- **Finance Manager**: Tariff configuration, revenue reports
- **Support Agent**: View-only access, notifications

---

## 📊 Key Metrics Explained

| Metric | Description | Source |
|--------|-------------|--------|
| **Active Fleet** | Drivers currently online and available | Firebase RTDB |
| **Vetted Drivers** | Total approved drivers in system | Django API |
| **Total Passengers** | Registered passenger accounts | Django API |
| **Gross Volume** | Total revenue from all trips (ETB) | Django API |
| **Trip Count** | Completed + active trips | Django API |

---

## 🔐 Security Best Practices

1. **Change Default Password**: 
   ```
   Old: adminpassword123
   New: Use strong password (12+ chars, mixed case, numbers, symbols)
   ```

2. **Secure Environment Variables**:
   - Never commit `.env.local` to git
   - Use different credentials for production
   - Rotate Firebase keys periodically

3. **JWT Token Management**:
   - Tokens expire after 24 hours
   - Refresh tokens used automatically
   - Clear tokens on logout

4. **Admin Access**:
   - Only share admin credentials with authorized personnel
   - Log out when leaving computer unattended
   - Use HTTPS in production

---

## 📈 Performance Tips

1. **Optimize Map Loading**:
   - Maps lazy-load on route change
   - Cluster markers if many drivers shown

2. **Reduce API Calls**:
   - Dashboard data refreshes every 30 seconds
   - Use filters instead of re-fetching all data

3. **Firebase Optimization**:
   - Only subscribe to needed data paths
   - Unsubscribe when leaving page

4. **Browser Performance**:
   - Close unused tabs
   - Clear cache if dashboard feels slow
   - Use Chrome/Firefox for best experience

---

## 🎉 You're All Set!

Your Smart Bajaj Admin Dashboard is now ready to use. 

**Next Steps**:
1. ✅ Login and explore the dashboard
2. ✅ Approve any pending drivers
3. ✅ Check live map for active fleet
4. ✅ Review tariff settings
5. ✅ Monitor notifications for alerts

**Need Help?**
- 📖 Read full documentation: `ADMIN_DASHBOARD_README.md`
- 🐛 Check browser console for errors
- 💬 Contact: Debre Markos Transport Bureau

---

**Happy Dispatching! 🚕✨**
