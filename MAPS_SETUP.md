# Google Maps setup (MediCare)

The app uses **Google Maps** (`google_maps_flutter`) + **Google Places Nearby Search** (`http`) + **Geolocator** for the home “Nearby healthcare” map.

## 1) Get an API key
1. Create/select a project in Google Cloud Console.
2. Enable these APIs:
   - **Maps SDK for Android**
   - **Maps SDK for iOS**
   - **Places API** (used for nearby hospitals/clinics/pharmacies/diagnostic centres)
3. Create an API key.

## 2) Restrict the key (do this before use)
- **Application restrictions** (create separate keys per platform if preferred):
  - Android: restrict to package `com.healthcare.emergency_app` + your SHA-1 signing cert fingerprint(s).
  - iOS: restrict to your iOS bundle identifier.
- **API restrictions**: limit the key to only *Maps SDK for Android*, *Maps SDK for iOS*, and *Places API*.
- **Never commit real keys to GitHub.**

## 3) Add the key locally

### Android (already wired via manifest placeholder)
Edit `android/local.properties` (this file is gitignored) and set:
```properties
MAPS_API_KEY=YOUR_GOOGLE_MAPS_ANDROID_API_KEY_HERE
```
The key is injected into `AndroidManifest.xml` as `${MAPS_API_KEY}` by `android/app/build.gradle.kts`.

### iOS
Edit `ios/Runner/Info.plist` and set:
```xml
<key>GMS_API_KEY</key>
<string>YOUR_GOOGLE_MAPS_IOS_API_KEY_HERE</string>
```
`AppDelegate.swift` reads this value and calls `GMSServices.provideAPIKey(...)`. For team setups, prefer injecting via xcconfig/build settings instead of storing a real key in a tracked plist.

### Runtime (Places fetch)
Nearby facilities are fetched from the Places web API and read the key from a dart-define:
```bash
flutter run --dart-define=MAPS_API_KEY=YOUR_GOOGLE_MAPS_ANDROID_OR_SHARED_KEY_HERE
```
(Use a key permitted for Places API; apply HTTP/referrer/app restrictions as appropriate for your deployment.)

## 4) Notes
- The map shows the **user’s current location** (runtime permission prompt) and **real facility markers** from Places.
- “Directions” opens Google Maps navigation to the selected facility.
- If the key is missing, the map still renders around a default location and shows sample markers plus a setup message.
