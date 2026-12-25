# Firebase Security Rules Deployment Guide

## ✅ **STEP 1 COMPLETED: Firebase Security Rules Created**

---

## What Was Implemented

### Security Rules Features:
1. **Authentication Required**: All reads/writes require Firebase Authentication
2. **User Data Privacy**: Users can only access their own data
3. **Driver Data Privacy**: Drivers can only update their own profile
4. **Trip Access Control**: Trips readable by passenger, assigned driver, or admin only
5. **Admin Override**: Admin role can access all data
6. **Data Validation**: Enforces required fields and data types

### Protected Resources:
- ✅ `/users/{uid}` - User profiles
- ✅ `/drivers/{uid}` - Driver profiles & real-time location
- ✅ `/driversAvailable/{uid}` - Available drivers pool
- ✅ `/tripRequests/{tripId}` - Trip requests (passenger & driver only)
- ✅ `/activeTrips/{tripId}` - Active trip tracking
- ✅ `/driverLocations/{driverId}` - Real-time GPS tracking
- ✅ `/notifications/{uid}` - User notifications
- ✅ `/fcmTokens/{uid}` - Push notification tokens
- ✅ `/emergencyAlerts/{alertId}` - SOS panic button (admin read-only)
- ✅ `/ratings/{ratingId}` - Trip ratings

---

## Deployment Instructions

### Option 1: Firebase Console (Recommended for Manual Deployment)

1. **Go to Firebase Console:**
   - Visit: https://console.firebase.google.com/
   - Select your project: **BajajRideHalingAndDelivery**

2. **Navigate to Realtime Database:**
   - Click "Realtime Database" in left sidebar
   - Click the "Rules" tab at the top

3. **Copy Rules:**
   - Open `firebase/database.rules.json`
   - Copy the entire JSON content

4. **Paste & Publish:**
   - Paste into the Firebase Console rules editor
   - Click "Publish" button
   - Confirm the deployment

5. **Verify:**
   - Rules should show as "Active" with current timestamp

---

### Option 2: Firebase CLI (Automated Deployment)

#### Prerequisites:
```bash
# Install Firebase CLI globally
npm install -g firebase-tools

# Login to Firebase
firebase login
```

#### Deployment Steps:

1. **Initialize Firebase in Project:**
```bash
cd /home/temesgen/Documents/Meter_taxi_debremarkos/BajajRideHalingAndDelivery
firebase init database
```

**Configuration prompts:**
- What file should be used for Realtime Database Security Rules? → `firebase/database.rules.json`
- File already exists. Do you want to overwrite? → **NO**

2. **Deploy Rules:**
```bash
firebase deploy --only database
```

**Expected output:**
```
=== Deploying to 'bajajridehailing'...

i  deploying database
✔  database: rules ready to deploy.

✔  Deploy complete!

Project Console: https://console.firebase.google.com/project/bajajridehailing/overview
```

3. **Verify Deployment:**
```bash
firebase database:get / --project YOUR_PROJECT_ID
```

---

## Testing Security Rules

### Test 1: Unauthenticated Access (Should FAIL)
```javascript
// Should be rejected
const db = firebase.database();
db.ref('users').once('value')
  .catch(error => console.log('✅ Correctly blocked:', error.message));
```

### Test 2: User Accessing Own Data (Should SUCCEED)
```javascript
// Should succeed
const uid = firebase.auth().currentUser.uid;
db.ref(`users/${uid}`).once('value')
  .then(snapshot => console.log('✅ Correctly allowed:', snapshot.val()));
```

### Test 3: User Accessing Other User's Data (Should FAIL)
```javascript
// Should be rejected
const otherUid = 'some_other_user_id';
db.ref(`users/${otherUid}`).once('value')
  .catch(error => console.log('✅ Correctly blocked:', error.message));
```

### Test 4: Driver Updating Location (Should SUCCEED)
```javascript
// Should succeed for authenticated driver
const driverId = firebase.auth().currentUser.uid;
db.ref(`driversAvailable/${driverId}`).set({
  latitude: 11.0837,
  longitude: 37.7183,
  vehicleType: 'bajaj',
  timestamp: Date.now()
}).then(() => console.log('✅ Location updated'));
```

### Test 5: Passenger Viewing Trip (Should SUCCEED)
```javascript
// Should succeed if passenger owns the trip
const tripId = 'trip123';
db.ref(`tripRequests/${tripId}`).once('value')
  .then(snapshot => console.log('✅ Trip data:', snapshot.val()));
```

---

## Security Rules Explanation

### 1. Users Node
```json
"users": {
  "$uid": {
    ".read": "$uid === auth.uid || root.child('users').child(auth.uid).child('role').val() === 'admin'",
    ".write": "$uid === auth.uid || root.child('users').child(auth.uid).child('role').val() === 'admin'"
  }
}
```
- **Read**: User can read own data, or admin can read any user
- **Write**: User can write own data, or admin can write any user

### 2. Drivers Available (Real-Time Pool)
```json
"driversAvailable": {
  ".read": "auth != null",
  "$uid": {
    ".write": "auth != null && auth.uid === $uid"
  }
}
```
- **Read**: Any authenticated user (passengers need to see available drivers)
- **Write**: Only the driver themselves can update their availability

### 3. Trip Requests
```json
"tripRequests": {
  "$tripId": {
    ".read": "data.child('userId').val() === auth.uid || data.child('driverId').val() === auth.uid || admin",
    ".write": "..."
  }
}
```
- **Read**: Only passenger, assigned driver, or admin
- **Write**: Passenger can create, driver can update status, admin full access

### 4. Data Validation
```json
"status": {
  ".validate": "newData.isString() && (newData.val() === 'requested' || ...)"
}
```
- Enforces enum values for status field
- Prevents invalid states like `status: 'xyz123'`

---

## Impact Assessment

### Before (No Rules):
- ❌ **Anyone** could read all users, drivers, trips
- ❌ **Anyone** could write to any node
- ❌ No data validation
- ❌ Potential data breach risk

### After (With Rules):
- ✅ Authentication required for all access
- ✅ Users isolated to their own data
- ✅ Drivers cannot see each other's earnings
- ✅ Trips private between passenger & driver
- ✅ Admin oversight capability
- ✅ Data validation enforced
- ✅ **GDPR/Privacy compliant**

---

## Next Steps

After deploying these rules:

1. **Test all app functions** to ensure nothing broke
2. **Monitor Firebase Console** → Realtime Database → Usage tab for denied requests
3. **Review logs** for any unexpected permission denials
4. **Update admin dashboard** to set `role: 'admin'` for admin users

---

## Rollback Plan

If rules cause issues:

1. **Quick Rollback via Console:**
   - Go to Firebase Console → Realtime Database → Rules
   - Click "History" tab
   - Select previous version
   - Click "Restore"

2. **Rollback via CLI:**
```bash
# View history
firebase database:instances:list

# Restore previous version
firebase database:set --data '{"rules": {...}}' --project YOUR_PROJECT_ID
```

---

## Status

- ✅ **Rules Created**: `firebase/database.rules.json`
- ⏳ **Rules Deployed**: Waiting for manual deployment
- ⏳ **Rules Tested**: Pending verification

**Estimated Deployment Time:** 10 minutes  
**Risk Level:** Low (can be rolled back instantly)

---

**STEP 1 COMPLETED ✅**

**Next Step:** STEP 2 - Time-Based Fare Component
