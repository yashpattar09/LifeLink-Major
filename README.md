# LifeLink

> Smart health monitoring, always on.

LifeLink is a Flutter-based mobile application that provides real-time health monitoring through ESP32 wearable hardware integration. It tracks heart rate, blood oxygen saturation (SpO₂), and detects falls — with AI-powered health report analysis and emergency SOS capabilities.

---

## Features

- **Real-time Vitals** — Heart rate (BPM) and SpO₂ monitoring via ESP32 over Firebase Realtime Database
- **Fall Detection** — Automatic fall alerts with push notifications and a dedicated alert screen
- **AI Health Reports** — Upload medical reports (PDF/image) and get AI-powered summaries via Gemini 2.5 Flash, with multilingual support
- **Medication Reminders** — Schedule and persist medication reminders with local notifications
- **Emergency SOS** — One-tap emergency alert with contact information
- **Health Analytics** — Visualized trends for heart rate and SpO₂ over time
- **Background Monitoring** — Foreground service keeps health monitoring active when the app is minimized
- **Medical Report Storage** — Save AI summaries to your Firebase profile for doctor access
- **PDF Export** — Download AI health summaries as PDF to your device
- **Text-to-Speech** — Read-aloud AI summaries with multilingual TTS support

---

## Tech Stack

| Layer | Technology |
|-------|------------|
| Framework | Flutter 3.x (Dart ^3.5.0) |
| State Management | Provider |
| Backend | Firebase Auth, Firestore, Realtime Database |
| AI | Google Gemini 2.5 Flash (`google_generative_ai`) |
| Notifications | `flutter_local_notifications` v21 |
| Local Storage | `shared_preferences` |
| PDF | `pdf` + `open_filex` |
| TTS | `flutter_tts` |
| Hardware | ESP32 with MAX30102 (HR + SpO₂) + MPU6050 (fall detection) |

---

## Project Structure

```
lib/
├── core/              # App colors, text styles, constants
├── models/            # Data models (health data, user profile, notifications)
├── providers/         # State management (auth, health, profile, report, notification)
├── screens/
│   ├── home/          # Home dashboard with live vitals
│   ├── analytics/     # Heart rate & SpO₂ charts
│   ├── health_report/ # AI report analysis screen
│   ├── reminder/      # Medication reminders
│   ├── emergency/     # Emergency SOS screen
│   ├── fall_alert/    # Fall detection alert
│   ├── notifications/ # In-app notifications list
│   ├── profile/       # User profile & saved reports
│   ├── landing/       # Onboarding landing screen
│   └── auth/          # Sign in / Sign up
├── services/
│   └── notification_service.dart  # System + in-app notifications
└── widgets/           # Reusable UI components
```

---

## Team

| Branch | Member |
|--------|--------|
| `yash` | Yash Pattar |
| `shambavi` | Shambavi |
| `spoorti` | Spoorti |
| `vaishnavi` | Vaishnavi |

---

## Setup

1. Clone the repository:
   ```bash
   git clone https://github.com/yashpattar09/LifeLink-Major.git
   cd LifeLink-Major
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Configure Firebase:
   - Add `google-services.json` to `android/app/`
   - Add your Gemini API key to `lib/core/constants.dart`

4. Run the app:
   ```bash
   flutter run
   ```

---

## Hardware

The ESP32 firmware reads sensor data and pushes it to Firebase Realtime Database at `/health_data`. The Flutter app listens in real time via Firebase streams.

- **MAX30102** — Heart rate and SpO₂
- **MPU6050** — Accelerometer for fall detection

---

*Built for health, designed for life.*
