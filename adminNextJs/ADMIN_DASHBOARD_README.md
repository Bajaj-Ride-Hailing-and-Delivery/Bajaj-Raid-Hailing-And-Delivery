# Smart Bajaj Admin Dashboard - Next.js Frontend

## 🚕 Overview

Modern, full-featured admin dashboard for managing the Debre Markos Smart Bajaj ride-hailing and delivery system. Built with Next.js 14, TypeScript, Tailwind CSS, and Neo-Brutalist design language.

**Live Backend API:** https://bajaj-raid-hailing-and-delivery.onrender.com/api

---

## ✨ Features

### 📊 Dashboard & Analytics
- **Real-time KPI Metrics**: Active fleet, total drivers, passengers, revenue
- **Live Statistics**: Connected to Firebase RTDB for real-time updates
- **Interactive Charts**: Weekly revenue trends, hourly demand patterns, fleet distribution
- **Advanced Analytics**: Revenue trends, peak hours analysis, top routes by revenue

### 👥 User Management
- **Driver Management**
  - View pending driver registrations
  - Approve/reject driver applications with reasons
  - View driver documents (license, kebele ID, vehicle registration)
  - Track driver status and vehicle details
  
- **Passenger Directory**
  - View all registered passengers
  - Track trip history per passenger
  - Search and filter functionality

### 🚗 Trip Management
- **Master Trip Logs**
  - View all rides and parcel deliveries
  - Filter by status (completed, requested, accepted, started, cancelled)
  - Search by passenger, driver, or landmark
  - View trip details: pickup/dropoff, distance, fare
  
- **Real-time Monitoring**
  - Track active trips on live map
  - Monitor trip states and transitions

### 💰 Tariff Configuration
- **Dynamic Pricing Settings**
  - Base fare for rides and deliveries
  - Per-kilometer rate
  - Minimum fare threshold
  - Road condition surcharges
  
- **Live Fare Simulator**
  - Test fare calculations
  - Preview pricing with different parameters
  - Instant sync to mobile apps

### 🗺️ Mapping & Geospatial
- **Live City Map**
  - Real-time driver locations
  - Passenger demand visualization
  - 158 curated landmarks
  - 1,247+ road segments
  
- **Demand Heatmap**
  - Visualize passenger density
  - Identify high-demand zones
  - Optimize driver distribution

### 🔔 Notifications & Alerts
- **Real-time Notifications**
  - Emergency SOS alerts
  - Driver registration requests
  - Document expiration warnings
  - System events and milestones
  
- **Filter & Management**
  - Filter by type (emergency, warning, info, success)
  - Mark as read/unread
  - Delete notifications
  - Priority indicators

### ⚙️ Settings & Configuration
- **Driver Management Settings**
  - Auto-approve toggle
  - Commission percentage
  - Max wait time before auto-cancel
  
- **Safety & Alerts**
  - SOS emergency alerts
  - Real-time GPS tracking
  - Push notifications
  
- **Business Rules**
  - Enable/disable ratings
  - Cancellation penalties
  - Max cancellations per day
  
- **Map Configuration**
  - Default center and zoom
  - Display preferences

---

## 🛠️ Tech Stack

- **Framework**: Next.js 14 (App Router)
- **Language**: TypeScript
- **Styling**: Tailwind CSS (Neo-Brutalist Design)
- **Charts**: Recharts
- **Maps**: Leaflet + React-Leaflet
- **Backend API**: Django REST Framework
- **Real-time Database**: Firebase RTDB
- **Authentication**: JWT (stored in localStorage)
- **Icons**: Lucide React

---

## 📁 Project Structure

```
adminNextJs/
├── src/
│   ├── app/                    # Next.js 14 App Router
│   │   ├── dashboard/          # Main admin dashboard
│   │   ├── analytics/          # Advanced analytics & insights
│   │   ├── notifications/      # Alerts & notifications center
│   │   ├── map/                # Live city map view
│   │   ├── heatmap/            # Demand heatmap
│   │   ├── drivers/            # Driver management & approval
│   │   ├── passengers/         # Passenger directory
│   │   ├── trips/              # Trip logs & monitoring
│   │   ├── tariff/             # Tariff configuration
│   │   ├── settings/           # System settings
│   │   ├── driver/             # Driver app view
│   │   ├── passenger/          # Passenger app view
│   │   └── page.tsx            # Public landing page
│   │
│   ├── components/             # Reusable components
│   │   ├── Sidebar.tsx         # Admin navigation sidebar
│   │   ├── LanguageSwitcher.tsx
│   │   ├── UnifiedAuthModal.tsx
│   │   ├── CityMap.tsx
│   │   ├── HeatmapMap.tsx
│   │   ├── DriverMap.tsx
│   │   ├── PassengerMap.tsx
│   │   └── ...
│   │
│   ├── context/                # React Context providers
│   │   ├── AuthContext.tsx     # Authentication state
│   │   └── LanguageContext.tsx # i18n (English/Amharic)
│   │
│   ├── lib/                    # Utilities & integrations
│   │   ├── djangoApi.ts        # Django REST API client
│   │   └── firebase.ts         # Firebase configuration
│   │
│   └── app/globals.css         # Global styles
│
├── public/                     # Static assets
├── package.json
├── tailwind.config.ts
├── tsconfig.json
└── next.config.mjs
```

