# Realtime Database Rules

The mobile trip and payment flows use Django as their source of truth. Firebase
Realtime Database is currently used for per-account profile data and transient
driver locations at `/onlineDrivers/{firebaseUid}`. Trip, payment, history,
notification, and FCM-token data are not stored in RTDB by the current mobile
flows.

The rules in `database.rules.json` match those paths:

- Unauthenticated access is denied.
- Users and drivers can read and write only their own profile record.
- Authenticated clients can read the online-driver location pool so passengers
  can display nearby drivers.
- A driver can write only their own location record. Latitude, longitude,
  heading (when supplied), and timestamp are validated; unexpected fields are
  rejected.
- Admin application access belongs to Django. Firebase Admin SDK operations
  bypass these client rules; there is no client-writable Firebase `role` field
  granting admin access.

## Before publishing

The rules have been aligned with the mobile app's paths. The repository's
GitHub Actions workflow runs the rules tests in the Firebase Realtime Database
Emulator, so the emulator runs on GitHub's runner rather than on a developer's
computer.

To run the checks:

1. Push a branch/PR targeting `main`, or open **Actions → Build Smart Bajaj
   Flutter APKs → Run workflow** in GitHub.
2. Wait for the APK build jobs and **Test Firebase Realtime Database rules**
   job to complete.
3. If a job fails, open it and read the first failing step's log. A successful
   rules job means the tested rules passed in the emulator; it does not deploy
   rules to Firebase.
4. After successful APK jobs, download `smart-bajaj-passenger-apk` and
   `smart-bajaj-driver-apk` from the workflow run's **Artifacts** section.

The rules tests cover both allowed and denied cases:

1. Unauthenticated reads and writes to `/users`, `/drivers`, and
   `/onlineDrivers` are denied.
2. An authenticated user can read/write `/users/{theirUid}` but cannot access
   another user's profile.
3. An authenticated driver can read/write `/drivers/{theirUid}` but cannot
   access another driver's profile.
4. An authenticated passenger can read `/onlineDrivers` and a driver can write
   `/onlineDrivers/{theirUid}`.
5. A driver cannot write another driver's location.
6. Invalid coordinates, nonnumeric timestamps, headings outside 0–360,
   unexpected location fields, and missing required location fields are
   rejected.

Passing CI does not replace installing the APKs on real phones and checking
Firebase sign-in, permissions, maps, GPS, and complete passenger/driver trip
flows. Do not deploy rules until CI passes and those relevant app flows have
been checked. CI tests use a demo project ID and cannot publish to the
production Firebase project.
