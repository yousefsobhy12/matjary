-- Matjary S4 (4/4): product image storage bucket + realtime for orders.
--
-- Bucket is public-read: product images are catalog content, and public
-- buckets serve files without per-request auth (fast, CDN-cacheable).
-- Uploads happen only with the service_role key from the local upload
-- script (scripts/upload_product_images.py) -- there are deliberately no
-- client insert/update/delete policies on storage.objects.

insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true)
on conflict (id) do nothing;

-- No SELECT policy on storage.objects: a public bucket already serves
-- direct file URLs without auth, and a broad select policy would also let
-- clients list every file in the bucket via the API, which the app never
-- needs (image paths come from the catalog tables).
drop policy if exists product_images_public_read on storage.objects;

-- Live order status + courier tracking in the app. RLS still applies to
-- realtime payloads, so a user only receives their own orders/tracking
-- (see the select-own policies in migration 2).
-- Guarded so re-running, or a project where a table was already added from
-- the dashboard, does not error with "already member of publication".
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    if not exists (
      select 1
        from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'orders'
    ) then
      alter publication supabase_realtime add table public.orders;
    end if;

    if not exists (
      select 1
        from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'delivery_tracking'
    ) then
      alter publication supabase_realtime add table public.delivery_tracking;
    end if;
  else
    raise notice 'supabase_realtime publication not found; skipping realtime setup';
  end if;
end;
$$;
