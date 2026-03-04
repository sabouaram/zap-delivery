<p align="center">
  <img src="assets/zap-logo.png" alt="Zap Delivery" width="120" />
</p>

<h1 align="center">Zap Delivery</h1>

<p align="center">
  <strong>Open-source food & grocery delivery platform</strong><br/>
  Built with Flutter · Golang · Svelte · PostgreSQL · MinIO · Twilio · Firebase · Google Maps SDK
</p>

<p align="center">
  <a href="#-architecture">Architecture</a> •
  <a href="#-prerequisites">Prerequisites</a> •
  <a href="#-getting-started">Getting Started</a> •
  <a href="#-configuration">Configuration</a> •
  <a href="#-license">License</a>
</p>

---

## Screenshots

### Customer App

| Splash                                           | Login                                          | OTP                                        | Home                                         | Address                                            |
| ------------------------------------------------ | ---------------------------------------------- | ------------------------------------------ | -------------------------------------------- | -------------------------------------------------- |
| ![Splash](assets/customer/1-splash-customer.jpg) | ![Login](assets/customer/2-login-customer.jpg) | ![OTP](assets/customer/3-otp-customer.jpg) | ![Home](assets/customer/4-home-customer.jpg) | ![Address](assets/customer/5-address-customer.jpg) |

| Menu                                         | Basket                                           | Checkout                                             | Orders                                           | Profile                                             |
| -------------------------------------------- | ------------------------------------------------ | ---------------------------------------------------- | ------------------------------------------------ | --------------------------------------------------- |
| ![Menu](assets/customer/6-menu-customer.jpg) | ![Basket](assets/customer/7-basket-customer.jpg) | ![Checkout](assets/customer/8-checkout-customer.jpg) | ![Orders](assets/customer/9-orders-customer.jpg) | ![Profile](assets/customer/10-profile-customer.jpg) |

### Owner App

| Login                                    | Restaurant                                         | Menu                                   | Orders                                     |
| ---------------------------------------- | -------------------------------------------------- | -------------------------------------- | ------------------------------------------ |
| ![Login](assets/owner/1-login-owner.jpg) | ![Restaurant](assets/owner/2-restaurant-owner.jpg) | ![Menu](assets/owner/3-menu-owner.jpg) | ![Orders](assets/owner/4-orders-owner.jpg) |

### Driver App

| Login                                      | Homepage                                  | Order Details                                       | Active Orders                                       | Profile                                 |
| ------------------------------------------ | ----------------------------------------- | --------------------------------------------------- | --------------------------------------------------- | --------------------------------------- |
| ![Login](assets/driver/1-login-driver.jpg) | ![Homepage](assets/driver/2-homepage.jpg) | ![Active Orders](assets/driver/3-active-orders.jpg) | ![Order Details](assets/driver/4-active-orders.jpg) | ![Profile](assets/driver/5-profile.jpg) |

---

## Architecture

```
┌──────────────┐
│  Zap Admin   │
│ (Svelte App) │
└──────┬───────┘
       │
       │         ┌─────────────┐
       │         │ Google Maps │
       │         │     SDK     │
       │         └──────┬──────┘
       │                │
       │          ┌─────┴──────┐
       │          │            │
       │          ▼            ▼
       │   ┌──────────┐ ┌──────────┐ ┌──────────┐
       │   │ Customer │ │  Driver  │ │  Owner   │
       │   │ (Flutter)│ │ (Flutter)│ │ (Flutter)│
       │   └────┬─┬───┘ └───┬─┬───┘ └───┬─┬────┘
       │        │ │         │ │         │ │
       │        │ └────┐    │ └───┐     │ └──┐
       │        │      │    │     │     │    │
       │        │      ▼    │     ▼     │    ▼
       │        │   ┌──────────────────────────┐
       │        │   │     Firebase (FCM)       │
       │        │   └──────────────────────────┘
       │        │         │
       │        ▼         ▼
       │   ┌────────────────────┐
       └──►│     Go Backend     │
           └──┬───┬───┬───┬────┘
              │   │   │   │
    ┌─────────┘   │   │   └────────┐
    │      ┌──────┘   └─────┐      │
    ▼      ▼                ▼      ▼
┌──────┐ ┌──────┐    ┌──────┐ ┌──────┐
│Postgr│ │MinIO │    │ Fire │ │Twilio│
│ eSQL │ │      │    │ base │ │      │
└──────┘ └──────┘    └──────┘ └──────┘
```

