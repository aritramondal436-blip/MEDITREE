# MEDI-TREE

**A Flutter-based healthcare companion app for discovering nearby care, booking services, and managing appointments and reports** — organized as a clean, scalable repository with a dedicated frontend workspace.

---

## 1. Overview

MEDI-TREE (MediCare) is a cross-platform Flutter application focused on everyday healthcare access. It provides a polished mobile/web UI for:

- Browsing healthcare services and care categories
- Finding nearby facilities on a map (OpenStreetMap)
- Requesting ambulance-related services
- Booking appointments and pharmacy orders
- Viewing reports, notifications, and profile details
- Authentication flows (login, sign up, forgot password)

> **Project status:** Frontend Flutter application is implemented. `backend/`, `data/`, `infra/`, `scripts/`, and `tests/` are reserved for future expansion.

---

## 2. Repository Structure

```text
MEDI-TREE/
├── backend/                  # Reserved for future backend/API services
├── data/                     # Reserved for datasets/fixtures
├── docs/                     # Project documentation
│   └── MAPS_SETUP.md         # Map/location configuration notes
├── frontend/                 # Flutter application (Android, iOS, Web)
│   ├── android/              # Android platform project
│   ├── ios/                  # iOS platform project
│   ├── web/                  # Web platform assets
│   ├── assets/               # Images and static assets
│   ├── lib/                  # Dart application source
│   │   ├── core/             # App state, theme, models, data
│   │   ├── screens/          # Feature screens and flows
│   │   ├── services/         # External/service integrations (e.g. OSM)
│   │   ├── utils/            # Utilities (map environment/config)
│   │   └── widgets/          # Reusable UI components
│   ├── test/                 # Flutter widget/unit tests
│   ├── pubspec.yaml          # Flutter dependencies and assets
│   ├── pubspec.lock          # Locked dependency versions
│   └── analysis_options.yaml # Dart/Flutter lint configuration
├── infra/                    # Reserved for infrastructure/IaC
├── scripts/                  # Reserved for utility scripts
├── tests/                    # Reserved for cross-cutting/e2e tests
├── .gitignore
├── LICENSE
└── README.md
```

---

## 3. Tech Stack

- **Framework:** Flutter (Dart)
- **Platforms:** Android, iOS, Web
- **Maps/Location:** `flutter_map`, `latlong2`, `geolocator` (OpenStreetMap-based)
- **Networking/Utilities:** `http`, `url_launcher`
- **Linting:** `flutter_lints`

---

## 4. Prerequisites

Install the following before running the project:

- **Flutter SDK** (compatible with Dart SDK `^3.13.3` as defined in `frontend/pubspec.yaml`)
  - Verify: `flutter --version`
- **Dart SDK** (bundled with Flutter)
  - Verify: `dart --version`
- **Platform toolchain** (as needed): Android Studio / Android SDK, Xcode (macOS, for iOS), Chrome (for web)
  - Verify setup: `flutter doctor`

---

## 5. Run Locally

```bash
# 1. Clone the repository
git clone https://github.com/<your-org>/MEDI-TREE.git
cd MEDI-TREE

# 2. Move into the Flutter app
cd frontend

# 3. Install dependencies
flutter pub get

# 4. Run the app (pick a connected device or emulator)
flutter run
```

### Run on Web (Chrome)

```bash
cd frontend
flutter run -d chrome
```

---

## 6. Configuration

- Map/location behavior uses OpenStreetMap services. See [`docs/MAPS_SETUP.md`](docs/MAPS_SETUP.md) for map-related setup and notes.
- Platform-specific configuration lives under `frontend/android/`, `frontend/ios/`, and `frontend/web/`.

---

## 7. Development & Verification

Run these from the `frontend/` directory:

```bash
# Static analysis
flutter analyze

# Run tests
flutter test

# Format code
dart format .
```

---

## 8. Documentation

- [docs/MAPS_SETUP.md](docs/MAPS_SETUP.md) — map and location setup notes

---

## 9. License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.
