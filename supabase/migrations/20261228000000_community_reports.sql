-- ScamShield community scam reports.
-- Privacy: the app never sends a raw phone number / UPI ID / link. It sends
--   ident_hash  = sha256("scamshield:v1:<kind>:<normalised identifier>")
--   device_hash = sha256(random per-install id)
-- Lookups send only the first 5 hex chars of the hash (k-anonymity); matching happens on the phone.

create table if not exists public.reports (
  id          bigint generated always as identity primary key,
  kind        text not null check (kind in ('phone', 'upi', 'url')),
  ident_hash  text not null check (ident_hash ~ '^[0-9a-f]{64}$'),
  category    text not null default 'other'
              check (category in ('upi_trick', 'kyc', 'digital_arrest', 'otp', 'job_lottery', 'investment', 'other')),
  device_hash text not null check (device_hash ~ '^[0-9a-f]{64}$'),
  created_at  timestamptz not null default now(),
  unique (kind, ident_hash, device_hash)          -- one vote per device per identifier
);

create index if not exists reports_kind_prefix on public.reports (kind, left(ident_hash, 5));
create index if not exists reports_device_time on public.reports (device_hash, created_at);

-- No direct table access for app users: everything goes through the two functions below.
alter table public.reports enable row level security;

-- Disputes from people who think their number/ID was wrongly reported.
create table if not exists public.appeals (
  id          bigint generated always as identity primary key,
  kind        text not null check (kind in ('phone', 'upi', 'url')),
  ident_hash  text not null check (ident_hash ~ '^[0-9a-f]{64}$'),
  note        text check (char_length(note) <= 500),
  created_at  timestamptz not null default now(),
  resolved    boolean not null default false
);
alter table public.appeals enable row level security;

create or replace function public.report_entity(p_kind text, p_hash text, p_category text, p_device text)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  recent int;
begin
  select count(*) into recent
  from reports
  where device_hash = lower(p_device) and created_at > now() - interval '1 day';

  if recent >= 20 then
    return json_build_object('ok', false, 'error', 'rate_limited');
  end if;

  insert into reports (kind, ident_hash, category, device_hash)
  values (p_kind, lower(p_hash), coalesce(p_category, 'other'), lower(p_device))
  on conflict (kind, ident_hash, device_hash) do nothing;

  return json_build_object('ok', true);
end;
$$;

create or replace function public.lookup_prefix(p_kind text, p_prefix text)
returns table (ident_hash text, reporters bigint, top_category text, last_seen timestamptz)
language sql
stable
security definer
set search_path = public
as $$
  select r.ident_hash,
         count(distinct r.device_hash) as reporters,
         mode() within group (order by r.category) as top_category,
         max(r.created_at) as last_seen
  from reports r
  where r.kind = p_kind
    and char_length(p_prefix) = 5
    and left(r.ident_hash, 5) = lower(p_prefix)
    and r.created_at > now() - interval '180 days'      -- old reports decay
    and not exists (                                     -- resolved appeals clear an entry
      select 1 from appeals a
      where a.kind = r.kind and a.ident_hash = r.ident_hash and a.resolved
    )
  group by r.ident_hash;
$$;

create or replace function public.appeal_entity(p_kind text, p_hash text, p_note text)
returns json
language sql
security definer
set search_path = public
as $$
  insert into appeals (kind, ident_hash, note) values (p_kind, lower(p_hash), left(p_note, 500))
  returning json_build_object('ok', true);
$$;

revoke all on function public.report_entity(text, text, text, text) from public;
revoke all on function public.lookup_prefix(text, text) from public;
revoke all on function public.appeal_entity(text, text, text) from public;
grant execute on function public.report_entity(text, text, text, text) to anon, authenticated;
grant execute on function public.lookup_prefix(text, text) to anon, authenticated;
grant execute on function public.appeal_entity(text, text, text) to anon, authenticated;
