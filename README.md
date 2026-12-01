<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=gradient&customColorList=12,20,24&height=220&section=header&text=MediLog&fontSize=80&fontColor=ffffff&animation=fadeIn&fontAlignY=38&desc=Offline%20Medicine%20Reminder%20and%20Dose%20Tracking%20App&descAlignY=60&descSize=20" alt="MediLog banner" />

### 💊 Never miss a dose. Keep your records private. Works fully offline.
### **🎓 Solo Semester Project · Made by Muhammad Aqib Tayyab**

</div>

<p>
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white" alt="SQLite" />
  <img src="https://img.shields.io/badge/Material%203-6750A4?style=for-the-badge&logo=materialdesign&logoColor=white" alt="Material 3" />
  <img src="https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android" />
</p>

<p>
  <img src="https://img.shields.io/badge/Offline-First-success?style=flat-square" alt="Offline first" />
  <img src="https://img.shields.io/badge/No%20Account-No%20Cloud-blue?style=flat-square" alt="No account, no cloud" />
  <img src="https://img.shields.io/badge/No%20Analytics-orange?style=flat-square" alt="No analytics" />
  <img src="https://img.shields.io/badge/Platform-Android%20(minSdk%2024)-green?style=flat-square" alt="Android" />
  <img src="https://img.shields.io/badge/Status-v1.0%20Working%20Build-brightgreen?style=flat-square" alt="Status" />
</p>

<p>
  <a href="https://github.com/AqibTayyab/medilog"><b>📦 Repository</b></a> ·
  <a href="#-project-overview"><b>📖 Overview</b></a> ·
  <a href="#-features"><b>✨ Features</b></a> ·
  <a href="#-demo-and-apk"><b>🎬 Demo & APK</b></a> ·
  <a href="#%EF%B8%8F-installation"><b>⚙️ Installation</b></a> ·
  <a href="#-usage"><b>🚀 Usage</b></a> ·
  <a href="#%EF%B8%8F-architecture"><b>🏗️ Architecture</b></a> ·
  <a href="#-author"><b>👤 Author</b></a>
</p>

---

> [!WARNING]
> **MediLog is a reminder and self-reporting tool — not medical advice.**
> It stores medicine schedules and dose records that *you* enter. It does not verify prescriptions or whether a medicine was actually taken, and it cannot guarantee that a notification is delivered. Follow your doctor's or pharmacist's instructions. Do not change, double, or stop a medicine because of this app.

---

## 📖 Project Overview

**MediLog** is an offline Android app that reminds you to take your medicines and keeps a private, on-device record of what you report taking. Add a medicine, pick a time and the weekdays, and at that time a notification appears with **Snooze 10 min** and **Taken** buttons.

Everything runs on the phone: **no account, no cloud, no analytics.** Built with **Flutter** and **SQLite** as a solo semester project.

---

## 🎯 The Problem

Missing or doubling a dose is easy when you take several medicines at different times, and many reminder apps need an account, an internet connection, or share your health data.

| ❌ The Challenge | ✅ How MediLog Helps |
|---|---|
| Forgetting a dose | Scheduled notifications with one-tap **Taken** and **Snooze 10 min** |
| Not sure if a dose was already taken | Each card shows a clear status line (Upcoming, Pending, Snoozed, Taken, Skipped, Overdue) |
| Health data sent to the cloud | All data stays in app-private SQLite storage on the phone |
| Reminders need internet | Works completely offline |
| Tapping a button twice by accident | Taken and Snooze are single conditional updates, so repeated taps are harmless |

---

## ✨ Features

| | Feature | Detail |
|---|---|---|
| ⏰ | **Alarm-style reminders** | Large times, on/off switch, medicine name, dose, days of the week |
| 🔔 | **Notification actions** | **Snooze 10 min** and **Taken** buttons right in the notification |
| 💊 | **Medicine manager** | Search, add, edit, archive, and a confirmed permanent delete |
| 🕘 | **Dose history** | Taken / Skipped / Unconfirmed doses, filter by medicine, undo |
| ⚙️ | **Settings** | Notification and exact-timing status, "scheduled through" date, confirmed reset of all data |
| 🧭 | **Four-tab navigation** | Reminders · Medicines · History · Settings |
| 🎨 | **Mint design** | Mint theme with text colors chosen to meet readable contrast |
| 🪪 | **Own logo** | Mint tile with a capsule and a check badge, drawn in code |
| 🔒 | **Privacy by default** | Android backup disabled, generic notification text on the lock screen, no health data in logs |
| 📴 | **Offline** | No network use in the app code |

