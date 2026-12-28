# ScamShield backend (Supabase)

Optional. The app works fully offline; these power the two opt-in online features.

| Piece | What it does |
|---|---|
| `migrations/…_community_reports.sql` | `reports` + `appeals` tables (RLS on, no direct access), `report_entity`, `lookup_prefix`, `appeal_entity` functions. Rate limit: 20 reports/device/day. One vote per device per identifier. Reports older than 180 days stop counting. |
| `functions/explain` | Gemini proxy for "explain in my language". Key stays server-side. |

## Privacy model
- The phone hashes identifiers: `sha256("scamshield:v1:<kind>:<value>")`. Raw numbers, UPI IDs and links are never sent.
- Lookups send only the first 5 hex characters of that hash. The server returns every hash with that prefix and the phone finds its own match, so the server can't tell which number you checked.
- AI explanations: text is redacted on the phone (phones, UPI IDs, emails, codes, account numbers, URL paths), and the user sees exactly what is sent first.

## Setup
```
supabase link --project-ref <your-project-ref>
supabase db push
supabase secrets set GEMINI_API_KEY=<your key>       # optional: GEMINI_MODEL=<model id>
supabase functions deploy explain
```
Build the app with your project URL and anon (public) key:
```
flutter build apk --release --target-platform android-arm64 \
  --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<anon key>
```
Never commit the Gemini key or the service-role key.

## Known gaps
- Device IDs are self-generated, so a determined abuser can create many. Next step: Play Integrity attestation in an edge function before accepting reports.
- Appeals are stored but need a human to review and set `resolved = true`.
