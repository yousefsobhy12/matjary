-- Matjary S12 fix verification -- run AFTER migration
-- 20261214020001_abandon_unpaid_order.sql.
-- One transaction ending in ROLLBACK: nothing persists.
-- Expect every result row to say 'pass'.
--
-- Covers abandon_unpaid_order: cart merge-restore, restock
-- exactly once across a repeated call, promo release, the
-- paid-payment refusal, and another user's order being
-- invisible. Auth is simulated like verify_s4.sql (throwaway
-- auth.users row + request.jwt.claims), rolled back at the end.

begin;

create temp table verify_abandon_results (
  check_name text not null,
  result text not null,
  details text not null default ''
) on commit drop;

grant select, insert on table verify_abandon_results to authenticated;

-- Fixture (as postgres): user, category, product + variant,
-- promo, a pending card order for 2 variant units + 1 plain
-- unit (stock already decremented, promo already counted),
-- and a cart that already holds 1 of the variant.
do $$
declare
  v_user_id uuid := gen_random_uuid();
  v_other_id uuid := gen_random_uuid();
  v_category_id uuid;
  v_product_id uuid;
  v_variant_id uuid;
  v_promo_id uuid;
  v_order_id uuid;
  v_paid_order_id uuid;
begin
  insert into auth.users (id, email)
  values (v_user_id, 's12-abandon@example.com'),
         (v_other_id, 's12-abandon-other@example.com');

  insert into public.categories (slug, name_ar, name_en)
  values ('s12-abandon-cat', 'تجربة', 'Verify')
  returning id into v_category_id;

  insert into public.products (
    category_id, slug, name_ar, name_en,
    description_ar, description_en, price, stock
  ) values (
    v_category_id, 's12-abandon-product', 'منتج', 'Product',
    'وصف', 'Description', 100, 7
  ) returning id into v_product_id;

  insert into public.product_variants (product_id, sku, size, stock)
  values (v_product_id, 'S12-ABANDON-1', 'M', 3)
  returning id into v_variant_id;

  insert into public.promo_codes (
    code, discount_type, discount_value, used_count
  ) values ('S12ABANDON', 'percent', 10, 1)
  returning id into v_promo_id;

  insert into public.orders (
    user_id, status, payment_method, subtotal, discount_amount,
    shipping_fee, total, promo_code_id, promo_code, shipping_address
  ) values (
    v_user_id, 'pending', 'card', 300, 30, 50, 320,
    v_promo_id, 'S12ABANDON', '{}'::jsonb
  ) returning id into v_order_id;

  insert into public.order_items (
    order_id, product_id, variant_id, product_name_ar,
    product_name_en, unit_price, quantity, line_total
  ) values
    (v_order_id, v_product_id, v_variant_id, 'منتج', 'Product', 100, 2, 200),
    (v_order_id, v_product_id, null, 'منتج', 'Product', 100, 1, 100);

  insert into public.payments (order_id, provider, method, status, amount)
  values (v_order_id, 'paymob', 'card', 'failed', 320);

  insert into public.cart_items (user_id, product_id, variant_id, quantity)
  values (v_user_id, v_product_id, v_variant_id, 1);

  -- A second, already-paid order: abandon must refuse it.
  insert into public.orders (
    user_id, status, payment_method, subtotal, discount_amount,
    shipping_fee, total, shipping_address
  ) values (
    v_user_id, 'confirmed', 'card', 100, 0, 50, 150, '{}'::jsonb
  ) returning id into v_paid_order_id;

  insert into public.order_items (
    order_id, product_id, variant_id, product_name_ar,
    product_name_en, unit_price, quantity, line_total
  ) values (v_paid_order_id, v_product_id, null, 'منتج', 'Product', 100, 1, 100);

  insert into public.payments (
    order_id, provider, method, status, amount, provider_reference
  ) values (v_paid_order_id, 'paymob', 'card', 'paid', 150, 'txn-abandon-paid');

  perform set_config('matjary.abandon_user_id', v_user_id::text, true);
  perform set_config('matjary.abandon_other_id', v_other_id::text, true);
  perform set_config('matjary.abandon_product_id', v_product_id::text, true);
  perform set_config('matjary.abandon_variant_id', v_variant_id::text, true);
  perform set_config('matjary.abandon_promo_id', v_promo_id::text, true);
  perform set_config('matjary.abandon_order_id', v_order_id::text, true);
  perform set_config('matjary.abandon_paid_order_id', v_paid_order_id::text, true);
end;
$$;

-- Act as the order's owner.
set local role authenticated;