---

## 🧩 What We Built

<details open>
<summary><b>⏰ Reminder Engine</b></summary>

- Dated one-shot notifications in a rolling **14-day window**
- Each notification carries its dose ID, so a button press maps to the exact dose
- Notification IDs are derived from the dose ID (regular `doseId*2`, snooze `doseId*2+1`)
- The window is topped up on app start, on resume, after edits, and after every notification action
- Notifications are scheduled as absolute UTC instants computed from local time
- Exact alarms are used when permitted, with an inexact fallback

</details>

<details open>
<summary><b>🛡️ Reliability and Data Safety</b></summary>

- **Taken** and **Snooze** are single conditional SQL updates, safe even when the app and the notification background isolate act at nearly the same time
- Snoozed and Overdue are derived for display and never stored; stored status is `pending`, `taken`, or `skipped`
- Foreign keys on, `UNIQUE(reminder_id, reminder_version, local_date)`, versioned migrations
- Background notification actions run in a separate isolate with their own dependencies, and never close the database

</details>

<details open>
<summary><b>🎨 Interface</b></summary>

- Material 3 interface with a mint theme and a bottom navigation bar
- Status line on every reminder card, tap for Taken / Skip / Undo
- Empty states, a scheduling banner, and a "Made by Muhammad Aqib Tayyab" credit in **Settings → About**

</details>

---

## 🛡️ Safety and Privacy Principles

> [!IMPORTANT]
> **Self-reported records only.** MediLog cannot know whether you actually swallowed a medicine. "Taken" means you pressed the button.

> [!NOTE]
> **Data storage.** Data is kept in ordinary SQLite in app-private storage and is **not encrypted** by MediLog. Android backup of the app is switched off. Use fictional data in demos and screenshots.

> [!CAUTION]
> **Reminders can be delayed by the phone.** Force-stopped apps and aggressive battery saving (common on Samsung and Xiaomi phones) can delay or block reminders. Set MediLog to **Unrestricted** in the phone's battery settings. Without the exact-alarm permission, reminders may arrive a few minutes late.

> [!TIP]
> **Finite 14-day window.** If the app is never opened and no notification is answered for 14 days, reminders stop. Opening the app tops the window up again.

---

## 🎬 Demo and APK

<div align="center">

