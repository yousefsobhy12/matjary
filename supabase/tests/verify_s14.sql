-- S14 verification: the profile/address-book backend needs no
-- new migration — the S4 schema already carries everything the
-- multi-address UI uses. This script proves it read-only:
-- the label/is_default columns, the one-default-per-user
-- unique index, RLS with the owner policy, and the
-- authenticated CRUD grants on addresses plus select/update
-- on profiles. Run through the Management API query endpoint;
-- every row must read ok = true.

select 'addresses.label + is_default columns' as check_name,
       count(*) = 2 as ok
from information_schema.columns
where table_schema = 'public'
  and table_name = 'addresses'
  and column_name in ('label', 'is_default')

union all

select 'one default address per user (partial unique index)',
       count(*) = 1
from pg_indexes
where schemaname = 'public'
  and indexname = 'addresses_one_default_per_user'

union all

select 'addresses RLS enabled',
       relrowsecurity
from pg_class
where oid = 'public.addresses'::regclass

union all

select 'addresses owner policy (user_id = auth.uid())',
       count(*) = 1
from pg_policies
where schemaname = 'public'
  and tablename = 'addresses'
  and qual = '(user_id = auth.uid())'
  and with_check = '(user_id = auth.uid())'

union all

select 'authenticated CRUD on addresses',
       has_table_privilege('authenticated', 'public.addresses', 'select')
       and has_table_privilege('authenticated', 'public.addresses', 'insert')
       and has_table_privilege('authenticated', 'public.addresses', 'update')
       and has_table_privilege('authenticated', 'public.addresses', 'delete')

union all

select 'authenticated select/update on profiles',
       has_table_privilege('authenticated', 'public.profiles', 'select')
       and has_table_privilege('authenticated', 'public.profiles', 'update')

union all

select 'no account has more than one default address',
       count(*) = 0
from (
  select user_id
  from public.addresses
  where is_default
  group by user_id
  having count(*) > 1
) as duplicates;
