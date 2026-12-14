-- Matjary S13: orders history + live tracking.
--
-- Two backend pieces the orders screens need:
--
--   * `order_items.product_image_path`: an image snapshot next
--     to the existing name/price snapshots, so order history
--     keeps its thumbnails even if the catalog image changes
--     or the product is removed. `place_order` is replaced
--     below with the S4 body plus this one column (nothing
--     else changes), and existing rows are backfilled from
--     each product's current primary image.
--
--   * `simulate_courier_step`: the DEMO courier feed. Matjary
--     has no courier app or store admin yet (both are later
--     projects), so this RPC stands in for the store and the
--     courier: each call advances the caller's OWN order one
--     step (pending -> confirmed -> preparing -> shipped with
--     the courier moving toward the delivery pin -> delivered)
--     and writes the courier position to `delivery_tracking`,
--     which Supabase Realtime already publishes. It is the
--     only write path clients get into orders/tracking --
--     there are still no client UPDATE grants or policies, so
--     RLS is unchanged. Guard rails: owner only (another
--     user's order reads as not found), an unpaid online
--     order cannot move (the Paymob webhook must confirm it
--     first; cash-on-delivery orders can, the simulation
--     playing the store accepting them), and delivered or
--     cancelled orders refuse. A production store must drop
--     this function (or gate it behind an admin/courier role)
--     before real orders depend on it; see
--     docs/order-tracking.md.

alter table public.order_items
  add column if not exists product_image_path text;

comment on column public.order_items.product_image_path is
  'Snapshot of the product primary image storage path at '
  'order time (product-images bucket), so order history '
  'keeps its thumbnail after catalog changes.';

-- Backfill history from each product''s current primary
-- image. Rows whose product was deleted keep null and the
-- app shows its placeholder.
update public.order_items oi
   set product_image_path = (
         select pi.storage_path
           from public.product_images pi
          where pi.product_id = oi.product_id
          order by pi.sort_order
          limit 1
       )
 where oi.product_image_path is null
   and oi.product_id is not null;

-- place_order, replaced only to snapshot the image path.
-- The body is the S4 definition verbatim apart from the
-- order_items insert; totals, stock, promo, payment and
-- tracking behavior are unchanged.

create or replace function public.place_order(
  p_address_id uuid,
  p_payment_method public.payment_method,
  p_promo_code text default null,
  p_notes text default null
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_address public.addresses%rowtype;
  v_shipping public.shipping_rates%rowtype;
  v_promo public.promo_codes%rowtype;
  v_has_promo boolean := false;
  v_cart_count int;
  v_subtotal numeric(12, 2) := 0;
  v_discount numeric(12, 2) := 0;
  v_total numeric(12, 2);
  v_order_id uuid;
  r record;
begin
  if v_user_id is null then
    raise exception 'matjary:not_authenticated' using errcode = 'P0001';
  end if;

  -- Address must exist and belong to the caller. Locked so it cannot be
  -- edited/deleted mid-order (the snapshot below is what gets stored).
  select *
    into v_address
    from public.addresses
   where id = p_address_id
     and user_id = v_user_id
   for update;
  if not found then
    raise exception 'matjary:address_not_found' using errcode = 'P0001';
  end if;

  -- Lock the cart first: a concurrent place_order for the same user waits
  -- here, then sees the emptied cart and fails with cart_empty instead of
  -- double-ordering.
  perform 1
    from public.cart_items
   where user_id = v_user_id
   order by id
   for update;

  select count(*) into v_cart_count
    from public.cart_items
   where user_id = v_user_id;
  if v_cart_count = 0 then
    raise exception 'matjary:cart_empty' using errcode = 'P0001';
  end if;

  -- Lock products, then variants, each in id order: a single global lock
  -- ordering is what prevents deadlocks between concurrent orders.
  perform 1
    from public.products p
   where p.id in (
           select ci.product_id
             from public.cart_items ci
            where ci.user_id = v_user_id
         )
   order by p.id
   for update;

  perform 1
    from public.product_variants v
   where v.id in (
           select ci.variant_id
             from public.cart_items ci
            where ci.user_id = v_user_id
              and ci.variant_id is not null
         )
   order by v.id
   for update;

  -- Validate every line and accumulate the subtotal from server-side prices.
  -- The client never sends prices or totals.
  for r in
    select ci.product_id,
           ci.variant_id,
           ci.quantity,
           p.is_active as product_active,
           p.price,
           p.stock as product_stock,
           v.product_id as variant_product_id,
           v.is_active as variant_active,
           v.price_delta,
           v.stock as variant_stock
      from public.cart_items ci
      join public.products p on p.id = ci.product_id
      left join public.product_variants v on v.id = ci.variant_id
     where ci.user_id = v_user_id
     order by ci.product_id, ci.variant_id nulls first, ci.id
  loop
    if not r.product_active then
      raise exception 'matjary:product_unavailable' using errcode = 'P0001';
    end if;

    if r.variant_id is not null
       and (r.variant_product_id is null
            or r.variant_product_id <> r.product_id
            or not r.variant_active) then
      raise exception 'matjary:invalid_variant' using errcode = 'P0001';
    end if;

    if r.price + coalesce(r.price_delta, 0) < 0 then
      raise exception 'matjary:invalid_price' using errcode = 'P0001';
    end if;

    if r.variant_id is not null and r.variant_stock < r.quantity then
      raise exception 'matjary:insufficient_stock' using errcode = 'P0001';
    end if;

    if r.product_stock < r.quantity then
      raise exception 'matjary:insufficient_stock' using errcode = 'P0001';
    end if;

    v_subtotal := v_subtotal
      + round((r.price + coalesce(r.price_delta, 0)) * r.quantity, 2);
  end loop;

  -- The per-line product check above is not enough when several variant
  -- lines share one product: their quantities must fit products.stock in
  -- aggregate (products.stock is total availability -- see header).
  if exists (
    select 1
      from public.cart_items ci
      join public.products p on p.id = ci.product_id
     where ci.user_id = v_user_id
     group by p.id, p.stock
    having sum(ci.quantity) > p.stock
  ) then
    raise exception 'matjary:insufficient_stock' using errcode = 'P0001';
  end if;

  -- Promo code (optional). Blank string means "no promo", same as null.
  -- The row is locked so usage_limit cannot be raced past.
  if p_promo_code is not null and btrim(p_promo_code) <> '' then
    select *
      into v_promo
      from public.promo_codes
     where upper(code) = upper(btrim(p_promo_code))
     for update;

    if not found
       or not v_promo.is_active
       or (v_promo.starts_at is not null and v_promo.starts_at > now())
       or (v_promo.expires_at is not null and v_promo.expires_at <= now())
       or v_subtotal < v_promo.min_order_amount
       or (v_promo.usage_limit is not null
           and v_promo.used_count >= v_promo.usage_limit) then
      raise exception 'matjary:invalid_promo_code' using errcode = 'P0001';
    end if;

    v_has_promo := true;

    if v_promo.discount_type = 'percent' then
      v_discount := round(v_subtotal * v_promo.discount_value / 100, 2);
    else
      v_discount := v_promo.discount_value;
    end if;

    if v_promo.max_discount_amount is not null then
      v_discount := least(v_discount, v_promo.max_discount_amount);
    end if;

    v_discount := least(v_discount, v_subtotal);
  end if;

  -- Shipping fee from the address governorate; inactive rate = no delivery.
  select *
    into v_shipping
    from public.shipping_rates
   where governorate_code = v_address.governorate_code
     and is_active;
  if not found then
    raise exception 'matjary:shipping_unavailable' using errcode = 'P0001';
  end if;

  v_total := v_subtotal - v_discount + v_shipping.fee;

  insert into public.orders (
    user_id, status, payment_method,
    subtotal, discount_amount, shipping_fee, total,
    promo_code_id, promo_code, shipping_address, notes
  )
  values (
    v_user_id, 'pending', p_payment_method,
    v_subtotal, v_discount, v_shipping.fee, v_total,
    case when v_has_promo then v_promo.id end,
    case when v_has_promo then v_promo.code end,
    jsonb_build_object(
      'address_id', v_address.id,
      'label', v_address.label,
      'recipient_name', v_address.recipient_name,
      'phone', v_address.phone,
      'governorate_code', v_address.governorate_code,
      'governorate_name_ar', v_shipping.name_ar,
      'governorate_name_en', v_shipping.name_en,
      'city', v_address.city,
      'street', v_address.street,
      'building', v_address.building,
      'floor', v_address.floor,
      'apartment', v_address.apartment,
      'notes', v_address.notes,
      'latitude', v_address.latitude,
      'longitude', v_address.longitude
    ),
    p_notes
  )
  returning id into v_order_id;

  -- Item snapshots: names, variant labels, prices and the
  -- primary image path, all as bought.
  insert into public.order_items (
    order_id, product_id, variant_id,
    product_name_ar, product_name_en,
    variant_label_ar, variant_label_en,
    unit_price, quantity, line_total, product_image_path
  )
  select v_order_id,
         ci.product_id,
         ci.variant_id,
         p.name_ar,
         p.name_en,
         nullif(btrim(concat_ws(' / ', v.size, v.color_ar)), ''),
         nullif(btrim(concat_ws(' / ', v.size, v.color_en)), ''),
         p.price + coalesce(v.price_delta, 0),
         ci.quantity,
         round((p.price + coalesce(v.price_delta, 0)) * ci.quantity, 2),
         -- Image snapshot: the product's primary image path as
         -- bought, so order history keeps its thumbnail even if
         -- the catalog image later changes or is removed.
         (select pi.storage_path
            from public.product_images pi
           where pi.product_id = p.id
           order by pi.sort_order
           limit 1)
    from public.cart_items ci
    join public.products p on p.id = ci.product_id
    left join public.product_variants v on v.id = ci.variant_id
   where ci.user_id = v_user_id;

  -- Decrement stock: variants for variant lines, and products in all cases
  -- (aggregated per product; see the stock model in the header).
  update public.product_variants v
     set stock = v.stock - ci.quantity
    from public.cart_items ci
   where ci.user_id = v_user_id
     and ci.variant_id = v.id;

  update public.products p
     set stock = p.stock - agg.quantity
    from (
           select ci.product_id, sum(ci.quantity) as quantity
             from public.cart_items ci
            where ci.user_id = v_user_id
            group by ci.product_id
         ) agg
   where agg.product_id = p.id;

  if v_has_promo then
    update public.promo_codes
       set used_count = used_count + 1
     where id = v_promo.id;
  end if;

  insert into public.payments (order_id, provider, method, status, amount)
  values (
    v_order_id,
    case when p_payment_method = 'cash_on_delivery'
         then 'cash_on_delivery'
         else 'paymob'
    end,
    p_payment_method,
    'pending',
    v_total
  );

  insert into public.delivery_tracking (order_id, status)
  values (v_order_id, 'pending');

  delete from public.cart_items where user_id = v_user_id;

  return v_order_id;
end;
$$;

revoke all on function public.place_order(uuid, public.payment_method, text, text)
  from public, anon;
grant execute on function public.place_order(uuid, public.payment_method, text, text)
  to authenticated;

-- ---------------------------------------------------------------------------
-- simulate_courier_step (demo only -- see the header)
-- ---------------------------------------------------------------------------

create or replace function public.simulate_courier_step(p_order_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_order public.orders%rowtype;
  v_tracking public.delivery_tracking%rowtype;
  -- Delivery pin from the address snapshot. Checkout requires
  -- a pin, so app orders always carry one; the Cairo fallback
  -- keeps older or hand-made orders simulatable.
  v_dest_lat numeric := 30.0444;
  v_dest_lng numeric := 31.2357;
  v_lat numeric;
  v_lng numeric;
  v_remaining numeric;
begin
  if v_user_id is null then
    raise exception 'matjary:not_authenticated' using errcode = 'P0001';
  end if;

  -- Locked like cancel_order: concurrent steps serialize
  -- instead of both advancing from the same state.
  select *
    into v_order
    from public.orders
   where id = p_order_id
     and user_id = v_user_id
   for update;
  if not found then
    raise exception 'matjary:order_not_found' using errcode = 'P0001';
  end if;

  if v_order.status in ('delivered', 'cancelled') then
    raise exception 'matjary:simulation_not_available'
      using errcode = 'P0001';
  end if;

  -- An unpaid online order must not move: only the Paymob
  -- webhook confirms it. Cash on delivery is accepted by the
  -- store, which the simulation plays.
  if v_order.status = 'pending'
     and v_order.payment_method <> 'cash_on_delivery'
     and not exists (
       select 1
         from public.payments
        where order_id = p_order_id
          and status = 'paid'
     ) then
    raise exception 'matjary:simulation_not_available'
      using errcode = 'P0001';
  end if;

  select *
    into v_tracking
    from public.delivery_tracking
   where order_id = p_order_id
   for update;
  if not found then
    insert into public.delivery_tracking (order_id, status)
    values (p_order_id, 'pending')
    returning * into v_tracking;
  end if;

  v_dest_lat := coalesce(
    nullif(v_order.shipping_address ->> 'latitude', '')::numeric,
    v_dest_lat
  );
  v_dest_lng := coalesce(
    nullif(v_order.shipping_address ->> 'longitude', '')::numeric,
    v_dest_lng
  );

  if v_order.status = 'pending' then
    -- The store accepts the order.
    update public.orders
       set status = 'confirmed'
     where id = p_order_id
    returning * into v_order;

  elsif v_order.status = 'confirmed' then
    -- Preparing: a courier is assigned and starts a few
    -- kilometres out (deterministic offset from the pin, so
    -- the map always opens with somewhere to travel from).
    update public.orders
       set status = 'preparing'
     where id = p_order_id
    returning * into v_order;

    update public.delivery_tracking
       set status = 'preparing',
           courier_name = coalesce(courier_name, 'أحمد سامي'),
           courier_phone = coalesce(courier_phone, '01000000000'),
           latitude = coalesce(latitude, v_dest_lat + 0.028),
           longitude = coalesce(longitude, v_dest_lng - 0.024),
           estimated_delivery_at = now() + interval '45 minutes'
     where order_id = p_order_id
    returning * into v_tracking;

  elsif v_order.status = 'preparing' then
    update public.orders
       set status = 'shipped'
     where id = p_order_id
    returning * into v_order;

    update public.delivery_tracking
       set status = 'on_the_way',
           courier_name = coalesce(courier_name, 'أحمد سامي'),
           courier_phone = coalesce(courier_phone, '01000000000'),
           latitude = coalesce(latitude, v_dest_lat + 0.028),
           longitude = coalesce(longitude, v_dest_lng - 0.024),
           estimated_delivery_at = now() + interval '30 minutes'
     where order_id = p_order_id
    returning * into v_tracking;

  else
    -- Shipped: close 45% of the remaining distance per step
    -- (stateless, so no step counter to keep), and deliver
    -- once the courier is within roughly 200 metres.
    v_lat := coalesce(v_tracking.latitude, v_dest_lat + 0.028);
    v_lng := coalesce(v_tracking.longitude, v_dest_lng - 0.024);
    v_remaining := sqrt(
      power(v_dest_lat - v_lat, 2) + power(v_dest_lng - v_lng, 2)
    );

    if v_remaining <= 0.0022 then
      update public.orders
         set status = 'delivered'
       where id = p_order_id
      returning * into v_order;

      update public.delivery_tracking
         set status = 'delivered',
             latitude = v_dest_lat,
             longitude = v_dest_lng,
             estimated_delivery_at = now()
       where order_id = p_order_id
      returning * into v_tracking;
    else
      update public.delivery_tracking
         set status = 'on_the_way',
             latitude = v_lat + (v_dest_lat - v_lat) * 0.45,
             longitude = v_lng + (v_dest_lng - v_lng) * 0.45,
             estimated_delivery_at = now()
               + make_interval(
                   mins => greatest(3, ceil(v_remaining * 500)::int)
                 )
       where order_id = p_order_id
      returning * into v_tracking;
    end if;
  end if;

  return jsonb_build_object(
    'order_status', v_order.status,
    'delivery_status', v_tracking.status,
    'latitude', v_tracking.latitude,
    'longitude', v_tracking.longitude,
    'estimated_delivery_at', v_tracking.estimated_delivery_at
  );
end;
$$;

revoke all on function public.simulate_courier_step(uuid)
  from public, anon;
grant execute on function public.simulate_courier_step(uuid)
  to authenticated;

comment on function public.simulate_courier_step(uuid) is
  'DEMO ONLY: advances the caller''s own order one delivery '
  'step with a simulated courier (see docs/order-tracking.md). '
  'Drop or admin-gate before production use.';