**Key connections:**

- **Customer app** (`zap_app`) and **Driver app** (`zap_app_driver`) both integrate with **Google Maps SDK** for real-time map display, delivery tracking, and location services.
- **All three Flutter apps** (Customer, Owner, Driver) connect directly to **Firebase** for push notifications (FCM) and to the backend.
- **Zap Admin** (`zap-admin`) is a Svelte web app that communicates directly with the Go backend via API.
- The **Go Backend** handles all business logic and connects to PostgreSQL, MinIO, Firebase (server-side FCM), and Twilio.

**How driver dispatch works:**

When an order status changes to **ready for pickup**, the backend automatically dispatches push notifications (via Firebase FCM) to the nearest online drivers. The **Zap Driver** app runs a background service that continuously updates the driver's real-time location to the backend, allowing the system to determine proximity. Drivers can then accept or reject delivery requests directly from the app.

---

## Prerequisites

Before you begin, make sure you have the following installed:

| Tool                                                    | Version | Purpose                  |
| ------------------------------------------------------- | ------- | ------------------------ |
| [Flutter](https://flutter.dev/docs/get-started/install) | 3.x+    | Mobile apps              |
| [Go](https://go.dev/dl/)                                | 1.21+   | Backend API              |
| [Node.js](https://nodejs.org/)                          | 18+     | Admin panel              |
| [npm](https://www.npmjs.com/)                           | 9+      | Admin panel dependencies |
| [PostgreSQL](https://www.postgresql.org/download/)      | 14+     | Database                 |
| [MinIO](https://min.io/download)                        | Latest  | Object storage           |

You will also need accounts for:

- [Firebase](https://console.firebase.google.com/) (push notifications — used in Customer, Owner, and Driver apps)
- [Google Cloud](https://console.cloud.google.com/) (Maps SDK — used in the Customer and Driver apps)
- [Twilio](https://www.twilio.com/) (WhatsApp OTP)

---

## Getting Started

### 1. Clone the repository

```bash
git clone https://github.com/sabouaram/zap-delivery.git
cd zap-delivery
```

---

### 2. Firebase Setup

Firebase is used for push notifications (FCM) in all three Flutter apps: **Zap Customer** (`zap_app`), **Zap Owner** (`zap_app_owner`), and **Zap Driver** (`zap_app_driver`).

#### 2.1 Create a Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click **Add project** → name it (e.g., `zap-delivery`) → continue
3. Disable Google Analytics (optional) → **Create project**

#### 2.2 Register Android Apps

You need to register **three** Android apps — one for each app.

**For Zap Customer:**

1. In Firebase Console → click **Add app** → select **Android**
2. Enter the package name: `com.example.zap_app`
3. (Optional) Add a nickname: `Zap Customer`
4. Click **Register app**
5. Download `google-services.json`
6. Place it in:
   ```
   zap_app/android/app/google-services.json
   ```

**For Zap Owner:**

1. Repeat the steps above with package name: `com.example.zap_app_owner`
2. Download its own `google-services.json`
3. Place it in:
   ```
   zap_app_owner/android/app/google-services.json
   ```

**For Zap Driver:**

1. Repeat the steps above with package name: `com.example.zap_app_driver`
2. Download its own `google-services.json`
3. Place it in:
   ```
   zap_app_driver/android/app/google-services.json
   ```

#### 2.3 Register iOS Apps

**For Zap Customer:**

1. In Firebase Console → click **Add app** → select **iOS**
2. Enter the Bundle ID: `com.example.zapApp`
3. Click **Register app**
4. Download `GoogleService-Info.plist`
5. Place it in:
   ```
   zap_app/ios/Runner/GoogleService-Info.plist
   ```

**For Zap Owner:**

1. Repeat with Bundle ID: `com.example.zapAppOwner`
2. Download its own `GoogleService-Info.plist`
3. Place it in:
   ```
   zap_app_owner/ios/Runner/GoogleService-Info.plist
   ```

**For Zap Driver:**

1. Repeat with Bundle ID: `com.example.zapAppDriver`
2. Download its own `GoogleService-Info.plist`
3. Place it in:
   ```
   zap_app_driver/ios/Runner/GoogleService-Info.plist
   ```

#### 2.4 Enable Cloud Messaging

1. In Firebase Console → go to **Project Settings** → **Cloud Messaging** tab
2. Ensure **Firebase Cloud Messaging API (V1)** is enabled
3. For iOS: Upload your **APNs Authentication Key** (.p8 file):
   - Go to [Apple Developer](https://developer.apple.com/account/resources/authkeys/list) → Keys → create a new key with **Apple Push Notifications service (APNs)**
   - Download the `.p8` file
   - In Firebase → Project Settings → Cloud Messaging → **APNs Authentication Key** → Upload

#### 2.5 Generate Firebase Admin SDK Key (for Backend)

1. In Firebase Console → **Project Settings** → **Service accounts** tab
2. Click **Generate new private key** → download the JSON file
3. Rename it to `firebase-admin-sdk.json`
4. Place it in your backend directory:
   ```
   zap-app-backend/firebase-admin-sdk.json
   ```

---

### 3. Google Maps SDK Setup

Google Maps is used in both the **Zap Customer** (`zap_app`) and **Zap Driver** (`zap_app_driver`) apps for real-time map display, delivery tracking, and location services.

#### 3.1 Get an API Key

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select your existing Firebase project
3. Navigate to **APIs & Services** → **Library**
4. Enable the following APIs:
   - **Maps SDK for Android**
   - **Maps SDK for iOS**
5. Go to **APIs & Services** → **Credentials**
6. Click **Create Credentials** → **API Key**
7. **Restrict your key** (highly recommended):
   - For Android: restrict by package name + SHA-1 fingerprint
   - For iOS: restrict by iOS bundle identifier

#### 3.2 Configure Android

You need to add the Google Maps API key to **both** the Customer and Driver apps.

**For `zap_app` (Customer App)** — edit `zap_app/android/app/src/main/AndroidManifest.xml`:

```xml
<manifest ...>
  <application ...>
    <!-- Add inside <application> tag -->
    <meta-data
      android:name="com.google.android.geo.API_KEY"
      android:value="YOUR_ANDROID_MAPS_API_KEY" />
  </application>
</manifest>
```

**For `zap_app_driver` (Driver App)** — edit `zap_app_driver/android/app/src/main/AndroidManifest.xml`:

```xml
<manifest ...>
  <application ...>
    <!-- Add inside <application> tag -->
    <meta-data
      android:name="com.google.android.geo.API_KEY"
      android:value="YOUR_ANDROID_MAPS_API_KEY" />
  </application>
</manifest>
```

#### 3.3 Configure iOS

**For `zap_app` (Customer App)** — edit `zap_app/ios/Runner/AppDelegate.swift`:

```swift
@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("YOUR_IOS_MAPS_API_KEY")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

**For `zap_app_driver` (Driver App)** — edit `zap_app_driver/ios/Runner/AppDelegate.swift`:

```swift
@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("YOUR_IOS_MAPS_API_KEY")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

Also add location permission strings to `ios/Runner/Info.plist` for **both** apps:

For `zap_app` (Customer):

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>We need your location to show nearby restaurants and track deliveries.</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>We need your location to track deliveries in the background.</string>
```

For `zap_app_driver` (Driver) — see [Section 4.2](#42-ios-configuration) below.

---

### 4. Driver App — Background Location Service Setup

The **Zap Driver** app (`zap_app_driver`) uses a background service to continuously send the driver's real-time location to the backend. This allows the system to dispatch orders to the nearest available drivers.

#### 4.1 Android Configuration

The Android manifest for the driver app (`zap_app_driver/android/app/src/main/AndroidManifest.xml`) must include the following permissions and service declaration:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:tools="http://schemas.android.com/tools">

  <!-- Internet Permission -->
  <uses-permission android:name="android.permission.INTERNET"/>

  <!-- Location Permissions -->
  <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
  <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
  <uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION"/>

  <!-- Notifications (Android 13+) -->
  <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>

  <!-- Foreground Service Permissions -->
  <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
  <uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION"/>
  <uses-permission android:name="android.permission.WAKE_LOCK"/>
  <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"/>

  <application
    android:label="Zap Driver"
    android:name="${applicationName}"
    android:icon="@mipmap/ic_launcher">

    <!-- Google Maps API Key -->
    <meta-data
      android:name="com.google.android.geo.API_KEY"
      android:value="YOUR_MAPS_API_KEY"/>

    <!-- Firebase default notification channel -->
    <meta-data
      android:name="com.google.firebase.messaging.default_notification_channel_id"
      android:value="orders"/>

    <activity
      android:name=".MainActivity"
      android:exported="true"
      android:launchMode="singleTop"
      android:theme="@style/LaunchTheme"
      android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
      android:hardwareAccelerated="true"
      android:windowSoftInputMode="adjustResize">
      <meta-data
        android:name="io.flutter.embedding.android.NormalTheme"
        android:resource="@style/NormalTheme"/>
      <intent-filter>
        <action android:name="android.intent.action.MAIN"/>
        <category android:name="android.intent.category.LAUNCHER"/>
      </intent-filter>
    </activity>

    <!-- Background Service for location tracking -->
    <service
      android:name="id.flutter.flutter_background_service.BackgroundService"
      android:foregroundServiceType="location"
      tools:replace="android:foregroundServiceType"/>

    <meta-data
      android:name="flutterEmbedding"
      android:value="2"/>

  </application>
</manifest>
```

#### 4.2 iOS Configuration

For the driver app to track location in the background on iOS, you need to configure several things:

**1. Enable Background Modes in Xcode:**

Open `zap_app_driver/ios/Runner.xcworkspace` in Xcode, then:

1. Select the **Runner** target → **Signing & Capabilities** tab
2. Click **+ Capability** → add **Background Modes**
3. Enable the following:
   - **Location updates**
   - **Background fetch**
   - **Remote notifications**

**2. Add location permission strings to `Info.plist`:**

Edit `zap_app_driver/ios/Runner/Info.plist` and add the following keys:

```xml
<!-- Location permissions -->
<key>NSLocationWhenInUseUsageDescription</key>
<string>We need your location to dispatch nearby delivery orders to you.</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>We need your location in the background to keep receiving delivery orders while the app is minimized.</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>We need your location in the background to keep receiving delivery orders while the app is minimized.</string>

<!-- Background modes -->
<key>UIBackgroundModes</key>
<array>
  <string>location</string>
  <string>fetch</string>
  <string>remote-notification</string>
</array>
```

**3. Important notes for iOS background location:**

- Apple requires a clear justification for background location access. When submitting to the App Store, explain that the driver app needs continuous location to receive nearby delivery dispatch requests.
- iOS will show a blue status bar indicator when the app is using location in the background.
- Test thoroughly on a real device — the iOS simulator does not accurately simulate background location behavior.

---

### 5. Twilio Setup (WhatsApp OTP)

Twilio is used for login phone verification.

#### 5.1 Create a Twilio Account

1. Sign up at [twilio.com](https://www.twilio.com/)
2. From your [Twilio Console](https://console.twilio.com/), note:
   - **Account SID** (starts with `AC...`)
   - **Auth Token**

Update the backend `config.yaml` with these values.

#### 5.2 Set Up WhatsApp Sandbox (Development)

1. In Twilio Console → **Messaging** → **Try it Out** → **Send a WhatsApp message**
2. Follow the instructions to join the sandbox (send the join code from your phone)
3. Note the sandbox WhatsApp number (e.g., `whatsapp:+14155238886`)

#### 5.3 For Production

1. Apply for a **Twilio WhatsApp Business Profile**
2. Register your own phone number
3. Get approved message templates
4. Update the `whatsapp_from` in your backend config `config.yaml`

---

### 6. MinIO Setup (Object Storage)

MinIO is used to store restaurant images and menu item photos.

#### 6.1 Run MinIO

**Install directly:** follow [MinIO Quickstart](https://min.io/docs/minio/linux/index.html)

#### 6.2 Access MinIO Console

- Open `http://localhost:9001`
- Login with `minioadmin` / `minioadmin`
- Make sure MinIO is accessible to the apps and is running at least in the same network or publicly accessible.

---

### 7. Database Setup

```bash
# Create the PostgreSQL database
psql -U postgres -c "CREATE DATABASE zapdb;"
```

Install Atlas for migration:

```bash
curl -sSf https://atlasgo.sh | sh
```

When running the backend with `go run cmd/main.go`, the migration will be applied automatically — make sure the `atlas` command is accessible in your PATH.

The database schema includes the following tables: `accounts`, `restaurants`, `menu_categories`, `menu_items`, `orders`, `order_items`, `fcm`, `addresses`, `banners`, `driver_locations`, and `order_dispatches`.

---

### 8. Creating an Owner Account & Restaurant

Owner accounts are managed by the admin directly in the database. There is no self-registration for owners — the **Zap Owner** app only has a sign-in screen (no sign-up).

> **Important:** The app expects **one shop per owner account**. Each owner account should be linked to a single restaurant/shop. If you need multiple shops, create separate owner accounts for each.

#### 8.1 Create an Owner Account

Insert a new record into the `accounts` table with `type = 'restaurant'`:

```sql
INSERT INTO accounts (type, signin_type, full_name, phone_number, activation_code, confirmed)
VALUES ('restaurant', 'normal', 'Owner Name', '+96176436778', '106579', true);
```

| Field             | Description                                                               |
| ----------------- | ------------------------------------------------------------------------- |
| `type`            | Must be `restaurant` for owner accounts                                   |
| `signin_type`     | Use `normal` for phone/passcode login                                     |
| `full_name`       | Display name of the owner                                                 |
| `phone_number`    | The phone number used to log in (with country code, e.g., `+96176436778`) |
| `activation_code` | Acts as the **OTP/passcode** — 6 digits (e.g., `106579`)                  |
| `confirmed`       | Set to `true` so the owner can log in immediately                         |

#### 8.2 Create a Restaurant for the Owner

After creating the owner account, get the account `id`:

```sql
SELECT id, full_name FROM accounts WHERE type = 'restaurant';
```

Then insert a restaurant:

```sql
INSERT INTO restaurants (owner_id, name, address, latitude, longitude, phone_number, type, is_open)
VALUES (
  1,                          -- owner_id: the account ID from step 8.1
  'Pizza Palace',             -- restaurant name
  '123 Main Street',          -- address
  36.7525,                    -- latitude
  3.0420,                     -- longitude
  '+213555123456',            -- restaurant contact number
  'restaurant',               -- type (see available types below)
  true                        -- is_open: accepting orders
);
```

**Available shop types:** `restaurant`, `grocery`, `pharmacy`, `tobacco`, `drinks`, `bakery`, `butchery`

#### 8.3 Login to the Owner App

Once both records are created, the owner can log in to the **Zap Owner** app (`zap_app_owner`) using their phone number and the activation code (OTP).

After logging in, the owner can manage their menu, view incoming orders, and update order statuses from the app.

#### 8.4 Quick Setup Example

Complete example — create an owner with a grocery store:

```sql
-- 1. Create the owner account
INSERT INTO accounts (type, signin_type, full_name, phone_number, activation_code, confirmed)
VALUES ('restaurant', 'normal', 'Ahmed Market', '+96171234567', '654321', true);

-- 2. Get the owner's ID
SELECT id FROM accounts WHERE phone_number = '+96171234567';
-- Returns id = 2

-- 3. Create the grocery store
INSERT INTO restaurants (owner_id, name, address, latitude, longitude, type, is_open)
VALUES (2, 'Ahmed Fresh Market', '45 Rue Didouche Mourad', 36.7538, 3.0588, 'grocery', true);
```

---

### 9. Backend Configuration

Copy the example config and fill in your credentials:

```bash
cd zap-app-backend
nano config.yaml
```

Edit `config.yaml`:

```yaml
storage:
  db:
    type: postgresql
    postgresql:
      host: 0.0.0.0
      user: postgres
      schema: public
      database: zapdb
      password: your_secure_password # ← Change this!
      port: 5432
    tables:
      accounts: accounts
      menu_categories: menu_categories
      menu_items: menu_items
      order_items: order_items
      orders: orders
      restaurants: restaurants
      fcm: fcm
      deliveries: deliveries
      addresses: addresses
      banners: banners
      driver_locations: driver_locations
      order_dispatches: order_dispatches

price-rate-km: 0.25 # Delivery price per kilometer
max-drivers-distance: 45 # Max distance (km) to search for drivers
restaurants-radius: 25 # Search radius in km for restaurants

admin:
  token: 'AEF0928FHCXIW9' # Must match VITE_API_TOKEN in zap-admin/.env
  owner-id: 555
  fqdn: http://localhost:5173 # Must match the URL where zap-admin is running (for CORS)

session:
  duration-minutes: 1 # Session duration in minutes

twilio:
  account_sid: ACxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
  auth_token: your_auth_token_here
  whatsapp_from: 'whatsapp:+14155238886'

minio:
  access-key: 'minioadmin'
  secret-key: 'minioadmin' # ← Change in production!
  region: 'us-east-1'
  endpoint: http://localhost:9000 # Should be accessible from apps

server:
  type: http
  listen: 0.0.0.0:8080
```

> **Important — Admin & CORS configuration:** The `admin.token` in `config.yaml` **must match** the `VITE_API_TOKEN` in `zap-admin/.env`, and the `admin.fqdn` **must match** the URL where the admin panel is running (default `http://localhost:5173`). Mismatched values will cause authentication failures or CORS errors.

---

### 10. RSA Key Pair Setup (Changing / Rotating Keys)

The backend uses an RSA key pair for session token signing and verification. The keys are located at:

```
zap-app-backend/runtime/private.key    # RSA private key (used to sign tokens)
zap-app-backend/runtime/public.pem     # RSA public key (used to verify tokens)
```

#### 10.1 Generate a New RSA Key Pair

To replace the existing keys with a new pair, run the following commands:

```bash
cd zap-app-backend/runtime

# Generate a new 4096-bit RSA private key
openssl genpkey -algorithm RSA -out private.key -pkeyopt rsa_keygen_bits:4096

# Extract the corresponding public key
openssl rsa -pubout -in private.key -out public.pem
```

#### 10.2 Verify the New Keys

```bash
# Check that the private key is valid
openssl rsa -in private.key -check -noout

# View the public key
cat public.pem
```

You should see output like:

```
RSA key ok
```

And the public key will look like:

```
-----BEGIN PUBLIC KEY-----
MIICIjANBgkqhkiG9w0BAQEFAAOC...
...
-----END PUBLIC KEY-----
```

---

### 11. Run the Project

#### Start the Backend

```bash
cd zap-app-backend
go mod download
go run cmd/main.go
```

#### Start the Customer App

> Note: backend API URL should be specified in `utils/constants.dart`

```bash
cd zap_app
flutter pub get
flutter run
```

#### Start the Owner App

> Note: backend API URL should be specified in `utils/constants.dart`

```bash
cd zap_app_owner
flutter pub get
flutter run
```

#### Start the Driver App

> Note: backend API URL should be specified in `utils/constants.dart`

```bash
cd zap_app_driver
flutter pub get
flutter run
```

#### Start the Admin Panel

The admin panel (`zap-admin`) is a Svelte-based web application built with Vite.

**1. Configure the environment:**

Create or edit the `.env` file in `zap-admin/`:

```env
VITE_API_URL=http://localhost:8080
VITE_API_TOKEN=AEF0928FHCXIW9
```

| Variable         | Description                                                     |
| ---------------- | --------------------------------------------------------------- |
| `VITE_API_URL`   | The URL where the Go backend is running                         |
| `VITE_API_TOKEN` | Must match the `admin.token` value in the backend `config.yaml` |

> **Important:** Make sure `admin.fqdn` in the backend `config.yaml` is set to the URL where the admin panel will be running (default `http://localhost:5173` for dev, or your production URL). This is required for CORS to work correctly.

**2. Install dependencies and run:**

```bash
cd zap-admin
npm install

# Development
npm run dev

# Production build
npm run build
npm run preview
```

The admin panel will be available at `http://localhost:5173` by default in development mode.

---
