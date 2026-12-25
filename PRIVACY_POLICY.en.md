# Privacy Policy for GradeAim

**Last updated:** 1 September 2026

This privacy policy applies to the iOS app **GradeAim** (bundle identifier: SchulNoten).

---

## 1. Controller / Operator

**Jan Khudaida**  
Georg-Kerschensteiner-Straße 16  
81829 Munich  
Germany  

Email: [jan.khairi@icloud.com](mailto:jan.khairi@icloud.com)

Jan Khudaida is the operator and controller of GradeAim. There is no company, GmbH, UG, or other legal entity behind the app.

**Contact for privacy inquiries:** jan.khairi@icloud.com

---

## 2. Overview

GradeAim is a free iOS app for managing school grades. The app currently has no advertising, no in-app purchases, no user account, no registration, no login, and no password.

The operator uses no analytics, tracking, advertising, or crash-reporting services. User data is not automatically transmitted to the operator.

The operator operates no server, database, backend, cloud database, CloudKit, or iCloud sync.

---

## 3. What data is processed?

### a) Data you enter voluntarily (stored locally, not transmitted to the operator)

You decide what information to enter. You are not required to enter personal data to use the basic features.

Examples:

- School grades and performance data
- Subjects, courses, and weightings
- School and profile details (federal state, school name, grade level, school year, personal goal)
- Calendar events, absences, timetable
- A-level exam data
- Notification settings

Depending on content, this may be personal data. The operator does not receive it.

### b) Data processed on the device (not transmitted to the operator)

- Local file `schulnoten_data.json` (app documents on your device)
- Widget data in app group `group.com.schulnoten.shared` (app and widget on the same device only)
- Optional local notifications based on your events (no push server operated by the developer)
- Temporary camera processing for QR import
- Temporary photo processing for report card import (Apple Vision OCR, on device only)

### c) No collection by the operator

GradeAim does not transmit user data to the operator. There is no Firebase, Google Analytics, Sentry, Crashlytics, custom analytics, tracking, user profiles, or ad profiles.

---

## 4. No user account

There is no registration, login, password, or sign-in via Apple, Google, or other providers. The app works fully without a user account.

---

## 5. Purposes of processing

- Providing app features (grade management, calendar, timetable, A-level section, widget)
- Local event reminders (if you allow notifications)
- Importing report card data from photos you select (on-device OCR)
- Device-to-device transfer at your request (see section 6)

**Legal bases (GDPR):** Art. 6(1)(b) GDPR (use of the app) and Art. 6(1)(a) GDPR (consents for camera, photos, notifications, local network).

---

## 6. QR code transfer (no operator servers)

Under “Sync data” you can transfer locally stored app data from one iPhone to another. No operator servers are used.

| Mode | Function |
|------|----------|
| **Inline** | Encrypted data in the QR code (`GAIM1:`), scanned by camera |
| **Peer** | QR contains key/transfer ID; payload additionally sent via MultipeerConnectivity on the local network (Bonjour `gradeaimsync`) |

Encryption: AES-256-GCM (Apple CryptoKit) plus MultipeerConnectivity session encryption.

Transfer only starts when you initiate it. The operator cannot read or store it.

---

## 7. iOS permissions

| Permission | Purpose |
|------------|---------|
| Camera | Scan QR code for data import |
| Photos | Select report card images |
| Local Network | Peer mode for data sync |
| Notifications | Local event reminders |

---

## 8. Retention and deletion

Your data stays on the device until you delete it in the app or uninstall the app. In GradeAim you can remove all local data via “Reset app”.

---

## 9. Sharing with third parties

The operator does not share your app content with third parties.

Apple provides the iOS platform (App Store, operating system). Apple may process data under its own privacy policy.

No third-party analytics, advertising, tracking, or crash-reporting SDKs are integrated in the app.

---

## 10. Minors

GradeAim may be used by students, including minors. There is no user account with the operator and no automatic data transmission to the operator. Guardians should supervise use where appropriate.

---

## 11. Your rights (GDPR)

Where GDPR applies, you have rights of access, rectification, erasure, restriction, objection, and data portability.

**Contact:** jan.khairi@icloud.com

Because the operator has no access to your locally stored app content, many requests can only be fulfilled by managing data on your device.

---

## 12. Changes

This privacy policy may be updated when app features change. The version with the date above applies. Updated versions are available in the app under **More → Legal**.

---

## 13. No advertising (current status)

No advertising is currently integrated in GradeAim.
