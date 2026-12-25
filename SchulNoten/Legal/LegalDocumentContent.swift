import Foundation

enum LegalDocumentKind: String, Identifiable, CaseIterable {
    case privacy
    case impressum

    var id: String { rawValue }
}

enum LegalDocumentContent {
    static func title(for kind: LegalDocumentKind, language: AppLanguage) -> String {
        switch kind {
        case .privacy:
            return localized("legal.privacy", language)
        case .impressum:
            return localized("legal.impressum", language)
        }
    }

    static func body(for kind: LegalDocumentKind, language: AppLanguage) -> String {
        switch kind {
        case .privacy:
            return language == .en ? privacyEN : privacyDE
        case .impressum:
            return language == .en ? impressumEN : impressumDE
        }
    }

    private static func localized(_ key: String, _ language: AppLanguage) -> String {
        LocalizationCatalog.localized(key, language: language)
    }

    // MARK: - Datenschutzerklärung (DE)

    private static let privacyDE = """
    Datenschutzerklärung für GradeAim

    Stand: 1. September 2026

    Hinweis: Diese Datenschutzerklärung beschreibt die technische Funktionsweise der App GradeAim (iOS) zum Zeitpunkt des Stands. Sie ersetzt keine individuelle Rechtsberatung. Die endgültige rechtliche Verantwortung liegt beim Betreiber der App.

    1. Verantwortlicher / Betreiber

    Jan Khudaida
    Georg-Kerschensteiner-Straße 16
    81829 München
    Deutschland
    E-Mail: jan.khairi@icloud.com

    Jan Khudaida ist Betreiber und Verantwortlicher der App GradeAim. Es besteht keine Firma, GmbH, UG oder andere juristische Person hinter der App.

    Kontakt für datenschutzrechtliche Anfragen: jan.khairi@icloud.com

    2. Überblick

    GradeAim ist eine kostenlose iOS-App zur Verwaltung von Schulnoten. Die App ist derzeit ohne Werbung, ohne In-App-Käufe, ohne Benutzerkonto, ohne Registrierung, ohne Login und ohne Passwort.

    Es werden durch den Betreiber keine Analytics-, Tracking-, Werbe- oder Crash-Reporting-Dienste eingesetzt. Es findet keine automatische Übermittlung von Nutzerdaten an den Betreiber statt.

    Der Betreiber betreibt keinen eigenen Server, keine eigene Datenbank, kein Backend, keine Cloud-Datenbank, kein CloudKit und keine iCloud-Synchronisierung.

    3. Welche Daten werden verarbeitet?

    Unterscheidung zwischen freiwillig eingegebenen Daten und technisch auf dem Gerät verarbeiteten Daten:

    a) Von dir freiwillig eingegebene Daten (lokal gespeichert, nicht an den Betreiber übermittelt)

    Du entscheidest selbst, welche Informationen du eingibst. Es besteht keine Pflicht, personenbezogene Daten einzugeben, damit die grundlegenden Funktionen der App genutzt werden können.

    Beispiele für freiwillig eingegebene Inhalte:
    • Schulnoten und Leistungsdaten
    • Fächer, Kurse und Gewichtungen
    • Schul- und Profilangaben (z. B. Bundesland, Schulname, Jahrgangsstufe, Schuljahr, persönliches Ziel)
    • Kalendertermine, Fehlzeiten und Stundenplan
    • Abi-Prüfungsdaten
    • Benachrichtigungseinstellungen

    Je nach Inhalt können diese Angaben personenbezene sein (z. B. wenn du einen Schulnamen oder ein persönliches Ziel eingibst, das Rückschlüsse auf dich zulässt). Der Betreiber erhält diese lokal gespeicherten Daten nicht.

    b) Technisch auf dem Gerät verarbeitete Daten (nicht an den Betreiber übermittelt)

    • App-Daten in der lokalen Datei „schulnoten_data.json“ (App-Dokumente auf deinem iPhone)
    • Widget-Vorschaudaten in der App-Group „group.com.schulnoten.shared“ (nur zwischen der App und der Widget-Erweiterung auf demselben Gerät)
    • Optionale lokale Benachrichtigungen auf Basis deiner Termine (kein Push-Server des Betreibers)
    • Kurzzeitige Verarbeitung von Kamerabildern beim QR-Import
    • Kurzzeitige Verarbeitung von Fotos beim Zeugnis-Import (Texterkennung über Apple Vision, ausschließlich auf dem Gerät)

    c) Keine Erhebung durch den Betreiber

    GradeAim übermittelt keine Nutzerdaten an den Betreiber. Es gibt kein Firebase, kein Google Analytics, kein Sentry, kein Crashlytics, kein eigenes Analytics-System, kein Tracking, keine Nutzerprofile und keine Werbeprofile.

    4. Kein Benutzerkonto

    GradeAim benötigt kein Benutzerkonto. Es gibt keine Registrierung, keinen Login, kein Passwort und keine Anmeldung über Apple, Google oder andere Anbieter. Die App funktioniert vollständig ohne Benutzerkonto.

    5. Zwecke der Verarbeitung

    • Bereitstellung der App-Funktionen (Notenverwaltung, Kalender, Stundenplan, Abi-Bereich, Widget)
    • Lokale Erinnerungen zu Terminen (sofern du Benachrichtigungen erlaubst)
    • Import von Zeugnisdaten aus von dir ausgewählten Fotos (OCR auf dem Gerät)
    • Geräteübergreifende Datenübernahme auf deinen Wunsch (siehe Abschnitt 6)

    Rechtsgrundlage (sofern personenbezogene Daten betroffen sind): Art. 6 Abs. 1 lit. b DSGVO (Nutzung der App) und Art. 6 Abs. 1 lit. a DSGVO (Einwilligungen, z. B. Kamera, Fotos, Benachrichtigungen, lokales Netzwerk).

    6. Datenübertragung per QR-Code (keine Server des Betreibers)

    Unter „Daten synchronisieren“ kannst du deine lokal gespeicherten App-Daten von einem iPhone auf ein anderes iPhone übertragen. Dabei werden keine Server des Betreibers verwendet. Die Daten werden nicht über die Infrastruktur des Betreibers übertragen oder dort gespeichert.

    Technisch gibt es zwei Modi (implementiert in der App):

    • Inline-Modus: Bei kleineren Datenmengen enthält der QR-Code verschlüsselte Übertragungsdaten (Präfix „GAIM1:“). Die Daten werden im QR-Code kodiert und vom anderen Gerät per Kamera gescannt.
    • Peer-Modus: Bei größeren Datenmengen enthält der QR-Code einen Übertragungscode und Schlüssel. Der eigentliche Datenblock wird zusätzlich direkt zwischen den Geräten über Apple MultipeerConnectivity im lokalen Netzwerk übertragen (Bonjour-Dienst „gradeaimsync“). Dafür ist die Berechtigung „Lokales Netzwerk“ erforderlich. Auch hier werden keine Server des Betreibers genutzt.

    Verschlüsselung: Die App-Daten werden vor der Übertragung komprimiert und mit AES-256-GCM (Apple CryptoKit) verschlüsselt. MultipeerConnectivity nutzt zusätzlich die von Apple vorgesehene Session-Verschlüsselung.

    Die Übertragung erfolgt nur, wenn du sie aktiv startest. Der Betreiber kann diese Übertragung weder mitlesen noch speichern.

    7. iOS-Berechtigungen

    Die App fordert nur Berechtigungen an, die für die jeweilige Funktion erforderlich sind:

    • Kamera: zum Scannen des GradeAim-QR-Codes beim Datenimport
    • Fotos: zum Auswählen von Zeugnisbildern für den Import
    • Lokales Netzwerk: für den Peer-Modus der Datensynchronisation zwischen nahegelegenen Geräten
    • Benachrichtigungen: für optionale lokale Terminerinnerungen (kein Remote-Push durch den Betreiber)

    8. Speicherdauer und Löschung

    Deine Daten verbleiben auf dem Gerät, bis du sie in der App löschst oder die App deinstallierst. In GradeAim kannst du alle lokalen Daten über „App zurücksetzen“ entfernen.

    9. Weitergabe an Dritte

    Der Betreiber gibt keine von dir eingegebenen App-Inhalte an Dritte weiter.

    Apple stellt als Plattformbetreiber die iOS-Infrastruktur bereit (App Store, Betriebssystem). Apple kann hierfür eigene Datenverarbeitungen vornehmen; diese unterliegt den Datenschutzbestimmungen von Apple.

    In der App sind keine Drittanbieter-Analytics-, Werbe-, Tracking- oder Crash-Reporting-SDKs integriert. Nach Prüfung des Projekts sind keine externen Open-Source-Bibliotheken oder fremden SDKs eingebunden.

    10. Nutzung durch Minderjährige

    GradeAim kann auch von Schülerinnen und Schülern genutzt werden. Es gibt kein Benutzerkonto beim Betreiber und keine automatische Datenübermittlung an den Betreiber.

    Wenn Minderjährige personenbezogene Angaben in die App eingeben, sollten Erziehungsberechtigte die Nutzung begleiten. Ob besondere Anforderungen (z. B. nach Art. 8 DSGVO) gelten, ist im Einzelfall nicht eindeutig feststellbar und sollte im Zweifel rechtlich geprüft werden.

    11. Deine Rechte nach der DSGVO

    Soweit die DSGVO anwendbar ist, hast du insbesondere Rechte auf Auskunft, Berichtigung, Löschung, Einschränkung der Verarbeitung, Widerspruch und Datenübertragbarkeit.

    Da der Betreiber keinen Zugriff auf deine lokal gespeicherten App-Inhalte hat, können viele Anfragen nur durch die Verwaltung der Daten auf deinem Gerät erfüllt werden.

    Kontakt für Anfragen an den Verantwortlichen: jan.khairi@icloud.com

    12. Änderungen dieser Datenschutzerklärung

    Diese Datenschutzerklärung kann bei Funktionsänderungen der App angepasst werden. Es gilt die in der App angezeigte Fassung mit dem genannten Stand. Bei wesentlichen Änderungen wird die aktualisierte Fassung in der App bereitgestellt.

    13. Keine Werbung (aktueller Stand)

    Derzeit ist keine Werbung in GradeAim integriert. Wird später Werbung hinzugefügt, müssen Datenschutzerklärung, App-Store-Angaben und gegebenenfalls Einwilligungen erneut geprüft und angepasst werden.
    """

