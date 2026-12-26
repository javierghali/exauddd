-- EXAUD KAITUN web control. Does not modify vaults.
create table public.farm_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  device_key uuid not null unique default gen_random_uuid(),
  settings jsonb not null default '{}'::jsonb check (jsonb_typeof(settings) = 'object'),
  status jsonb not null default '{}'::jsonb check (jsonb_typeof(status) = 'object'),
  seen_at timestamptz
);
create index farm_devices_user_id_idx on public.farm_devices(user_id);
alter table public.farm_devices enable row level security;
revoke all on table public.farm_devices from public, anon;
grant select, insert, update, delete on table public.farm_devices to authenticated;
create policy "farm owner" on public.farm_devices
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Privileged operation in a dedicated, non-exposed schema.
create schema exaud_farm_private;
revoke all on schema exaud_farm_private from public;
grant usage on schema exaud_farm_private to anon, authenticated;

create function exaud_farm_private.sync_device(p_key uuid, p_status jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare result jsonb;
begin
  if p_key is null then return null; end if;
  if p_status is null or pg_catalog.jsonb_typeof(p_status) <> 'object'
     or pg_catalog.length(p_status::text) > 8000 then
    p_status := '{}'::jsonb;
  end if;
  update public.farm_devices
     set status = p_status, seen_at = now()
   where device_key = p_key
  returning settings into result;
  return result;
end;
$$;
revoke all on function exaud_farm_private.sync_device(uuid, jsonb) from public, anon, authenticated;
grant execute on function exaud_farm_private.sync_device(uuid, jsonb) to anon, authenticated;

-- The REST contract is unchanged; anonymous callers need the exact device key.
create function public.farm_sync(p_key uuid, p_status jsonb)
returns jsonb
language sql
security invoker
set search_path = ''
as $$
  select exaud_farm_private.sync_device(p_key, p_status);
$$;
revoke all on function public.farm_sync(uuid, jsonb) from public, anon, authenticated;
grant execute on function public.farm_sync(uuid, jsonb) to anon, authenticated;
notify pgrst, 'reload schema';
