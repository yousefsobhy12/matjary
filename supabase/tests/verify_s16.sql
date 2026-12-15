-- Matjary S16 verification -- run AFTER migration
-- 20261215180001_security_hardening.sql.
-- One transaction ending in ROLLBACK: nothing persists, no
-- real user data is touched. Expect every row to say 'pass'.
--
-- This is the cross-user access audit: a guest, then a second
-- signed-in user, try to read and write the first user's
-- addresses, orders, cart, wishlist, profile and payments,
-- forge catalog/payment writes, and drive the order RPCs
-- against an order that is not theirs. Every attempt must
-- fail or see nothing. Auth is simulated like verify_s4.sql
-- (throwaway auth.users rows + request.jwt.claims).

begin;

create temp table verify_s16_results (
  check_name text not null,
  result text not null,
  details text not null default ''
) on commit drop;

grant select, insert on table verify_s16_results
  to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Structure (as postgres)
-- ---------------------------------------------------------------------------

insert into verify_s16_results (check_name, result, details)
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

insert into verify_s16_results (check_name, result, details)
select 'policy_count_public',
       case when count(*) = 15 then 'pass' else 'fail' end,
       count(*) || '/15 expected policies in schema public'
  from pg_policies
 where schemaname = 'public';

insert into verify_s16_results (check_name, result, details)
select 'no_storage_object_policies',
       case when count(*) = 0 then 'pass' else 'fail' end,
       count(*) || ' storage.objects policies (public bucket '
         || 'serves files; listing/writing stays closed)'
  from pg_policies
 where schemaname = 'storage';

insert into verify_s16_results (check_name, result, details)
select 'bucket_limits',
       case when file_size_limit = 2097152
             and allowed_mime_types @> array['image/webp']
             and not (allowed_mime_types @> array['text/html'])
            then 'pass' else 'fail' end,
       'file_size_limit=' || coalesce(file_size_limit::text, 'null')
         || ', mime=' || coalesce(array_to_string(allowed_mime_types, ','),
                                  'null')
  from storage.buckets
 where id = 'product-images';

insert into verify_s16_results (check_name, result, details)
values
  ('normalize_not_executable_by_clients',
   case when not has_function_privilege(
              'anon', 'public.normalize_search_text(text)', 'execute')
         and not has_function_privilege(
              'authenticated', 'public.normalize_search_text(text)',
              'execute')
        then 'pass' else 'fail' end,
   'anon/authenticated cannot execute normalize_search_text'),
  ('rpcs_authenticated_only',
   case when has_function_privilege(
              'authenticated',
              'public.place_order(uuid, public.payment_method, text, text)',
              'execute')
         and not has_function_privilege(
              'anon',
              'public.place_order(uuid, public.payment_method, text, text)',
              'execute')
         and not has_function_privilege(
              'anon', 'public.cancel_order(uuid)', 'execute')
         and not has_function_privilege(
              'anon', 'public.abandon_unpaid_order(uuid)', 'execute')
         and not has_function_privilege(
              'anon', 'public.simulate_courier_step(uuid)', 'execute')
         and not has_function_privilege(
              'anon', 'public.validate_promo_code(text, numeric)',
              'execute')
        then 'pass' else 'fail' end,
   'order RPCs execute for authenticated only, never anon'),
  ('input_bound_constraints',
   case when (
          select count(*) from pg_constraint
           where conname in (
             'cart_items_quantity_bounded',
             'profiles_full_name_bounded',
             'addresses_street_bounded',
             'orders_notes_bounded'
           )
        ) = 4
        then 'pass' else 'fail' end,
   'quantity/profile/address/order-notes bounds exist'),
  ('future_tables_no_client_defaults',
   case when not exists (
          select 1
            from pg_default_acl d
           where d.defaclrole = 'postgres'::regrole
             and d.defaclnamespace = 'public'::regnamespace
             and d.defaclobjtype = 'r'
             and array_to_string(d.defaclacl, ' ')
                   ~ '(anon|authenticated)='
        )
        then 'pass' else 'fail' end,
   'future postgres tables inherit no anon/authenticated '
     || 'privileges');

-- ---------------------------------------------------------------------------
-- Fixture (as postgres): user A with data, user B with none.
-- ---------------------------------------------------------------------------

do $$
declare
  v_a_id uuid := gen_random_uuid();
  v_b_id uuid := gen_random_uuid();
  v_category_id uuid;
  v_product_id uuid;
  v_address_id uuid;
  v_order_id uuid;