    // MARK: - Privacy Policy (EN)

    private static let privacyEN = """
    Privacy Policy for GradeAim

    Last updated: 1 September 2026

    Note: This privacy policy describes the technical behaviour of the GradeAim iOS app as of the date above. It does not replace individual legal advice. Final legal responsibility lies with the app operator.

    1. Controller / Operator

    Jan Khudaida
    Georg-Kerschensteiner-Straße 16
    81829 Munich
    Germany
    Email: jan.khairi@icloud.com

    Jan Khudaida is the operator and controller of GradeAim. There is no company, GmbH, UG, or other legal entity behind the app.

    Contact for privacy inquiries: jan.khairi@icloud.com

    2. Overview

    GradeAim is a free iOS app for managing school grades. The app currently has no advertising, no in-app purchases, no user account, no registration, no login, and no password.

    The operator uses no analytics, tracking, advertising, or crash-reporting services. User data is not automatically transmitted to the operator.

    The operator operates no server, database, backend, cloud database, CloudKit, or iCloud sync.

    3. What data is processed?

    a) Data you enter voluntarily (stored locally, not transmitted to the operator)

    You decide what information to enter. You are not required to enter personal data to use the basic features.

    Examples: grades, subjects, school/profile details, calendar events, absences, timetable, A-level exam data, notification settings.

    This may be personal data depending on content. The operator does not receive it.

    b) Data processed on the device (not transmitted to the operator)

    • Local file “schulnoten_data.json”
    • Widget data in app group “group.com.schulnoten.shared” (same device only)
    • Optional local notifications
    • Temporary camera processing for QR import
    • Temporary photo processing for report card OCR (Apple Vision, on device)

    c) No collection by the operator

    No Firebase, Google Analytics, Sentry, Crashlytics, custom analytics, tracking, user profiles, or ad profiles.

    4. No user account

    No registration, login, password, or sign-in via Apple, Google, or others. The app works fully without an account.

    5. Purposes of processing

    • Providing app features (grade management, calendar, timetable, A-level section, widget)
    • Local event reminders (if you allow notifications)
    • Importing report card data from photos you select (on-device OCR)
    • Device-to-device transfer at your request (see section 6)

    Legal bases (GDPR): Art. 6(1)(b) GDPR (use of the app) and Art. 6(1)(a) GDPR (consents for camera, photos, notifications, local network).

    6. QR code transfer (no operator servers)

    Under “Sync data” you can transfer locally stored app data from one iPhone to another. No operator servers are used.

    • Inline mode: encrypted data in QR code (prefix “GAIM1:”), scanned by camera.
    • Peer mode: QR contains key/code; payload sent via MultipeerConnectivity on local network (Bonjour “gradeaimsync”). Local Network permission required.

    AES-256-GCM encryption (CryptoKit) plus MultipeerConnectivity session encryption. Transfer only when you start it. The operator cannot read or store it.

    7. iOS permissions

    Camera (QR scan), Photos (report card import), Local Network (peer sync), Notifications (local reminders only, no remote push by the operator).

    8. Retention and deletion

    Data stays on device until deleted in app (“Reset app”) or uninstall.

    9. Sharing with third parties

    The operator does not share your content with third parties. Apple provides the iOS platform under its own privacy policy. No third-party analytics, advertising, tracking, or crash-reporting SDKs.

    10. Minors

    May be used by students including minors. There is no user account with the operator. Guardians should supervise where appropriate.

    11. Your rights (GDPR)

    Access, rectification, erasure, restriction, objection, portability.

    Because the operator has no access to locally stored app content, many requests can only be fulfilled on your device.

    Contact: jan.khairi@icloud.com

    12. Changes

    Updated version shown in app under More → Legal with date above applies.

    13. No advertising (current status)

    No advertising currently integrated in GradeAim.
    """