---

## 🚀 Getting Started

### Prerequisites

- Node.js 18+ and npm
- Access to Django backend API
- Firebase project credentials

### Installation

```bash
# Navigate to admin dashboard directory
cd adminNextJs

# Install dependencies
npm install

# Create .env.local file (see Configuration below)
touch .env.local
```

### Configuration

Create `.env.local` file:

```env
NEXT_PUBLIC_API_URL=https://bajaj-raid-hailing-and-delivery.onrender.com/api
NEXT_PUBLIC_FIREBASE_API_KEY=your_firebase_api_key
NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN=your_project.firebaseapp.com
NEXT_PUBLIC_FIREBASE_DATABASE_URL=https://your_project.firebaseio.com
NEXT_PUBLIC_FIREBASE_PROJECT_ID=your_project_id
NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET=your_project.appspot.com
NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID=your_sender_id
NEXT_PUBLIC_FIREBASE_APP_ID=your_app_id
```

### Development

```bash
# Start development server
npm run dev

# Open browser
# http://localhost:3000
```

### Production Build

```bash
# Build for production
npm run build

# Start production server
npm start
```

---

## 🔐 Authentication

### Admin Login

**URL**: https://bajaj-raid-hailing-and-delivery.onrender.com/admin/

**Default Admin Credentials**:
- Username: `admin`
- Password: `adminpassword123`

> ⚠️ **Important**: Change the default password immediately after first login!

### API Authentication

The dashboard uses JWT tokens for API authentication:

1. User logs in via Django backend `/api/auth/login/`
2. Backend returns access and refresh tokens
3. Tokens stored in `localStorage`:
   - `django_access_token`
   - `django_refresh_token`
4. Access token sent in `Authorization: Bearer <token>` header for all API requests

---

## 📡 API Integration

### Django API Client (`src/lib/djangoApi.ts`)

All backend communication goes through the centralized API client:

```typescript
import { djangoApi } from "@/lib/djangoApi";

// Authentication
await djangoApi.login(username, password);

// Admin KPIs
const kpis = await djangoApi.getAdminKpiOverview();

// Driver Management
const pendingDrivers = await djangoApi.getPendingDrivers();
await djangoApi.approveDriver(driverId, 'approve');

// Trip Logs
const trips = await djangoApi.getTripLogs(statusFilter, searchQuery);

// Tariff Management
const tariff = await djangoApi.getTariff();
await djangoApi.updateTariff(tariffData);

// Road Segments
const segments = await djangoApi.getRoadSegments();

// Demand Heatmap
const heatmap = await djangoApi.getDemandHeatmap();

// SOS Alerts
const alerts = await djangoApi.getSosAlerts();
```

---

## 🌍 Internationalization (i18n)

The dashboard supports **English** and **Amharic** (አማርኛ):

- Language switcher in header and sidebar
- Context-based language management
- Translations for all UI elements
- Localized date/time formatting

```typescript
import { useLanguage } from "@/context/LanguageContext";

const { language, isAmharic, t, toggleLanguage } = useLanguage();

// Use translation function
<h1>{t("dashboardTitle")}</h1>
```

---

## 🎨 Design System

### Neo-Brutalist Theme

The dashboard uses a bold Neo-Brutalist design inspired by brutalist architecture:

**Colors:**
- Primary: `#FFC72C` (Bajaj Yellow)
- Background: `#0A0A0A` (Deep Black)
- Surface: `#18181B` (Zinc-900)
- Text: `#F4F4F5` (Zinc-100)
- Accents: Emerald, Sky, Rose

**Typography:**
- Font Family: Geist Sans, Geist Mono
- Weights: Black (900), Bold (700), Medium (500)
- Uppercase for headers and buttons

**Components:**
- Thick borders (3-4px black)
- Hard shadows (`shadow-[Xpx_Ypx_0px_#000000]`)
- Sharp corners (no rounded corners)
- High contrast
- Bold, blocky layouts

---

## 📊 Key Pages

### 1. Dashboard (`/dashboard`)
- Real-time KPI cards
- Weekly revenue chart
- Hourly demand bar chart
- Fleet status pie chart
- Quick action shortcuts

### 2. Analytics (`/analytics`)
- Advanced metrics with percentage changes
- Multi-axis revenue & trip volume chart
- 24-hour demand pattern analysis
- Top 5 revenue-generating routes
- Service type distribution

### 3. Notifications (`/notifications`)
- Emergency SOS alerts
- Driver registration notifications
- Document expiration warnings
- System events
- Filter by type and read status