| 📦 Item | 🔗 Link |
|---|---|
| ⬇️ **Download MediLog APK** | [Download APK from Google Drive](https://drive.google.com/drive/folders/1tX8SwTPICSBOXfgGGtGG5xjxYoIZbAmN?usp=sharing) |

</div>

### 🔐 APK Safety Notice

The APK is a semester-project build shared through Google Drive, not the Google Play Store. Android may show *"Play Protect has blocked the installation"* or *"unrecognized app"*. This does **not** automatically mean the file is unsafe, but please download the APK **only** from the link above.

### 📲 Install the APK

1. Download the APK from the Google Drive link on an Android phone.
2. Open the downloaded file.
3. If asked, allow installing apps from the browser or file manager you used.
4. If Play Protect warns you, choose **Install anyway** only if you trust the source.
5. Open **MediLog** and allow notifications if asked.
6. Set MediLog to **Unrestricted** in Settings → Apps → MediLog → Battery.

> *(Add screenshots here, using fictional demo data only.)*

---

## ⚙️ Installation

### 📋 Requirements

- Flutter SDK (built with Flutter 3.47.7, Dart 3.13.5)
- Android Studio with Android SDK Platform 36, Build-Tools 36.0.0, and NDK 28.2.13676358
- An Android phone with USB debugging (recommended; use a real phone for notification tests)

### 1️⃣ Clone the repository

```bash
git clone https://github.com/AqibTayyab/medilog.git
cd medilog
```

### 2️⃣ Install packages and check the code

```bash
flutter pub get
flutter analyze
flutter test
```

### 3️⃣ Run on a phone

```bash
flutter devices
flutter run --release
```

Use **release mode** for real checks. Debug mode is much slower on low-end phones and notification buttons behave differently.

### 4️⃣ Build an APK

```bash
flutter build apk --release --target-platform android-arm64
```

The file is created at `build/app/outputs/flutter-apk/app-release.apk`.

<details>
<summary><b>📱 Run on a physical Android phone</b></summary>

1. Enable **Developer Options** (tap Build number 7 times).
2. Enable **USB Debugging**.
3. Connect the phone by USB and accept the prompt on the phone.
4. Confirm it is listed with `flutter devices`.
5. Run `flutter run --release`.

</details>

<details>
<summary><b>🐧 Linux only: phone not detected</b></summary>

Add a udev rule for your phone's vendor ID (Samsung is `04e8`), then reload the rules and replug the phone.

</details>

---

## 🚀 Usage

<details open>
<summary><b>➕ Add a reminder</b></summary>

1. Open **Reminders** and tap **Add reminder**.
2. Choose **New medicine** (or an existing one) and enter the name and dose.
3. Pick the time and the weekdays.
4. Save. Allow notifications if Android asks.

</details>

<details open>
<summary><b>🔔 Answer a reminder</b></summary>

1. When the notification appears, press **Taken** or **Snooze 10 min**.
2. Open the app: the card shows **Taken** with the time, or **Snoozed until …**.
3. You can also tap the status line on the card for **Taken / Skip / Undo**.

</details>

<details open>
<summary><b>💊 Manage medicines and history</b></summary>

1. **Medicines** tab: search, edit, archive, or permanently delete (with confirmation).
2. **History** tab: review past doses, filter by medicine, undo a mistake.
3. **Settings** tab: check notification and exact-timing status, or reset all data.

</details>

---

## 🏗️ Architecture

### 📁 Project structure

```text
medilog/
├── lib/
│   ├── app/           # App shell, bootstrap, theme
│   ├── application/   # Coordinators, horizon service, action processor
│   ├── core/          # Clock, constants, validation, IDs, time utils
│   ├── data/          # Database service, models, repositories
│   ├── features/      # Reminders, medicines, history, settings
│   ├── platform/      # Background notification callback
│   ├── services/      # Notification gateway
│   └── ui/shared/     # Shared widgets (logo, banners, status line)
├── test/              # Pure-logic unit tests
├── docs/              # Spike checklist and test results
├── assets/branding/   # Logo
└── android/           # Android project and manifest
```

### 🧱 Technology stack

| Layer | Technology | Purpose |
|---|---|---|
| 📱 Mobile app | Flutter 3.47.7 · Dart 3.13.5 | Android UI |
| 🎨 UI framework | Material 3 | Mint-themed interface |
| 🗄️ Database | sqflite 2.4.4+2 (SQLite) | On-device storage |
| 🔔 Notifications | flutter_local_notifications 22.3.2 | Scheduled reminders with actions |
| 🕒 Time | timezone 0.11.2 | UTC instants for scheduling |
| 🛠️ Build | Android Gradle Plugin 9.1.0 · Gradle 9.3.1 | Android build (minSdk 24) |

### 🔀 Layer flow

```mermaid
flowchart TD
    A([🖥️ UI Pages]) --> B[🧠 ChangeNotifier View Models]
    B --> C[⚙️ Coordinators<br/>Reminder · Dose]
    C --> D[(🗄️ Repositories → SQLite)]
    C --> E[🔔 Notification Gateway]
    E --> F([📱 Android Scheduler])
    G[🔄 Horizon Service<br/>keeps 14-day window filled] --> D
    G --> E
    H([🔘 Notification button<br/>app may be closed]) --> I[⚡ Background callback<br/>separate isolate]
    I --> J[✅ Action Processor]
    J --> C

    style A fill:#6750A4,stroke:#4a3a7a,color:#fff
    style B fill:#1F9D78,stroke:#14785A,color:#fff
    style C fill:#F59E0B,stroke:#b45309,color:#000
    style D fill:#0EA5E9,stroke:#0369a1,color:#fff
    style E fill:#10B981,stroke:#047857,color:#fff
    style F fill:#22C55E,stroke:#15803d,color:#fff
    style G fill:#8E75B2,stroke:#5b4a7a,color:#fff
    style H fill:#6750A4,stroke:#4a3a7a,color:#fff
    style I fill:#F59E0B,stroke:#b45309,color:#000
    style J fill:#10B981,stroke:#047857,color:#fff
```

**Database tables:** `medicines`, `reminders`, `dose_logs`, `app_metadata`.

---

## 🔒 Security and Privacy

| 🔍 Concern | 🛡️ Approach |
|---|---|
| Health data leaving the phone | No account, no cloud, no analytics; the app code does not use the network |
| Cloud backup copies | Android backup is switched off (`allowBackup="false"`) |
| Lock-screen exposure | Notification visibility is private, with generic text by default |
| Data in logs | Only exception types are logged, never medicine or dose data |
| Stored data protection | Ordinary SQLite in app-private storage, **not encrypted** by MediLog |

---

## 🧪 Testing

```bash
flutter analyze
flutter test
```

Unit tests cover the pure logic: notification IDs, time utilities, and dose display status.

### ✅ Device status (honest)

| Check | Status |
|---|---|
| Builds and installs in release mode on a Samsung Galaxy A20s (Android 11) | ✅ Observed |
| Four tabs open; app starts in about 1.2 s after the first launch (Android's own launch time) | ✅ Observed |
| Reminder notification delivered | ✅ Observed |
| `flutter analyze` | ✅ 0 errors (a few minor style notes remain) |
| Snooze / Taken pressed with the app closed | ✅ Observed |
| Reboot restores pending reminders | ✅ Observed |
| Next-day delivery without opening the app | ✅ Observed |
| Battery-saving effects on other phones | ✅ Observed |

The full checklist is in [`docs/SPIKE_CHECKLIST.md`](docs/SPIKE_CHECKLIST.md) and results are recorded in [`docs/TEST_RESULTS.md`](docs/TEST_RESULTS.md). A test is marked *Not run* until it has been observed on a phone.

---

## 🗺️ Roadmap

| Version | Feature | Status |
|---|---|---|
| **v1.0** | Reminders, notification actions, medicines, history, settings | ![Working](https://img.shields.io/badge/-Working%20build-brightgreen?style=flat-square) |
| **v1.0** | Finish device verification checklist | ![In progress](https://img.shields.io/badge/-In%20progress-orange?style=flat-square) |
| **v1.1** | Encrypted local database | ![Planned](https://img.shields.io/badge/-Planned-blue?style=flat-square) |
| **v1.1** | Export history to a file the user controls | ![Planned](https://img.shields.io/badge/-Planned-blue?style=flat-square) |
| **Future** | Urdu interface and iOS version | ![Planned](https://img.shields.io/badge/-Planned-blue?style=flat-square) |

---

## 👤 Author

<div align="center">

<table>
  <tr>
    <td align="center" width="300">
      <a href="https://github.com/AqibTayyab">
        <img src="https://github.com/AqibTayyab.png" width="110" style="border-radius:50%" alt="Muhammad Aqib Tayyab" /><br />
        <b>Muhammad Aqib Tayyab</b>
      </a><br /><br />
      <a href="https://github.com/AqibTayyab"><img src="https://img.shields.io/badge/GitHub-181717?style=flat-square&logo=github&logoColor=white" alt="GitHub" /></a>
      <a href="https://www.linkedin.com/in/muhammad-aqib-tayyab-ethical-hacker/"><img src="https://img.shields.io/badge/LinkedIn-0A66C2?style=flat-square&logo=linkedin&logoColor=white" alt="LinkedIn" /></a>
    </td>
  </tr>
</table>

</div>

---

## 📄 License

This project was created as a solo semester project. No license has been chosen yet; all rights are reserved by the author until one is added.

<div align="center">

<img src="https://capsule-render.vercel.app/api?type=waving&color=gradient&customColorList=12,20,24&height=120&section=footer" alt="footer" />

**Made with ❤️ by Muhammad Aqib Tayyab · Pakistan 🇵🇰**

</div>
