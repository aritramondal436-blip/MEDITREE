# Maps setup (MediCare)

MediCare uses **OpenStreetMap** tiles through `flutter_map`, **Overpass API** for nearby healthcare facilities, and **Geolocator** for the user's current location.

No Google Maps API key is required.

## Data sources

- Map tiles: `https://tile.openstreetmap.org/{z}/{x}/{y}.png`
- Nearby facility search: `https://overpass-api.de/api/interpreter`
- Attribution: [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)

The app requests hospitals, clinics, pharmacies, and diagnostic/laboratory facilities within a 4 km radius. Facility results are cached for five minutes to reduce requests to the public Overpass endpoint.

## Platform setup

Location permissions are already configured:

- Android: `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, and `INTERNET` in `android/app/src/main/AndroidManifest.xml`.
- iOS: `NSLocationWhenInUseUsageDescription` in `ios/Runner/Info.plist`.

No Google Maps metadata, `MAPS_API_KEY`, or `GMS_API_KEY` is needed.

## Production notes

The public OSM tile server and Overpass instance have usage limits. For production traffic, use a dedicated tile provider and/or self-hosted Overpass instance, and keep the required attribution visible.

The map renders around Kolkata when location is unavailable or denied. If Overpass is unavailable, sample markers are shown so the UI remains usable.