### 4. Drivers (`/drivers`)
- Pending driver approval queue
- One-click approve/reject
- Driver document review
- Search and filter

### 5. Trips (`/trips`)
- Master trip log table
- Filter by status
- Search functionality
- Trip details with fare breakdown

### 6. Tariff (`/tariff`)
- Configure all pricing parameters
- Live fare simulator
- Instant preview of changes
- Sync to mobile apps

### 7. Settings (`/settings`)
- Driver management settings
- Safety & alert configuration
- Business rules
- Map preferences
- System information

---

## 🔥 Real-time Features

### Firebase RTDB Integration

```typescript
import { onValue, ref } from "firebase/database";
import { rtdb } from "@/lib/firebase";

// Listen to driver availability
const driversRef = ref(rtdb, "drivers");
onValue(driversRef, (snapshot) => {
  if (snapshot.exists()) {
    const drivers = Object.values(snapshot.val());
    // Update state
  }
});

// Listen to trip requests
const tripsRef = ref(rtdb, "tripRequest");
onValue(tripsRef, (snapshot) => {
  // Real-time trip updates
});
```

---

## 🗺️ Maps Integration

### Leaflet Configuration

```typescript
import { MapContainer, TileLayer, Marker, Popup } from "react-leaflet";

<MapContainer
  center={[10.3362, 37.7292]} // Debre Markos center
  zoom={13}
  style={{ height: "100%", width: "100%" }}
>
  <TileLayer
    url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
    attribution='&copy; OpenStreetMap'
  />
  {/* Markers for drivers, passengers, landmarks */}
</MapContainer>
```

---

## 🧪 Testing & Development

### Local Development Tips

1. **Mock Data**: Use mock data during development when backend is unavailable
2. **Error Handling**: All API calls wrapped in try-catch with fallback UI
3. **Loading States**: Show loading skeletons while fetching data
4. **Responsive Design**: Test on mobile, tablet, and desktop
5. **Browser Console**: Check for Firebase and API connection errors

### Common Issues

**Issue**: "Failed to fetch from Django API"
- Check if backend is running and accessible
- Verify `NEXT_PUBLIC_API_URL` in `.env.local`
- Check CORS configuration on backend

**Issue**: "Firebase connection failed"
- Verify Firebase credentials in `.env.local`
- Check Firebase project security rules
- Ensure RTDB is enabled

**Issue**: "Authentication failed"
- Verify admin credentials
- Check if JWT tokens are stored in localStorage
- Try logging in again

---

## 📈 Performance Optimization

- **Code Splitting**: Automatic with Next.js App Router
- **Image Optimization**: Use Next.js `<Image>` component
- **Lazy Loading**: Components and maps load on demand
- **Memoization**: Use `useMemo` for expensive calculations
- **Debouncing**: Search inputs debounced to reduce API calls

---

## 🚢 Deployment

### Vercel (Recommended)

```bash
# Install Vercel CLI
npm i -g vercel

# Deploy
vercel

# Production deployment
vercel --prod
```

### Environment Variables on Vercel

Add all `.env.local` variables in Vercel dashboard:
- Settings → Environment Variables
- Add each `NEXT_PUBLIC_*` variable

### Custom Domain

Configure custom domain in Vercel:
- Settings → Domains
- Add: `admin.yourdomain.com`

---

## 📝 Contributing

1. Create feature branch: `git checkout -b feature/amazing-feature`
2. Commit changes: `git commit -m 'Add amazing feature'`
3. Push to branch: `git push origin feature/amazing-feature`
4. Open Pull Request

---

## 📄 License

This project is part of the Debre Markos Smart Bajaj system.

---

## 🤝 Support

For issues or questions:
- **Backend Issues**: Check Django admin logs
- **Frontend Issues**: Check browser console
- **Firebase Issues**: Check Firebase console logs
- **API Issues**: Test endpoints with Postman

---

## 🎯 Roadmap

### Completed ✅
- Real-time dashboard with Firebase integration
- Driver approval workflow
- Trip management and logs
- Tariff configuration with live simulator
- Advanced analytics with charts
- Notifications center
- Settings page
- Bilingual support (English/Amharic)

### Upcoming 🚀
- [ ] SMS notifications integration
- [ ] Export reports (CSV, PDF)
- [ ] Driver performance analytics
- [ ] Revenue forecasting
- [ ] Mobile app deep linking
- [ ] Advanced filtering and search
- [ ] Bulk operations (approve multiple drivers)
- [ ] Activity audit logs
- [ ] Role-based access control (RBAC)
- [ ] Dark/Light theme toggle enhancement

---

## 📞 Contact

**Debre Markos Municipal Transport Bureau**  
📍 Debre Markos, East Gojjam, Amhara Region, Ethiopia  
📱 Dispatch: +251 58 771 1234

---

**Built with ❤️ for Debre Markos City**
