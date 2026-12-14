-- Matjary S12 fix: leaving an unpaid online-payment result
-- screen gives the cart back.
--
-- place_order empties the cart and decrements stock when the
-- order is created, before Paymob is paid. If the payment then
-- fails / is cancelled / cannot start and the customer leaves
-- instead of retrying, the items must return to the cart and
-- the pending order must be cancelled with stock restored --
-- exactly once, even on double taps or a retry after a partial
-- failure. App-side restore + cancel_order cannot guarantee
-- that (two calls, a kill in between), so it is one RPC in one
-- transaction, mirroring cancel_order's restock.
--
-- Idempotency anchor: orders.cart_restored_at. The first call
-- restores and stamps it; later calls return false and touch
-- nothing. An order cancelled some other way (cancel_order:
-- restocked, cart not restored) can still have its cart
-- restored once here, without restocking a second time.
--
-- A paid payment row refuses the abandon outright
-- (matjary:order_already_paid): the webhook may have settled
-- while the result screen was showing a failure. The app then
-- re-reads the payment and shows success instead of leaving.

alter table public.orders
  add column if not exists cart_restored_at timestamptz;

comment on column public.orders.cart_restored_at is
  'When abandon_unpaid_order returned this order''s items to '
  'the cart. Null until then; the idempotency anchor that '
  'keeps cart restore + restock exactly-once.';

create or replace function public.abandon_unpaid_order(p_order_id uuid)
returns boolean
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

  -- Locked like cancel_order: a concurrent second abandon
  -- waits, then sees cart_restored_at and returns false
  -- instead of restoring the cart twice.
  select *
    into v_order
    from public.orders
   where id = p_order_id
     and user_id = v_user_id
   for update;
  if not found then
    raise exception 'matjary:order_not_found' using errcode = 'P0001';
  end if;

  if v_order.cart_restored_at is not null then
    return false;
  end if;

  if exists (
    select 1
      from public.payments
     where order_id = p_order_id
       and status = 'paid'
  ) then
    raise exception 'matjary:order_already_paid' using errcode = 'P0001';
  end if;

  if v_order.status not in ('pending', 'cancelled') then
    raise exception 'matjary:order_not_cancellable' using errcode = 'P0001';
  end if;

  -- Only a still-pending order restocks here. A cancelled one
  -- was already restocked by cancel_order; restoring its cart
  -- must not restock again.
  if v_order.status = 'pending' then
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
  end if;

  -- Items back into the cart, merging with whatever is
  -- already there (the customer may have added more since).
  -- Lines whose product was deleted (product_id null) cannot
  -- be re-carted and are skipped, like the restock above.
  insert into public.cart_items (user_id, product_id, variant_id, quantity)
  select v_user_id, oi.product_id, oi.variant_id, sum(oi.quantity)
    from public.order_items oi
   where oi.order_id = p_order_id
     and oi.product_id is not null
   group by oi.product_id, oi.variant_id
  on conflict (user_id, product_id, variant_id)
  do update set quantity = public.cart_items.quantity + excluded.quantity,
                updated_at = now();

  update public.orders
     set status = 'cancelled',
         cancelled_at = coalesce(cancelled_at, now()),
         cart_restored_at = now()
   where id = p_order_id;

  update public.payments
     set status = 'cancelled'
   where order_id = p_order_id
     and status = 'pending';

  update public.delivery_tracking
     set status = 'cancelled'
   where order_id = p_order_id;

  return true;
end;
$$;

revoke all on function public.abandon_unpaid_order(uuid) from public, anon;
grant execute on function public.abandon_unpaid_order(uuid) to authenticated;
