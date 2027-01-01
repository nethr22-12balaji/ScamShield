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

## Online features (Supabase)
Setup steps are in `supabase/README.md`. Build an APK with the online features turned on:
```
cp config/supabase.example.json config/supabase.json   # fill in project URL + publishable key (git-ignored)
scripts/build_online_apk.sh                             # → ~/Desktop/ScamShield-online.apk
```
Never commit the Gemini key, service-role key or `config/supabase.json`. The Gemini key lives only in Supabase secrets (`supabase secrets set GEMINI_API_KEY=...`).

## Status (paused, Jan 2027)
Early. Detection is rule-based and has not yet been validated on a large real-world corpus. Hindi/Tamil text needs native-speaker review.

**Working**
- Offline app: Shield banner, Pay Check (QR/UPI ID), Help Now, Scam Guide, share-to-check, en/hi/ta UI
- 66 Kotlin engine tests, 10 Flutter tests and 14 edge-function tests pass
- Supabase project is live: migration applied, `lookup_prefix` answers, direct table access is blocked by RLS
- `explain` function is deployed, with thinking turned off, fallback across Flash models, a 20 s per-call limit and error diagnostics

**Blocked: "Explain in my language"**
- Live calls time out. Every Gemini Flash model tried (2.5, 3.6, 3.7, 3.8) gave no answer within 20 s, which points at the Gemini key/project (quota, free-tier throttling or billing), not the code.
- Next: call Gemini directly with the key (curl `generateContent` on `gemini-2.5-flash`) to time it. If it is slow or errors, make a new key in a fresh AI Studio project or enable billing, re-run `supabase secrets set`, then re-test.

**To do when resuming**
1. Fix the Gemini key issue above and confirm `explain` returns 200 in Tanglish, Tamil and Hindi
2. `scripts/build_online_apk.sh` and install on a real phone
3. Phone checklist: banner on KYC/OTP/digital-arrest/link messages; Tanglish message; no banner on news or a real bank OTP; Pay Check receiving-mode QR and fake-refund name; report a number; explain in Tanglish; Call 1930 button; Tamil banner
4. Native-speaker review of Hindi/Tamil strings; maybe a Tanglish UI option
5. Build a real-world scam message corpus to measure false positives and misses
