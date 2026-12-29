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
No Docker needed. From the repo root:
```
npx supabase login
npx supabase link --project-ref <your-project-ref>          # asks for the database password
npx supabase db push --remote                               # creates tables + functions (without --remote, newer CLIs target a local Docker DB)
npx supabase secrets set GEMINI_API_KEY=<your key> --project-ref <your-project-ref>   # optional: GEMINI_MODEL=<model id>
npx supabase functions deploy explain --use-api --no-verify-jwt --project-ref <your-project-ref>
```
Then copy `config/supabase.example.json` to `config/supabase.json` (git-ignored), fill in the project URL and the publishable/anon key, and run `scripts/build_online_apk.sh`.

Never commit the Gemini key or the service-role/secret key.

## Known gaps
- Device IDs are self-generated, so a determined abuser can create many. Next step: Play Integrity attestation in an edge function before accepting reports.
- Appeals are stored but need a human to review and set `resolved = true`.
