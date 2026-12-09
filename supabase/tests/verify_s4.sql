-- Matjary S4 verification -- run in the Supabase dashboard SQL editor AFTER
-- the four migrations (filename order) and seed.sql.
--
-- Everything runs inside ONE transaction that ends in ROLLBACK, so the test
-- user, address, cart, order and promo code created here never persist.
-- The final SELECT lists one row per check: check_name / result / details,
-- where result is 'pass', 'fail' or 'skip'. Expect every row to pass.
-- If a statement errors unexpectedly, the transaction is aborted: run
-- `rollback;` manually, fix the cause, and re-run the whole script.
-- If the editor only displays the final ROLLBACK instead of the results
-- SELECT before it, run the script without the last line, read the results,
-- then immediately run `rollback;` yourself -- do not leave the test data
-- committed.
--
-- How auth is simulated (no real sign-up, no passwords):
--   1. As the dashboard's postgres role we insert a throwaway row directly
--      into auth.users (empty encrypted_password -- it can never log in,
--      and it is rolled back anyway). This also exercises the
--      on_auth_user_created trigger that auto-creates the profile.
--   2. `set local role authenticated` + setting the request.jwt.claims
--      GUC makes auth.uid() return that user's id, exactly as PostgREST
--      would for a real JWT. RLS policies and RPCs then behave as they do
--      for the app.
--   3. `reset role` returns to postgres for checks clients cannot run
--      (e.g. reading promo_codes), and `set local role anon` with cleared
--      claims simulates a logged-out visitor.
-- State shared between sections lives in transaction-local custom GUCs
-- (matjary.*) via set_config(..., true); results collect in a temp table.

begin;

create temp table verify_results (
  check_name text not null,
  result text not null,
  details text not null default '',
  recorded_at timestamptz not null default clock_timestamp()
) on commit drop;

-- The authenticated/anon sections below record their own results.
grant select, insert on table verify_results to anon, authenticated;

select set_config('matjary.flow_ready', 'false', true);

-- ---------------------------------------------------------------------------
-- 1. Structure: RLS, policies, seed counts, promo lockdown (as postgres)
-- ---------------------------------------------------------------------------

insert into verify_results (check_name, result, details)
select 'rls_enabled_all_tables',
       case when count(*) = 14 then 'pass' else 'fail' end,
       count(*) || '/14 tables have RLS enabled'
  from pg_class c
  join pg_namespace n on n.oid = c.relnamespace
 where n.nspname = 'public'
   and c.relrowsecurity
   and c.relname in (
     'categories', 'products', 'product_images', 'product_variants',
     'profiles', 'shipping_rates', 'addresses', 'wishlist_items',
     'cart_items', 'promo_codes', 'orders', 'order_items', 'payments',
     'delivery_tracking'
   );

insert into verify_results (check_name, result, details)
select 'policy_count',
       case when count(*) = 15 then 'pass' else 'fail' end,
       count(*) || '/15 expected policies in schema public'
  from pg_policies
 where schemaname = 'public';

insert into verify_results (check_name, result, details)
values
  ('seed_categories',
   case when (select count(*) from public.categories) > 0
        then 'pass' else 'fail' end,
   (select count(*) from public.categories) || ' categories'),
  ('seed_products',
   case when (select count(*) from public.products) > 0
        then 'pass' else 'fail' end,
   (select count(*) from public.products) || ' products'),
  ('seed_product_images',
   case when (select count(*) from public.product_images) > 0
        then 'pass' else 'fail' end,
   (select count(*) from public.product_images) || ' product images'),
  ('seed_product_variants',
   case when (select count(*) from public.product_variants) > 0
        then 'pass' else 'fail' end,
   (select count(*) from public.product_variants) || ' product variants'),
  ('seed_shipping_rates',
   case when (select count(*) from public.shipping_rates) > 0
        then 'pass' else 'fail' end,
   (select count(*) from public.shipping_rates) || ' shipping rates');

insert into verify_results (check_name, result, details)
select 'promo_codes_no_client_grants',
       case when count(*) = 0 then 'pass' else 'fail' end,
       count(*) || ' grants to public/anon/authenticated (expected 0)'
  from information_schema.role_table_grants
 where table_schema = 'public'
   and table_name = 'promo_codes'
   and grantee in ('PUBLIC', 'anon', 'authenticated');

