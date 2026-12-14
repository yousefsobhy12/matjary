-- Matjary S12 fix: table privileges for the payment Edge
-- Functions.
--
-- Automatic API grants are DISABLED on this project (S4), and
-- the S4 grants migration only granted anon/authenticated.
-- service_role bypasses RLS but still needs table privileges,
-- so paymob-create-intention failed its very first orders
-- lookup with permission denied (the app showed "Online
-- payment unavailable") and paymob-webhook would have failed
-- the same way settling payments. Grant exactly what the two
-- functions use, nothing more:
--   create-intention: orders SELECT; payments SELECT/INSERT/UPDATE
--   webhook:          orders SELECT/UPDATE; payments SELECT/INSERT/UPDATE
grant select, update on table public.orders to service_role;
grant select, insert, update on table public.payments to service_role;
