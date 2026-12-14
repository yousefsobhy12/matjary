-- Matjary S13 verification -- run AFTER migration
-- 20261214060001_orders_tracking.sql.
-- One transaction ending in ROLLBACK: nothing persists.
-- Expect every result row to say 'pass'.
--
-- Covers the order-item image snapshot written by the
-- replaced place_order, the demo simulate_courier_step
-- sequence (pending -> confirmed -> preparing -> shipped with
-- the courier closing on the pin -> delivered), and its
-- guard rails: delivered/cancelled orders refuse, an unpaid
-- online order refuses, and another user's order is
-- invisible. Auth is simulated like verify_s4.sql (throwaway
-- auth.users rows + request.jwt.claims), rolled back at the
-- end.

begin;

create temp table verify_s13_results (
  check_name text not null,
  result text not null,
  details text not null default ''
) on commit drop;

grant select, insert on table verify_s13_results to authenticated;

-- Fixture (as postgres): two users, a product with two
-- images (sort_order 0 is the primary), a shipping rate, a
-- saved address with a pin, and a cart holding the product.
do $$
declare
  v_user_id uuid := gen_random_uuid();
  v_other_id uuid := gen_random_uuid();
  v_category_id uuid;
  v_product_id uuid;
  v_address_id uuid;
  v_unpaid_order_id uuid;
  v_cancel_order_id uuid;
begin
  insert into auth.users (id, email)
  values (v_user_id, 's13-verify@example.com'),
         (v_other_id, 's13-verify-other@example.com');

  insert into public.categories (slug, name_ar, name_en)
  values ('s13-verify-cat', 'تجربة', 'Verify')
  returning id into v_category_id;

  insert into public.products (
    category_id, slug, name_ar, name_en,
    description_ar, description_en, price, stock
  ) values (
    v_category_id, 's13-verify-product', 'منتج', 'Product',
    'وصف', 'Description', 100, 10
  ) returning id into v_product_id;

  insert into public.product_images (product_id, storage_path, sort_order)
  values (v_product_id, 'products/s13-verify/2.webp', 1),
         (v_product_id, 'products/s13-verify/1.webp', 0);

  insert into public.shipping_rates (
    governorate_code, name_ar, name_en, fee,
    min_delivery_days, max_delivery_days
  ) values ('s13-verify-gov', 'تجربة', 'Verify', 50, 1, 2)
  on conflict (governorate_code) do nothing;

  insert into public.addresses (
    user_id, recipient_name, phone, governorate_code, city,
    street, latitude, longitude, is_default
  ) values (
    v_user_id, 'Verify Customer', '01012345678', 's13-verify-gov',
    'Nasr City', 'Verify Street', 30.060000, 31.250000, true
  ) returning id into v_address_id;

  insert into public.cart_items (user_id, product_id, variant_id, quantity)
  values (v_user_id, v_product_id, null, 1);

  -- A pending card order nobody paid: simulation must refuse.
  insert into public.orders (
    user_id, status, payment_method, subtotal, discount_amount,
    shipping_fee, total, shipping_address
  ) values (
    v_user_id, 'pending', 'card', 100, 0, 50, 150,
    jsonb_build_object('latitude', 30.06, 'longitude', 31.25)
  ) returning id into v_unpaid_order_id;

  insert into public.payments (order_id, provider, method, status, amount)
  values (v_unpaid_order_id, 'paymob', 'card', 'pending', 150);

  insert into public.delivery_tracking (order_id, status)
  values (v_unpaid_order_id, 'pending');

  -- A pending cash order to cancel, then refuse simulation.
  insert into public.orders (
    user_id, status, payment_method, subtotal, discount_amount,
    shipping_fee, total, shipping_address
  ) values (
    v_user_id, 'pending', 'cash_on_delivery', 100, 0, 50, 150,
    jsonb_build_object('latitude', 30.06, 'longitude', 31.25)
  ) returning id into v_cancel_order_id;

  insert into public.payments (order_id, provider, method, status, amount)
  values (v_cancel_order_id, 'cash_on_delivery', 'cash_on_delivery',
          'pending', 150);

  insert into public.delivery_tracking (order_id, status)
  values (v_cancel_order_id, 'pending');

  perform set_config('matjary.s13_user_id', v_user_id::text, true);
  perform set_config('matjary.s13_other_id', v_other_id::text, true);
  perform set_config('matjary.s13_address_id', v_address_id::text, true);
  perform set_config(
    'matjary.s13_unpaid_order_id', v_unpaid_order_id::text, true
  );
  perform set_config(
    'matjary.s13_cancel_order_id', v_cancel_order_id::text, true
  );
end;
$$;

-- Act as the owner: place a cash order, then walk the demo
-- simulation to delivered.
set local role authenticated;

select set_config(
         'request.jwt.claims',
         jsonb_build_object(
           'sub', current_setting('matjary.s13_user_id'),
           'role', 'authenticated'
         )::text,
         true
       ),
       set_config(
         'request.jwt.claim.sub',
         current_setting('matjary.s13_user_id'),
         true
       ),
       set_config('request.jwt.claim.role', 'authenticated', true);

