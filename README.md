# ScamShield

On-device UPI, SMS and digital-arrest scam detector for India. Reads the screen (with explicit permission), flags scams with an overlay, and explains them in regional languages.

**Status:** early scaffold, forked from Guardian-AI (Flutter UI + native Kotlin `AccessibilityService`). The detection logic still targets child-grooming and is being replaced. See [docs/ROADMAP.md](docs/ROADMAP.md) for the research, features, architecture and phases.

## Layout
- `lib/` Flutter UI (dashboard, consent, threat details, privacy scan)
- `android/app/src/main/kotlin/com/scamshield/app/` native screen reader, overlay engine, `RiskClassifier`
- `docs/ROADMAP.md` full plan

## Run (Android only)
```
flutter pub get
flutter run
```
Enable the overlay permission and the ScamShield accessibility service when prompted. The Gemini key in `RiskClassifier.kt` is a placeholder; do not commit a real key.

## Known work from the fork
See ROADMAP Addendum 2: replace the classifier, make detection on-device first, redact before any cloud call, throttle the scanner, skip password fields.