begin
  insert into auth.users (id, email)
  values (v_a_id, 's16-verify-a@example.com'),
         (v_b_id, 's16-verify-b@example.com');

  insert into public.categories (slug, name_ar, name_en)
  values ('s16-verify-cat', 'تجربة', 'Verify')
  returning id into v_category_id;

  insert into public.products (
    category_id, slug, name_ar, name_en,
    description_ar, description_en, price, stock
  ) values (
    v_category_id, 's16-verify-product', 'منتج', 'Product',
    'وصف', 'Description', 100, 10
  ) returning id into v_product_id;

  insert into public.shipping_rates (
    governorate_code, name_ar, name_en, fee,
    min_delivery_days, max_delivery_days
  ) values ('s16-verify-gov', 'تجربة', 'Verify', 50, 1, 2)
  on conflict (governorate_code) do nothing;

  insert into public.addresses (
    user_id, recipient_name, phone, governorate_code, city,
    street, latitude, longitude, is_default
  ) values (
    v_a_id, 'Owner A', '01012345678', 's16-verify-gov',
    'Nasr City', 'Owner Street', 30.060000, 31.250000, true
  ) returning id into v_address_id;

  insert into public.cart_items (user_id, product_id, variant_id, quantity)
  values (v_a_id, v_product_id, null, 2);

  insert into public.wishlist_items (user_id, product_id)
  values (v_a_id, v_product_id);

  insert into public.orders (
    user_id, status, payment_method, subtotal, discount_amount,
    shipping_fee, total, shipping_address
  ) values (
    v_a_id, 'pending', 'cash_on_delivery', 100, 0, 50, 150,
    jsonb_build_object('latitude', 30.06, 'longitude', 31.25)
  ) returning id into v_order_id;

  insert into public.order_items (
    order_id, product_id, product_name_ar, product_name_en,
    unit_price, quantity, line_total
  ) values (v_order_id, v_product_id, 'منتج', 'Product', 100, 1, 100);

  insert into public.payments (order_id, provider, method, status, amount)
  values (v_order_id, 'cash_on_delivery', 'cash_on_delivery',
          'pending', 150);

  insert into public.delivery_tracking (order_id, status)
  values (v_order_id, 'pending');

  perform set_config('matjary.s16_a_id', v_a_id::text, true);
  perform set_config('matjary.s16_b_id', v_b_id::text, true);
  perform set_config('matjary.s16_product_id', v_product_id::text, true);
  perform set_config('matjary.s16_address_id', v_address_id::text, true);
  perform set_config('matjary.s16_order_id', v_order_id::text, true);
end;
$$;

-- ---------------------------------------------------------------------------
-- Guest (anon): catalog yes, user data and writes no.
-- ---------------------------------------------------------------------------

set local role anon;

select set_config('request.jwt.claims', '{"role":"anon"}', true),
       set_config('request.jwt.claim.sub', '', true),
       set_config('request.jwt.claim.role', 'anon', true);

do $$
declare
  v_count int;
