-- EXAUD KAITUN: kontrol farming dari web.
-- Jalankan SEKALI di Supabase > SQL Editor. Tidak menyentuh tabel vault.
create table if not exists public.farm_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  device_key uuid not null unique default gen_random_uuid(),
  settings jsonb not null default '{}'::jsonb,
  status jsonb not null default '{}'::jsonb,
  seen_at timestamptz
);
alter table public.farm_devices enable row level security;
revoke all on table public.farm_devices from anon;
grant select, insert, update, delete on table public.farm_devices to authenticated;

drop policy if exists "farm owner" on public.farm_devices;
create policy "farm owner" on public.farm_devices
  for all to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Dipakai script di HP: hanya bisa membaca setelan dan menulis status
-- untuk SATU perangkat yang kuncinya cocok.
create or replace function public.farm_sync(p_key uuid, p_status jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare result jsonb;
begin
  if p_status is null or length(p_status::text) > 8000 then
    p_status := '{}'::jsonb;
  end if;
  update public.farm_devices
     set status = p_status, seen_at = now()
   where device_key = p_key
  returning settings into result;
  return result;
end
$$;
revoke all on function public.farm_sync(uuid, jsonb) from public;
grant execute on function public.farm_sync(uuid, jsonb) to anon, authenticated;