insert into verify_results (check_name, result, details)
select 'storage_bucket_product_images',
       case when count(*) = 1 then 'pass' else 'fail' end,
       count(*) || ' public product-images bucket(s)'
  from storage.buckets
 where id = 'product-images'
   and public;

insert into verify_results (check_name, result, details)
select 'realtime_orders_and_tracking',
       case when count(*) = 2 then 'pass' else 'fail' end,
       count(*) || '/2 tables in supabase_realtime publication'
  from pg_publication_tables
 where pubname = 'supabase_realtime'
   and schemaname = 'public'
   and tablename in ('orders', 'delivery_tracking');

-- ---------------------------------------------------------------------------
-- 2. Test fixture: throwaway auth user + a real seeded product/rate +
--    a private 10% promo code (all rolled back at the end)
-- ---------------------------------------------------------------------------

do $$
declare
  v_user_id uuid := gen_random_uuid();
  v_product_id uuid;
  v_price numeric(12, 2);
  v_stock int;
  v_governorate_code text;
  v_fee numeric(12, 2);
  v_promo_code text;
begin
  perform set_config('matjary.test_user_id', v_user_id::text, true);

  insert into auth.users (
    id, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, aud, role,
    created_at, updated_at
  )
  values (
    v_user_id,
    's4-verify-' || v_user_id::text || '@example.invalid',
    '',
    now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"S4 Verify"}'::jsonb,
    'authenticated',
    'authenticated',
    now(),
    now()
  );

  insert into verify_results (check_name, result, details)
  values (
    'profile_auto_created',
    case when exists (
           select 1 from public.profiles
            where id = v_user_id and full_name = 'S4 Verify'
         ) then 'pass' else 'fail' end,
    'handle_new_user trigger created the profile row'
  );

  select p.id, p.price, p.stock
    into v_product_id, v_price, v_stock
    from public.products p
   where p.is_active and p.stock >= 2
   order by p.stock desc, p.id
   limit 1;

  select s.governorate_code, s.fee
    into v_governorate_code, v_fee
    from public.shipping_rates s
   where s.is_active
   order by s.fee, s.governorate_code
   limit 1;

  if v_product_id is null or v_governorate_code is null then
    insert into verify_results (check_name, result, details)
    values (
      'flow_setup', 'fail',
      'needs at least one active product with stock >= 2 and one active '
      || 'shipping rate (is seed.sql applied?)'
    );
    return;
  end if;

  v_promo_code := 'S4VERIFY' || upper(substr(replace(v_user_id::text, '-', ''), 1, 8));
  insert into public.promo_codes (
    code, discount_type, discount_value, min_order_amount, usage_limit, is_active
  )
  values (v_promo_code, 'percent', 10, 0, 10, true);

  perform set_config('matjary.product_id', v_product_id::text, true);
  perform set_config('matjary.price', v_price::text, true);
  perform set_config('matjary.stock_before', v_stock::text, true);
  perform set_config('matjary.governorate_code', v_governorate_code, true);
  perform set_config('matjary.shipping_fee', v_fee::text, true);
  perform set_config('matjary.promo_code', v_promo_code, true);
  perform set_config(
    'matjary.expected_discount', round(v_price * 10 / 100, 2)::text, true
  );
  perform set_config(
    'matjary.expected_total',
    (v_price - round(v_price * 10 / 100, 2) + v_fee)::text,
    true
  );
  perform set_config('matjary.flow_ready', 'true', true);

  insert into verify_results (check_name, result, details)
  values (
    'flow_setup', 'pass',
    'product price ' || v_price || ', stock ' || v_stock
      || ', shipping fee ' || v_fee || ', promo 10%'
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Authenticated flow: address + cart -> validate promo -> place_order ->
--    cancel_order -> oversell attempt must fail (as the test user)
-- ---------------------------------------------------------------------------

set local role authenticated;

select set_config(
         'request.jwt.claims',
         jsonb_build_object(
           'sub', current_setting('matjary.test_user_id'),
           'role', 'authenticated'
         )::text,
         true
       ),
       set_config(
         'request.jwt.claim.sub',
         current_setting('matjary.test_user_id'),
         true
       ),
       set_config('request.jwt.claim.role', 'authenticated', true);

insert into verify_results (check_name, result, details)
values (
  'auth_uid_simulation',
  case when auth.uid()::text = current_setting('matjary.test_user_id')
       then 'pass' else 'fail' end,
  'auth.uid() returns the test user id'
);

do $$
declare
  v_product_id uuid := current_setting('matjary.product_id', true)::uuid;
  v_price numeric := current_setting('matjary.price', true)::numeric;
  v_stock_before int := current_setting('matjary.stock_before', true)::int;
  v_expected_discount numeric :=
    current_setting('matjary.expected_discount', true)::numeric;
  v_expected_total numeric :=
    current_setting('matjary.expected_total', true)::numeric;
  v_address_id uuid;
  v_order_id uuid;
  v_is_valid boolean;
  v_discount numeric;
  v_total numeric;
  v_status text;
  v_count int;
  v_stock int;
begin
  if current_setting('matjary.flow_ready', true) <> 'true' then
    insert into verify_results (check_name, result, details)
    values ('authenticated_flow', 'skip', 'flow_setup failed; see above');
    return;
  end if;

  insert into public.addresses (
    user_id, label, recipient_name, phone, governorate_code, city, street
  )
  values (
    auth.uid(), 'S4 verify', 'S4 Verify User', '01000000000',
    current_setting('matjary.governorate_code'), 'Verify City', 'Verify Street'
  )
  returning id into v_address_id;

  insert into public.cart_items (user_id, product_id, quantity)
  values (auth.uid(), v_product_id, 1);

  select is_valid, discount_amount
    into v_is_valid, v_discount
    from public.validate_promo_code(
      current_setting('matjary.promo_code'), v_price
    );
  insert into verify_results (check_name, result, details)
  values (
    'validate_promo_code_valid',
    case when v_is_valid and v_discount = v_expected_discount
         then 'pass' else 'fail' end,
    'is_valid=' || v_is_valid || ', discount=' || v_discount
      || ' (expected ' || v_expected_discount || ')'
  );

  select is_valid, discount_amount
    into v_is_valid, v_discount
    from public.validate_promo_code('S4-NO-SUCH-CODE', v_price);
  insert into verify_results (check_name, result, details)
  values (
    'validate_promo_code_invalid',
    case when not v_is_valid and v_discount = 0
         then 'pass' else 'fail' end,
    'unknown code returns is_valid=false instead of raising'
  );

  v_order_id := public.place_order(
    v_address_id,
    'cash_on_delivery',
    current_setting('matjary.promo_code'),
    'S4 verification order'
  );

  select total, status::text into v_total, v_status
    from public.orders
   where id = v_order_id;
  insert into verify_results (check_name, result, details)
  values (
    'place_order_total',
    case when v_total = v_expected_total and v_status = 'pending'
         then 'pass' else 'fail' end,
    'total=' || v_total || ' (expected ' || v_expected_total
      || '), status=' || v_status
  );

  select count(*) into v_count
    from public.cart_items
   where user_id = auth.uid();
  insert into verify_results (check_name, result, details)
  values (
    'place_order_clears_cart',
    case when v_count = 0 then 'pass' else 'fail' end,
    v_count || ' cart rows left after ordering'
  );

  select stock into v_stock from public.products where id = v_product_id;
  insert into verify_results (check_name, result, details)
  values (
    'place_order_decrements_stock',
    case when v_stock = v_stock_before - 1 then 'pass' else 'fail' end,
    'stock ' || v_stock_before || ' -> ' || v_stock
  );

  select count(*) into v_count
    from public.payments
   where order_id = v_order_id
     and provider = 'cash_on_delivery'
     and status = 'pending'
     and amount = v_expected_total;
  insert into verify_results (check_name, result, details)
  values (
    'place_order_creates_payment',
    case when v_count = 1 then 'pass' else 'fail' end,
    v_count || ' pending cash_on_delivery payment(s) for the order total'
  );

  select count(*) into v_count
    from public.delivery_tracking
   where order_id = v_order_id and status = 'pending';
  insert into verify_results (check_name, result, details)
  values (
    'place_order_creates_tracking',
    case when v_count = 1 then 'pass' else 'fail' end,
    v_count || ' pending delivery_tracking row(s)'
  );

  perform public.cancel_order(v_order_id);

  select status::text into v_status
    from public.orders
   where id = v_order_id;
  select stock into v_stock from public.products where id = v_product_id;
  insert into verify_results (check_name, result, details)
  values (
    'cancel_order_restores_stock',
    case when v_status = 'cancelled' and v_stock = v_stock_before
         then 'pass' else 'fail' end,
    'status=' || v_status || ', stock back to ' || v_stock
  );

  select count(*) into v_count
    from public.payments
   where order_id = v_order_id and status = 'cancelled';
  insert into verify_results (check_name, result, details)
  values (
    'cancel_order_cancels_payment',
    case when v_count = 1 then 'pass' else 'fail' end,
    v_count || ' cancelled payment(s)'
  );

  -- Oversell: quantity far beyond stock must raise insufficient_stock and
  -- leave no partial order behind (the sub-block rolls back to its savepoint).
  insert into public.cart_items (user_id, product_id, quantity)
  values (auth.uid(), v_product_id, v_stock_before + 100);

  begin
    perform public.place_order(v_address_id, 'cash_on_delivery', null, null);
    insert into verify_results (check_name, result, details)
    values (
      'oversell_rejected', 'fail',
      'place_order unexpectedly succeeded beyond available stock'
    );
  exception when others then
    insert into verify_results (check_name, result, details)
    values (
      'oversell_rejected',
      case when sqlerrm like '%matjary:insufficient_stock%'
           then 'pass' else 'fail' end,
      'raised: ' || sqlerrm
    );
  end;

  delete from public.cart_items where user_id = auth.uid();
end;
$$;

reset role;

select set_config('request.jwt.claims', '', true),
       set_config('request.jwt.claim.sub', '', true),
       set_config('request.jwt.claim.role', '', true);

-- Promo usage must be back to zero after the cancel (postgres-only read).
insert into verify_results (check_name, result, details)
select 'promo_used_count_restored',
       case
         when current_setting('matjary.flow_ready', true) <> 'true' then 'skip'
         when coalesce(
                (select used_count
                   from public.promo_codes
                  where code = current_setting('matjary.promo_code', true)),
                -1
              ) = 0 then 'pass'
         else 'fail'
       end,
       'used_count returns to 0 after cancel_order';

-- ---------------------------------------------------------------------------
-- 4. Anonymous spot checks: catalog readable, private data not
-- ---------------------------------------------------------------------------

set local role anon;

do $$
declare
  v_count int;
begin
  select count(*) into v_count from public.products;
  insert into verify_results (check_name, result, details)
  values (
    'anon_reads_active_products',
    case when v_count > 0 then 'pass' else 'fail' end,
    v_count || ' active products visible to anon'
  );

  begin
    select count(*) into v_count from public.cart_items;
    insert into verify_results (check_name, result, details)
    values (
      'anon_cannot_read_cart',
      case when v_count = 0 then 'pass' else 'fail' end,
      'anon select on cart_items returned ' || v_count || ' rows'
    );
  exception
    when insufficient_privilege then
      insert into verify_results (check_name, result, details)
      values (
        'anon_cannot_read_cart', 'pass',
        'permission denied as expected (no grant for anon)'
      );
    when others then
      insert into verify_results (check_name, result, details)
      values ('anon_cannot_read_cart', 'fail', 'raised: ' || sqlerrm);
  end;

  begin
    select count(*) into v_count from public.promo_codes;
    insert into verify_results (check_name, result, details)
    values (
      'anon_cannot_read_promo_codes',
      case when v_count = 0 then 'pass' else 'fail' end,
      'anon select on promo_codes returned ' || v_count || ' rows'
    );
  exception
    when insufficient_privilege then
      insert into verify_results (check_name, result, details)
      values (
        'anon_cannot_read_promo_codes', 'pass',
        'permission denied as expected (no grant for anon)'
      );
    when others then
      insert into verify_results (check_name, result, details)
      values ('anon_cannot_read_promo_codes', 'fail', 'raised: ' || sqlerrm);
  end;
end;
$$;

reset role;

-- ---------------------------------------------------------------------------
-- Results, then throw everything away.
-- ---------------------------------------------------------------------------

select check_name, result, details
  from verify_results
 order by recorded_at, check_name;

rollback;
