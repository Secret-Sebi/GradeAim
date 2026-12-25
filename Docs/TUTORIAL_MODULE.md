# GradeAim Hinweise

Statt einer Einführung erscheinen einmalige Sprechblasen an den Stellen, um die es geht: Note hinzufügen, Note bearbeiten, Ziel, Kalender und in der Oberstufe der Wechsel zwischen Punkten und Noten.

Sie erscheinen nur bei neuen Nutzern. Wer die Schuleinrichtung beim ersten Start dieser Version schon abgeschlossen hatte, sieht sie nicht.

## Schalter

In `SchulNoten/Tutorial/TutorialFeature.swift`:

```swift
static let isOnboardingEnabled = true
```

Auf `false` setzen. Danach erscheinen keine Sprechblasen. Die übrige App bleibt unverändert.

## Dateien

- `SchulNoten/Tutorial/TutorialFeature.swift`
- `SchulNoten/Tutorial/SpeechBubbleHint.swift`
- `SchulNotenTests/TutorialFeatureTests.swift`

Anbindungen: `RootView` merkt, ob der Nutzer neu ist. Die Blasen sitzen in `HomeView`, `SubjectDetailView` und `SchoolCalendarView`.

Der Merker liegt nur in UserDefaults (`gradeaim.tutorial.eligibleForNewUser`, `gradeaim.hint.<schritt>.seen`). Er ist nicht Teil der Cloud-Synchronisation. Noten und Berechnung bleiben unverändert.
