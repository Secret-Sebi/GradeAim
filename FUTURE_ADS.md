# FUTURE_ADS.md – Hinweis bei Werbe-Integration

**Stand:** 25. August 2026

## Aktueller Stand

GradeAim enthält **keine Werbung** und **keine Werbe-SDKs**. Die Datenschutzerklärung beschreibt diesen Zustand — **Werbung darf dort nicht als bereits vorhanden dargestellt werden.**

---

## Wenn später Werbung integriert wird

Vor Veröffentlichung einer Version **mit Werbung** müssen mindestens folgende Punkte **erneut geprüft und angepasst** werden:

1. **Verwendetes Werbe-SDK** (Name, Anbieter, Version)
2. **Welche Daten das SDK verarbeitet** (laut Anbieter-Dokumentation)
3. **Welche Daten an den Werbeanbieter übertragen werden**
4. **Apple App Privacy Angaben** in App Store Connect
5. **Datenschutzerklärung** (`PRIVACY_POLICY.md` + In-App-Text)
6. **Gegebenenfalls Einwilligungen** (z. B. nach DSGVO/ePrivacy)
7. **Gegebenenfalls App Tracking Transparency (ATT)** und `NSUserTrackingUsageDescription`
8. **Gegebenenfalls weitere Anforderungen des Werbeanbieters** (Consent Management, SKAdNetwork, …)
9. **Third-Party-Lizenzen**, falls das SDK OSS-Komponenten enthält
10. **Privacy Manifests** des Werbe-SDKs

---

## Apple-spezifisch

- [User Privacy and Data Use](https://developer.apple.com/app-store/user-privacy-and-data-use/)
- Privacy Nutrition Labels müssen Werbe-/Tracking-Praktiken widerspiegeln

---

**Keine Rechtsberatung — nur Entwickler-Checkliste.**