    // MARK: - Impressum (DE)

    private static let impressumDE = """
    Impressum

    Angaben gemäß § 5 TMG bzw. § 18 Abs. 2 MStV (soweit anwendbar)

    Jan Khudaida
    Georg-Kerschensteiner-Straße 16
    81829 München
    Deutschland
    E-Mail: jan.khairi@icloud.com

    Verantwortlich für den Inhalt nach § 18 Abs. 2 MStV:
    Jan Khudaida, Anschrift wie oben

    App
    GradeAim (iOS)

    Betreiber
    Jan Khudaida ist Betreiber der App GradeAim. Es besteht keine Firma, GmbH, UG oder andere juristische Person hinter der App.

    Rechtlicher Hinweis

    Die Angaben in diesem Impressum wurden nach bestem Wissen zusammengestellt. Je nach Art und Umfang der Veröffentlichung können weitere rechtliche Angaben erforderlich sein.

    Sollten sich aufgrund der konkreten Nutzung oder Veröffentlichung der App zusätzliche gesetzliche Anforderungen ergeben, werden diese entsprechend ergänzt.
    """

    // MARK: - Impressum (EN)

    private static let impressumEN = """
    Legal Notice / Imprint

    Information pursuant to § 5 TMG and § 18 (2) MStV (where applicable)

    Jan Khudaida
    Georg-Kerschensteiner-Straße 16
    81829 Munich
    Germany
    Email: jan.khairi@icloud.com

    Responsible for content pursuant to § 18 (2) MStV:
    Jan Khudaida, address as above

    App
    GradeAim (iOS)

    Operator
    Jan Khudaida is the operator of GradeAim. There is no company or other legal entity behind the app.

    Legal notice

    The information in this imprint has been compiled to the best of our knowledge. Depending on the type and scope of publication, additional legal information may be required.

    If additional statutory requirements arise due to the specific use or publication of the app, they will be added accordingly.
    """
}
