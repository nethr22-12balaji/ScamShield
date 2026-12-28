# ScamShield

On-device protection against UPI, SMS and "digital arrest" scams in India. English, हिन्दी, தமிழ்.

## What it does
- **Shield** — with the accessibility service on, it reads on-screen text (WhatsApp, SMS, browsers, UPI apps) and shows a clear warning banner. Password fields are never read. Nothing is uploaded unless you switch on an online feature.
- **Pay Check** — scan a UPI QR or paste a UPI ID/link before paying. Flags "receive money" QR tricks, collect requests, name-vs-account mismatches, odd handles, large amounts.
- **Help Now** — step-by-step flows for "I'm being threatened (digital arrest)", "I already paid / shared my OTP" (1930, bank script, evidence list) and "I clicked a link / installed an app".
- **Scam Guide** — how each scam works and what to do.
- Share a message to ScamShield from any app, or paste it, as a fallback.
- **Languages it detects scams in:** English, Hinglish, Tanglish, Hindi script, Tamil script. News-style mentions of arrests don't trigger it; threats aimed at *you* do.
- **Phishing links:** Phisherman's lexical URL checks ported on-device (IP host, '@' trick, '//' redirect, 'https' in domain, shorteners, depth, hyphens) plus brand lookalikes, punycode and risky TLDs.
- **Optional, off by default:** community scam reports (hashed, k-anonymous lookups) and "explain in my language" via Gemini (redacted on the phone, preview before sending; English, हिन्दी, தமிழ், Tanglish, Hinglish). Backend in `supabase/`, see its README.

## Layout
- `android/app/src/main/kotlin/com/scamshield/app/` — `ScamEngine` (explainable rules), `UpiGuard`, accessibility service, warning banner, detection log (types only, never message text)
- `lib/` — Flutter UI (light, large-type, trilingual)
- `docs/ROADMAP.md` — research and plan

## Build
```
flutter pub get
flutter test test/app_smoke_test.dart   # widget tests
flutter test test/cloud_ui_test.dart --dart-define=SUPABASE_URL=http://127.0.0.1:9 --dart-define=SUPABASE_ANON_KEY=test
deno test supabase/functions/explain/   # edge function
(cd android && ./gradlew :app:testDebugUnitTest)   # engine tests
flutter build apk --release --target-platform android-arm64
```
Android 13+: after installing, allow restricted settings (App info → ⋮) before enabling the accessibility service.

## Status
Early. Detection is rule-based; not yet validated on a large real-world corpus. Hindi/Tamil text needs native-speaker review.
