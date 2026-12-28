# Firebase Service Account Setup Guide

> **Security incident action required:** A Firebase service-account key was
> previously embedded in passenger-app source and the file was removed, but the
> key remains in Git history. Revoke that old key in Google Cloud IAM before
> issuing or deploying a replacement. Do not reuse it or commit the replacement
> JSON. Rotate credentials before pushing any branch containing the cleanup.

## Quick Start: Get Your Firebase Service Account Key

### **Method 1: Firebase Console (Easiest)**

#### Step 1: Go to Firebase Console
1. Open browser: https://console.firebase.google.com/
2. Login with your Google account
3. Select your project (or create new one)

#### Step 2: Navigate to Service Accounts
1. Click **⚙️ (Settings icon)** in left sidebar
2. Click **Project Settings**
3. Click **Service Accounts** tab at the top

#### Step 3: Generate Private Key
1. Scroll down to **Firebase Admin SDK** section
2. Select **Python** as the language
3. Confirm the previously exposed key is revoked, then click **Generate New Private Key** button
4. Click **Generate Key** in the confirmation dialog
5. Save the downloaded JSON file (e.g., `bajajridehailing-firebase-adminsdk-xxxxx.json`)

#### Step 4: Place the Key File
```bash
# Copy to backend/config/ directory
cp ~/Downloads/bajajridehailing-firebase-adminsdk-*.json \
   /home/temesgen/Documents/Meter_taxi_debremarkos/BajajRideHalingAndDelivery/backend/config/firebase-service-account.json

# Set proper permissions (read-only for owner)
chmod 600 /home/temesgen/Documents/Meter_taxi_debremarkos/BajajRideHalingAndDelivery/backend/config/firebase-service-account.json

# Verify the file exists
ls -lh /home/temesgen/Documents/Meter_taxi_debremarkos/BajajRideHalingAndDelivery/backend/config/firebase-service-account.json
```

#### Step 5: Confirm the key is ignored by Git
The backend `.gitignore` already excludes the service-account JSON file. Verify
before staging or committing:
```bash
git check-ignore backend/config/firebase-service-account.json
```

---

## Verification

### Test Firebase Connection:
```bash
cd /home/temesgen/Documents/Meter_taxi_debremarkos/BajajRideHalingAndDelivery/backend
source venv/bin/activate
python manage.py shell
```

```python
from notifications.fcm_service import fcm_service

# Check if Firebase is initialized
if fcm_service._initialized:
    print("✅ Firebase Admin SDK initialized successfully!")
else:
    print("❌ Firebase initialization failed. Check service account key.")
```

---

## What Does the Service Account Key Look Like?

**Example `firebase-service-account.json`:**
```json
{
  "type": "service_account",
  "project_id": "bajajridehailing-xxxxx",
  "private_key_id": "abc123...",
  "private_key": "<REDACTED: provide via secret manager>",
  "client_email": "firebase-adminsdk-xxxxx@bajajridehailing.iam.gserviceaccount.com",
  "client_id": "123456789...",
  "auth_uri": "https://accounts.google.com/o/oauth2/auth",
  "token_uri": "https://oauth2.googleapis.com/token",
  "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
  "client_x509_cert_url": "https://www.googleapis.com/robot/v1/metadata/x509/..."
}
```

**Key Fields:**
- `project_id` - Your Firebase project ID
- `private_key` - RSA private key for authentication
- `client_email` - Service account email

---

## Security Best Practices

### ✅ DO:
- Keep the key file secure and private
- Add to `.gitignore` immediately
- Use environment variables in production
- Set restrictive file permissions (`chmod 600`)
- Rotate keys periodically (every 90 days)

### ❌ DON'T:
- Commit to git repository
- Share publicly or via email
- Hardcode in source code
- Store in public cloud storage
- Use same key for dev and production

---

## Production Setup (Using Environment Variable)

### Option 1: .env File
```bash
# /backend/.env
FIREBASE_SERVICE_ACCOUNT_KEY=/secure/path/firebase-service-account.json
```

### Option 2: System Environment Variable
```bash
export FIREBASE_SERVICE_ACCOUNT_KEY=/path/to/firebase-service-account.json
```

### Option 3: Secret Management (Recommended for Production)
```bash
# AWS Secrets Manager, Google Secret Manager, HashiCorp Vault, etc.
# Store the entire JSON as a secret
# Retrieve at runtime
```

### Render Secret File

For the Render Blueprint, upload the downloaded JSON in the Render Dashboard as a
**Secret File** named `firebase-service-account.json`. Add it to the
`bajaj-backend` web service and the `bajaj-maintenance-reminders` cron service.
The Blueprint sets `FIREBASE_SERVICE_ACCOUNT_KEY` to:

```text
/etc/secrets/firebase-service-account.json
```

Do not paste the JSON into GitHub, a regular environment variable, or chat. The
Firebase ID-token exchange and push notifications will not work until this
secret file is configured for the relevant service.
After revoking the exposed key, configure the replacement only as a Render
Secret File. Verify the service-account project ID matches the Firebase project
used by both mobile apps.

---

## Troubleshooting

### Error: "FileNotFoundError: firebase-service-account.json"
**Solution:**
```bash
# Check if file exists
ls -la backend/config/firebase-service-account.json

# If missing, download from Firebase Console again
# Or check the path in settings.py
```

---

### Error: "ValueError: Invalid service account credentials"
**Solution:**
- Check JSON file is valid (open in text editor, should be valid JSON)
- Ensure no extra characters or line breaks
- Re-download from Firebase Console if corrupted

---

### Error: "Permission denied reading firebase-service-account.json"
**Solution:**
```bash
# Fix file permissions
chmod 600 backend/config/firebase-service-account.json

# Check ownership
ls -l backend/config/firebase-service-account.json
```

---

## For Development/Testing (Without Real Firebase)

If you don't have Firebase setup yet, FCM will be disabled but the app will still work:

```python
# settings.py will log a warning:
# "⚠️ FIREBASE_SERVICE_ACCOUNT_KEY not set. FCM disabled."

# Notifications won't be sent, but no errors will occur
```

**To test without Firebase:**
1. Comment out FCM calls in signals.py
2. Or set a flag: `FCM_ENABLED = False`
3. Or use mock/stub service for testing

---

## Summary

**Required Files:**
- ✅ `backend/config/firebase-service-account.json` (download from Firebase Console)

**Commands:**
```bash
# 1. Download from Firebase Console
# 2. Copy to config/
cp ~/Downloads/bajaj*.json backend/config/firebase-service-account.json

# 3. Set permissions
chmod 600 backend/config/firebase-service-account.json

# 4. Add to .gitignore
echo "config/firebase-service-account.json" >> .gitignore

# 5. Test
python manage.py shell
>>> from notifications.fcm_service import fcm_service
>>> print(fcm_service._initialized)
```

**Result:**
✅ Firebase Admin SDK ready to send push notifications!

---

**Need Help?**
- Firebase Console: https://console.firebase.google.com/
- Firebase Admin SDK Docs: https://firebase.google.com/docs/admin/setup
- Python SDK Reference: https://firebase.google.com/docs/reference/admin/python