do $$
declare
  v_order_id uuid;
  v_step jsonb;
  v_statuses text[] := '{}';
  v_first_lat numeric;
  v_last_lat numeric;
  v_guard int := 0;
  v_refused boolean;
begin
  v_order_id := public.place_order(
    current_setting('matjary.s13_address_id')::uuid,
    'cash_on_delivery'
  );
  perform set_config('matjary.s13_order_id', v_order_id::text, true);

  insert into verify_s13_results (check_name, result, details)
  select 'image_snapshot_on_place_order',
         case when product_image_path = 'products/s13-verify/1.webp'
              then 'pass' else 'fail' end,
         'snapshot=' || coalesce(product_image_path, 'null')
    from public.order_items
   where order_id = v_order_id;

  -- Step until delivered (bounded so a broken transition
  -- fails the check instead of looping forever).
  loop
    v_step := public.simulate_courier_step(v_order_id);
    v_statuses := v_statuses || (v_step ->> 'order_status');
    if v_first_lat is null and v_step ->> 'latitude' is not null then
      v_first_lat := (v_step ->> 'latitude')::numeric;
    end if;
    v_last_lat := (v_step ->> 'latitude')::numeric;
    v_guard := v_guard + 1;
    exit when v_step ->> 'order_status' = 'delivered' or v_guard > 12;
  end loop;

  insert into verify_s13_results (check_name, result, details)
  values (
    'simulate_sequence_to_delivered',
    case when v_statuses[1] = 'confirmed'
          and v_statuses[2] = 'preparing'
          and v_statuses[3] = 'shipped'
          and v_statuses[array_length(v_statuses, 1)] = 'delivered'
          and v_guard <= 12
         then 'pass' else 'fail' end,
    'steps=' || array_to_string(v_statuses, '>')
  );

  insert into verify_s13_results (check_name, result, details)
  values (
    'courier_closes_on_pin',
    case when v_first_lat > 30.06 and v_last_lat = 30.06
         then 'pass' else 'fail' end,
    'first_lat=' || v_first_lat || ' last_lat=' || v_last_lat
  );

  v_refused := false;
  begin
    perform public.simulate_courier_step(v_order_id);
  exception when others then
    v_refused := sqlerrm like '%simulation_not_available%';
  end;
  insert into verify_s13_results (check_name, result, details)
  values (
    'delivered_order_refuses_simulation',
    case when v_refused then 'pass' else 'fail' end,
    'a delivered order cannot move again'
  );

  v_refused := false;
  begin
    perform public.simulate_courier_step(
      current_setting('matjary.s13_unpaid_order_id')::uuid
    );
  exception when others then
    v_refused := sqlerrm like '%simulation_not_available%';
  end;
  insert into verify_s13_results (check_name, result, details)
  values (
    'unpaid_online_order_refuses_simulation',
    case when v_refused then 'pass' else 'fail' end,
    'only the webhook confirms an online order'
  );

  -- Cancel still works while pending, and a cancelled order
  -- refuses simulation.
  perform public.cancel_order(
    current_setting('matjary.s13_cancel_order_id')::uuid
  );
  v_refused := false;
  begin
    perform public.simulate_courier_step(
      current_setting('matjary.s13_cancel_order_id')::uuid
    );
  exception when others then
    v_refused := sqlerrm like '%simulation_not_available%';
  end;
  insert into verify_s13_results (check_name, result, details)
  values (
    'cancelled_order_refuses_simulation',
    case when v_refused then 'pass' else 'fail' end,
    'cancel_order ran, then simulation refused'
  );
end;
$$;

-- Another user cannot simulate (or even see) the order.
select set_config(
         'request.jwt.claims',
         jsonb_build_object(
           'sub', current_setting('matjary.s13_other_id'),
           'role', 'authenticated'
         )::text,
         true
       ),
       set_config(
         'request.jwt.claim.sub',
         current_setting('matjary.s13_other_id'),
         true
       );

do $$
declare
  v_refused boolean := false;
begin
  begin
    perform public.simulate_courier_step(
      current_setting('matjary.s13_order_id')::uuid
    );
  exception when others then
    v_refused := sqlerrm like '%order_not_found%';
  end;

  insert into verify_s13_results (check_name, result, details)
  values (
    'other_user_order_invisible',
    case when v_refused then 'pass' else 'fail' end,
    'another user gets order_not_found'
  );
end;
$$;

reset role;

-- Final state (as postgres): order delivered, tracking
-- delivered at the pin with a courier assigned.
insert into verify_s13_results (check_name, result, details)
select 'tracking_delivered_at_pin',
       case when o.status = 'delivered'
             and t.status = 'delivered'
             and t.latitude = 30.06
             and t.longitude = 31.25
             and t.courier_name is not null
            then 'pass' else 'fail' end,
       'order=' || o.status || ' tracking=' || t.status
  from public.orders o
  join public.delivery_tracking t on t.order_id = o.id
 where o.id = current_setting('matjary.s13_order_id')::uuid;

select check_name, result, details
  from verify_s13_results
 order by check_name;

rollback;