begin
  select count(*) into v_count from public.products;
  insert into verify_s16_results values (
    'guest_reads_catalog',
    case when v_count > 0 then 'pass' else 'fail' end,
    v_count || ' active products visible to a guest');

  begin
    perform 1 from public.addresses limit 1;
    insert into verify_s16_results values (
      'guest_cannot_read_addresses', 'fail', 'select succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'guest_cannot_read_addresses', 'pass', 'permission denied');
  end;

  begin
    perform 1 from public.orders limit 1;
    insert into verify_s16_results values (
      'guest_cannot_read_orders', 'fail', 'select succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'guest_cannot_read_orders', 'pass', 'permission denied');
  end;

  begin
    perform 1 from public.profiles limit 1;
    insert into verify_s16_results values (
      'guest_cannot_read_profiles', 'fail', 'select succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'guest_cannot_read_profiles', 'pass', 'permission denied');
  end;

  begin
    perform 1 from public.promo_codes limit 1;
    insert into verify_s16_results values (
      'guest_cannot_read_promo_codes', 'fail', 'select succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'guest_cannot_read_promo_codes', 'pass', 'permission denied');
  end;

  begin
    update public.products set price = 1
     where id = current_setting('matjary.s16_product_id')::uuid;
    insert into verify_s16_results values (
      'guest_cannot_write_prices', 'fail', 'update succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'guest_cannot_write_prices', 'pass', 'permission denied');
  end;

  begin
    perform public.place_order(
      current_setting('matjary.s16_address_id')::uuid,
      'cash_on_delivery', null, null);
    insert into verify_s16_results values (
      'guest_cannot_place_order', 'fail', 'rpc succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'guest_cannot_place_order', 'pass', 'permission denied');
  end;
end;
$$;

reset role;

-- ---------------------------------------------------------------------------
-- User B: user A's data is invisible and untouchable.
-- ---------------------------------------------------------------------------

set local role authenticated;

select set_config(
         'request.jwt.claims',
         jsonb_build_object(
           'sub', current_setting('matjary.s16_b_id'),
           'role', 'authenticated'
         )::text, true),
       set_config('request.jwt.claim.sub',
                  current_setting('matjary.s16_b_id'), true),
       set_config('request.jwt.claim.role', 'authenticated', true);

do $$
declare
  v_a_id uuid := current_setting('matjary.s16_a_id')::uuid;
  v_address_id uuid := current_setting('matjary.s16_address_id')::uuid;
  v_order_id uuid := current_setting('matjary.s16_order_id')::uuid;
  v_product_id uuid := current_setting('matjary.s16_product_id')::uuid;
  v_count int;
  v_rows int;
begin
  select count(*) into v_count from public.addresses
   where user_id = v_a_id;
  insert into verify_s16_results values (
    'other_user_addresses_invisible',
    case when v_count = 0 then 'pass' else 'fail' end,
    v_count || ' of A''s addresses visible to B');

  select count(*) into v_count from public.orders where user_id = v_a_id;
  insert into verify_s16_results values (
    'other_user_orders_invisible',
    case when v_count = 0 then 'pass' else 'fail' end,
    v_count || ' of A''s orders visible to B');

  select count(*) into v_count from public.order_items
   where order_id = v_order_id;
  insert into verify_s16_results values (
    'other_user_order_items_invisible',
    case when v_count = 0 then 'pass' else 'fail' end,
    v_count || ' of A''s order items visible to B');

  select count(*) into v_count from public.payments
   where order_id = v_order_id;
  insert into verify_s16_results values (
    'other_user_payments_invisible',
    case when v_count = 0 then 'pass' else 'fail' end,
    v_count || ' of A''s payments visible to B');

  select count(*) into v_count from public.delivery_tracking
   where order_id = v_order_id;
  insert into verify_s16_results values (
    'other_user_tracking_invisible',
    case when v_count = 0 then 'pass' else 'fail' end,
    v_count || ' of A''s tracking rows visible to B');

  select count(*) into v_count from public.cart_items
   where user_id = v_a_id;
  insert into verify_s16_results values (
    'other_user_cart_invisible',
    case when v_count = 0 then 'pass' else 'fail' end,
    v_count || ' of A''s cart rows visible to B');

  select count(*) into v_count from public.wishlist_items
   where user_id = v_a_id;
  insert into verify_s16_results values (
    'other_user_wishlist_invisible',
    case when v_count = 0 then 'pass' else 'fail' end,
    v_count || ' of A''s wishlist rows visible to B');

  select count(*) into v_count from public.profiles where id = v_a_id;
  insert into verify_s16_results values (
    'other_user_profile_invisible',
    case when v_count = 0 then 'pass' else 'fail' end,
    v_count || ' of A''s profile visible to B');

  update public.addresses set city = 'Hacked' where id = v_address_id;
  get diagnostics v_rows = row_count;
  insert into verify_s16_results values (
    'other_user_address_update_noop',
    case when v_rows = 0 then 'pass' else 'fail' end,
    v_rows || ' rows updated');

  delete from public.addresses where id = v_address_id;
  get diagnostics v_rows = row_count;
  insert into verify_s16_results values (
    'other_user_address_delete_noop',
    case when v_rows = 0 then 'pass' else 'fail' end,
    v_rows || ' rows deleted');

  begin
    insert into public.addresses (
      user_id, recipient_name, phone, governorate_code, city, street
    ) values (v_a_id, 'Forged', '01012345678', 's16-verify-gov',
              'City', 'Street');
    insert into verify_s16_results values (
      'cannot_insert_address_for_other', 'fail', 'insert succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'cannot_insert_address_for_other', 'pass', 'RLS rejected it');
  end;

  begin
    insert into public.cart_items (user_id, product_id, quantity)
    values (v_a_id, v_product_id, 1);
    insert into verify_s16_results values (
      'cannot_insert_cart_for_other', 'fail', 'insert succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'cannot_insert_cart_for_other', 'pass', 'RLS rejected it');
  end;

  begin
    update public.products set price = 1 where id = v_product_id;
    insert into verify_s16_results values (
      'client_cannot_write_prices', 'fail', 'update succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'client_cannot_write_prices', 'pass', 'permission denied');
  end;

  begin
    update public.products set stock = 9999 where id = v_product_id;
    insert into verify_s16_results values (
      'client_cannot_write_stock', 'fail', 'update succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'client_cannot_write_stock', 'pass', 'permission denied');
  end;

  begin
    insert into public.orders (
      user_id, payment_method, subtotal, shipping_fee, total,
      shipping_address
    ) values (v_a_id, 'cash_on_delivery', 1, 0, 1, '{}'::jsonb);
    insert into verify_s16_results values (
      'client_cannot_forge_order', 'fail', 'insert succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'client_cannot_forge_order', 'pass', 'permission denied');
  end;

  begin
    update public.payments set status = 'paid'
     where order_id = v_order_id;
    insert into verify_s16_results values (
      'client_cannot_settle_payment', 'fail', 'update succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'client_cannot_settle_payment', 'pass', 'permission denied');
  end;

  begin
    perform 1 from public.promo_codes limit 1;
    insert into verify_s16_results values (
      'client_cannot_read_promo_codes', 'fail', 'select succeeded');
  exception when insufficient_privilege then
    insert into verify_s16_results values (
      'client_cannot_read_promo_codes', 'pass', 'permission denied');
  end;

  begin
    perform public.cancel_order(v_order_id);
    insert into verify_s16_results values (
      'cannot_cancel_other_order', 'fail', 'rpc succeeded');
  exception when others then
    insert into verify_s16_results values (
      'cannot_cancel_other_order',
      case when sqlerrm = 'matjary:order_not_found'
           then 'pass' else 'fail' end,
      'raised ' || sqlerrm);
  end;

  begin
    perform public.simulate_courier_step(v_order_id);
    insert into verify_s16_results values (
      'cannot_simulate_other_order', 'fail', 'rpc succeeded');
  exception when others then
    insert into verify_s16_results values (
      'cannot_simulate_other_order',
      case when sqlerrm = 'matjary:order_not_found'
           then 'pass' else 'fail' end,
      'raised ' || sqlerrm);
  end;

  begin
    perform public.abandon_unpaid_order(v_order_id);
    insert into verify_s16_results values (
      'cannot_abandon_other_order', 'fail', 'rpc succeeded');
  exception when others then
    insert into verify_s16_results values (
      'cannot_abandon_other_order',
      case when sqlerrm = 'matjary:order_not_found'
           then 'pass' else 'fail' end,
      'raised ' || sqlerrm);
  end;

  begin
    perform public.place_order(v_address_id, 'cash_on_delivery',
                               null, null);
    insert into verify_s16_results values (
      'cannot_order_to_other_address', 'fail', 'rpc succeeded');
  exception when others then
    insert into verify_s16_results values (
      'cannot_order_to_other_address',
      case when sqlerrm = 'matjary:address_not_found'
           then 'pass' else 'fail' end,
      'raised ' || sqlerrm);
  end;

  -- Input bounds apply even to the caller's own rows.
  begin
    insert into public.cart_items (user_id, product_id, quantity)
    values (auth.uid(), v_product_id, 1000);
    insert into verify_s16_results values (
      'cart_quantity_bounded', 'fail', 'quantity 1000 accepted');
  exception when check_violation then
    insert into verify_s16_results values (
      'cart_quantity_bounded', 'pass', 'check constraint rejected it');
  end;

  begin
    update public.profiles set full_name = repeat('x', 121)
     where id = auth.uid();
    insert into verify_s16_results values (
      'profile_name_bounded', 'fail', '121-char name accepted');
  exception when check_violation then
    insert into verify_s16_results values (
      'profile_name_bounded', 'pass', 'check constraint rejected it');
  end;
end;
$$;

reset role;

-- ---------------------------------------------------------------------------
-- User A still sees their own data (the policies did not
-- over-block), and the fixture order is untouched.
-- ---------------------------------------------------------------------------

set local role authenticated;

select set_config(
         'request.jwt.claims',
         jsonb_build_object(
           'sub', current_setting('matjary.s16_a_id'),
           'role', 'authenticated'
         )::text, true),
       set_config('request.jwt.claim.sub',
                  current_setting('matjary.s16_a_id'), true),
       set_config('request.jwt.claim.role', 'authenticated', true);

do $$
declare
  v_count int;
begin
  select count(*) into v_count from public.addresses;
  insert into verify_s16_results values (
    'owner_sees_own_address',
    case when v_count = 1 then 'pass' else 'fail' end,
    v_count || ' own addresses visible');

  select count(*) into v_count from public.orders;
  insert into verify_s16_results values (
    'owner_sees_own_order',
    case when v_count = 1 then 'pass' else 'fail' end,
    v_count || ' own orders visible');

  select count(*) into v_count from public.orders
   where status = 'pending';
  insert into verify_s16_results values (
    'fixture_order_untouched',
    case when v_count = 1 then 'pass' else 'fail' end,
    'order still pending after B''s attempts');
end;
$$;

reset role;

select check_name, result, details
  from verify_s16_results
 order by check_name;

rollback;
