-- Matjary S4 (3/4): order RPCs.
--
-- All three functions are security definer (they must write orders/stock and
-- read promo_codes, none of which clients can touch directly) with a fixed
-- search_path. EXECUTE is revoked from public/anon and granted only to
-- authenticated; each function still checks auth.uid() itself.
--
-- Error contract: failures raise SQLSTATE P0001 with a stable,
-- machine-readable message 'matjary:<code>'. The app maps codes to localized
-- strings; never show the raw message to users. Codes:
--   not_authenticated, address_not_found, cart_empty, product_unavailable,
--   invalid_variant, invalid_price, insufficient_stock, invalid_promo_code,
--   shipping_unavailable, order_not_found, order_not_cancellable
--
-- Stock model (decision, applied consistently by place_order/cancel_order):
-- products.stock is TOTAL availability. A variant line checks and decrements
-- BOTH the variant's stock and the product's stock; a plain line checks and
-- decrements only the product's stock. Seed data must therefore set
-- products.stock >= sum of its variants' stock for variant products.

-- ---------------------------------------------------------------------------
-- place_order
-- ---------------------------------------------------------------------------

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

  -- Item snapshots: names, variant labels and prices as bought.
  insert into public.order_items (
    order_id, product_id, variant_id,
    product_name_ar, product_name_en,
    variant_label_ar, variant_label_en,
    unit_price, quantity, line_total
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
         round((p.price + coalesce(v.price_delta, 0)) * ci.quantity, 2)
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
-- cancel_order
-- ---------------------------------------------------------------------------

create or replace function public.cancel_order(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_order public.orders%rowtype;
begin
  if v_user_id is null then
    raise exception 'matjary:not_authenticated' using errcode = 'P0001';
  end if;

  -- Locked: a concurrent second cancel waits, then sees 'cancelled' and
  -- fails with order_not_cancellable instead of restoring stock twice.
  select *
    into v_order
    from public.orders
   where id = p_order_id
     and user_id = v_user_id
   for update;
  if not found then
    raise exception 'matjary:order_not_found' using errcode = 'P0001';
  end if;

  if v_order.status <> 'pending' then
    raise exception 'matjary:order_not_cancellable' using errcode = 'P0001';
  end if;

  -- Restore stock, mirroring place_order: variant + product. Items whose
  -- product/variant was deleted (ids set null) are skipped.
  update public.product_variants v
     set stock = v.stock + agg.quantity
    from (
           select oi.variant_id, sum(oi.quantity) as quantity
             from public.order_items oi
            where oi.order_id = p_order_id
              and oi.variant_id is not null
            group by oi.variant_id
         ) agg
   where agg.variant_id = v.id;

  update public.products p
     set stock = p.stock + agg.quantity
    from (
           select oi.product_id, sum(oi.quantity) as quantity
             from public.order_items oi
            where oi.order_id = p_order_id
              and oi.product_id is not null
            group by oi.product_id
         ) agg
   where agg.product_id = p.id;

  if v_order.promo_code_id is not null then
    update public.promo_codes
       set used_count = greatest(used_count - 1, 0)
     where id = v_order.promo_code_id;
  end if;

  update public.orders
     set status = 'cancelled',
         cancelled_at = now()
   where id = p_order_id;

  update public.payments
     set status = 'cancelled'
   where order_id = p_order_id
     and status = 'pending';

  update public.delivery_tracking
     set status = 'cancelled'
   where order_id = p_order_id;
end;
$$;

revoke all on function public.cancel_order(uuid) from public, anon;
grant execute on function public.cancel_order(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- validate_promo_code
--
-- Read-only UX check for the checkout screen. Invalid codes return
-- is_valid = false instead of raising. This does NOT reserve the code:
-- place_order re-validates under lock, so a code can still be rejected at
-- order time (e.g. usage limit reached in between).
-- ---------------------------------------------------------------------------

create or replace function public.validate_promo_code(
  p_code text,
  p_subtotal numeric
)
returns table (is_valid boolean, discount_amount numeric, message text)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_promo public.promo_codes%rowtype;
  v_discount numeric(12, 2);
begin
  if auth.uid() is null then
    raise exception 'matjary:not_authenticated' using errcode = 'P0001';
  end if;

  if p_code is null or btrim(p_code) = ''
     or p_subtotal is null or p_subtotal < 0 then
    return query
      select false, 0::numeric, 'matjary:invalid_promo_code'::text;
    return;
  end if;

  select *
    into v_promo
    from public.promo_codes
   where upper(code) = upper(btrim(p_code));

  if not found
     or not v_promo.is_active
     or (v_promo.starts_at is not null and v_promo.starts_at > now())
     or (v_promo.expires_at is not null and v_promo.expires_at <= now())
     or p_subtotal < v_promo.min_order_amount
     or (v_promo.usage_limit is not null
         and v_promo.used_count >= v_promo.usage_limit) then
    return query
      select false, 0::numeric, 'matjary:invalid_promo_code'::text;
    return;
  end if;

  if v_promo.discount_type = 'percent' then
    v_discount := round(p_subtotal * v_promo.discount_value / 100, 2);
  else
    v_discount := v_promo.discount_value;
  end if;

  if v_promo.max_discount_amount is not null then
    v_discount := least(v_discount, v_promo.max_discount_amount);
  end if;

  v_discount := least(v_discount, p_subtotal);

  return query select true, v_discount::numeric, 'matjary:ok'::text;
end;
$$;

revoke all on function public.validate_promo_code(text, numeric)
  from public, anon;
grant execute on function public.validate_promo_code(text, numeric)
  to authenticated;
