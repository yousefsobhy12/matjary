-- Matjary S12 verification -- run in the Supabase dashboard SQL
-- editor AFTER migration 20261213230001_paymob_payments.sql.
-- One transaction ending in ROLLBACK: nothing persists.
-- Expect every result row to say 'pass'.

begin;

create temp table verify_s12_results (
  check_name text not null,
  result text not null,
  details text not null default ''
) on commit drop;

-- Structure: the idempotency and poll indexes exist.
insert into verify_s12_results (check_name, result, details)
select 'provider_reference_unique_index',
       case when count(*) = 1 then 'pass' else 'fail' end,
       count(*) || ' matching index(es)'
  from pg_indexes
 where schemaname = 'public'
   and tablename = 'payments'
   and indexname = 'payments_provider_reference_unique';

insert into verify_s12_results (check_name, result, details)
select 'order_created_index',
       case when count(*) = 1 then 'pass' else 'fail' end,
       count(*) || ' matching index(es)'
  from pg_indexes
 where schemaname = 'public'
   and tablename = 'payments'
   and indexname = 'payments_order_created_idx';

-- Behaviour: the same Paymob transaction id cannot settle two
-- attempts, and the latest-attempt lookup returns the newest.
do $$
declare
  v_user_id uuid := gen_random_uuid();
  v_order_id uuid;
  v_duplicate_rejected boolean := false;
  v_latest_status public.payment_status;
begin
  insert into auth.users (id, email) values (v_user_id, 's12-verify@example.com');

  insert into public.orders (
    user_id, status, payment_method, subtotal, discount_amount,
    shipping_fee, total, shipping_address
  ) values (
    v_user_id, 'pending', 'card', 100, 0, 50, 150, '{}'::jsonb
  ) returning id into v_order_id;

  -- Explicit created_at values: every row in this script
  -- shares one transaction, so the now() default would tie
  -- and "latest attempt" would be arbitrary. Real attempts
  -- are separate transactions seconds apart, so their
  -- created_at values differ and ordering by it is enough
  -- (payments.id is a random uuid, so it cannot break ties
  -- by insertion order).
  insert into public.payments (
    order_id, provider, method, status, amount, provider_reference, created_at
  ) values (
    v_order_id, 'paymob', 'card', 'failed', 150, 'txn-verify-1',
    now() - interval '1 minute'
  );

  begin
    insert into public.payments (order_id, provider, method, status, amount, provider_reference)
    values (v_order_id, 'paymob', 'card', 'paid', 150, 'txn-verify-1');
  exception when unique_violation then
    v_duplicate_rejected := true;
  end;

  insert into verify_s12_results (check_name, result, details)
  values (
    'duplicate_transaction_rejected',
    case when v_duplicate_rejected then 'pass' else 'fail' end,
    'second row with the same provider_reference'
  );

  insert into public.payments (
    order_id, provider, method, status, amount, created_at
  ) values (v_order_id, 'paymob', 'card', 'pending', 150, now());

  select status into v_latest_status
    from public.payments
   where order_id = v_order_id
   order by created_at desc
   limit 1;

  insert into verify_s12_results (check_name, result, details)
  values (
    'latest_attempt_is_retry_row',
    case when v_latest_status = 'pending' then 'pass' else 'fail' end,
    'latest status is ' || coalesce(v_latest_status::text, 'null')
  );
end;
$$;

select check_name, result, details from verify_s12_results;

rollback;