select set_config(
         'request.jwt.claims',
         jsonb_build_object(
           'sub', current_setting('matjary.abandon_user_id'),
           'role', 'authenticated'
         )::text,
         true
       ),
       set_config(
         'request.jwt.claim.sub',
         current_setting('matjary.abandon_user_id'),
         true
       ),
       set_config('request.jwt.claim.role', 'authenticated', true);

do $$
declare
  v_order_id uuid := current_setting('matjary.abandon_order_id')::uuid;
  v_paid_order_id uuid := current_setting('matjary.abandon_paid_order_id')::uuid;
  v_first boolean;
  v_second boolean;
  v_paid_refused boolean := false;
begin
  v_first := public.abandon_unpaid_order(v_order_id);
  -- Double tap / retry after a partial failure: no-op.
  v_second := public.abandon_unpaid_order(v_order_id);

  insert into verify_abandon_results (check_name, result, details)
  values (
    'abandon_returns_true_once',
    case when v_first and not v_second then 'pass' else 'fail' end,
    'first=' || v_first || ' second=' || v_second
  );

  begin
    perform public.abandon_unpaid_order(v_paid_order_id);
  exception when others then
    v_paid_refused := sqlerrm like '%order_already_paid%';
  end;

  insert into verify_abandon_results (check_name, result, details)
  values (
    'paid_order_refused',
    case when v_paid_refused then 'pass' else 'fail' end,
    'abandoning a paid order raises order_already_paid'
  );
end;
$$;

-- Another user cannot abandon (or even see) the order.
select set_config(
         'request.jwt.claims',
         jsonb_build_object(
           'sub', current_setting('matjary.abandon_other_id'),
           'role', 'authenticated'
         )::text,
         true
       ),
       set_config(
         'request.jwt.claim.sub',
         current_setting('matjary.abandon_other_id'),
         true
       );

do $$
declare
  v_refused boolean := false;
begin
  begin
    perform public.abandon_unpaid_order(
      current_setting('matjary.abandon_order_id')::uuid
    );
  exception when others then
    v_refused := sqlerrm like '%order_not_found%';
  end;

  insert into verify_abandon_results (check_name, result, details)
  values (
    'other_user_order_invisible',
    case when v_refused then 'pass' else 'fail' end,
    'another user gets order_not_found'
  );
end;
$$;

reset role;

-- State checks (as postgres): cart merged once (1 existing +
-- 2 restored variant units, 1 plain unit), stock restored
-- once (product 7+3, variant 3+2), promo released, order
-- cancelled with the restore stamp, failed payment untouched.
insert into verify_abandon_results (check_name, result, details)
select 'cart_restored_and_merged_once',
       case when (
         select quantity from public.cart_items
          where user_id = current_setting('matjary.abandon_user_id')::uuid
            and variant_id = current_setting('matjary.abandon_variant_id')::uuid
       ) = 3
       and (
         select quantity from public.cart_items
          where user_id = current_setting('matjary.abandon_user_id')::uuid
            and product_id = current_setting('matjary.abandon_product_id')::uuid
            and variant_id is null
       ) = 1
       then 'pass' else 'fail' end,
       'variant line 1+2=3, plain line 1';

insert into verify_abandon_results (check_name, result, details)
select 'stock_restored_once',
       case when (
         select stock from public.products
          where id = current_setting('matjary.abandon_product_id')::uuid
       ) = 10
       and (
         select stock from public.product_variants
          where id = current_setting('matjary.abandon_variant_id')::uuid
       ) = 5
       then 'pass' else 'fail' end,
       'product 7+3=10, variant 3+2=5';

insert into verify_abandon_results (check_name, result, details)
select 'promo_released',
       case when (
         select used_count from public.promo_codes
          where id = current_setting('matjary.abandon_promo_id')::uuid
       ) = 0
       then 'pass' else 'fail' end,
       'used_count back to 0';

insert into verify_abandon_results (check_name, result, details)
select 'order_cancelled_with_restore_stamp',
       case when exists (
         select 1 from public.orders
          where id = current_setting('matjary.abandon_order_id')::uuid
            and status = 'cancelled'
            and cancelled_at is not null
            and cart_restored_at is not null
       ) then 'pass' else 'fail' end,
       'status cancelled, cart_restored_at stamped';

insert into verify_abandon_results (check_name, result, details)
select 'paid_order_untouched',
       case when exists (
         select 1 from public.orders
          where id = current_setting('matjary.abandon_paid_order_id')::uuid
            and status = 'confirmed'
            and cart_restored_at is null
       ) then 'pass' else 'fail' end,
       'paid order stays confirmed, no restore stamp';

select check_name, result, details from verify_abandon_results;

rollback;
