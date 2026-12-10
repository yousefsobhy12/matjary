-- Matjary S7 fix round: Arabic search normalization.
--
-- Customers type ايفون, أيفون and آيفون interchangeably, and ي/ى,
-- ة/ه, ؤ/و, ئ/ي the same way. Searching the raw names misses
-- those spellings, so the products table gains generated
-- normalized name columns and the app searches those instead.
-- The app normalizes the typed term with the exact same rules
-- (lib/features/catalog/domain/search_normalizer.dart); keep the
-- two implementations in step.
--
-- Generated columns need no backfill and stay correct for every
-- future insert/update. RLS and the table-level SELECT grant
-- already cover the new columns.

create extension if not exists pg_trgm;

create or replace function public.normalize_search_text(input text)
returns text
language sql
immutable
strict
as $$
  select lower(
    translate(
      translate(
        translate(input, 'أإآٱىةؤئ', 'اااايهوي'),
        'ًٌٍَُِّْٰـ',
        ''
      ),
      '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹',
      '01234567890123456789'
    )
  )
$$;

comment on function public.normalize_search_text(text) is
  'Search normalization: Arabic letter variants unified, diacritics/tatweel dropped, Arabic-Indic digits to Western, lowercased. Mirrored in the app search_normalizer.dart.';

alter table public.products
  add column if not exists name_ar_search text
    generated always as (public.normalize_search_text(name_ar)) stored,
  add column if not exists name_en_search text
    generated always as (public.normalize_search_text(name_en)) stored;

comment on column public.products.name_ar_search is
  'Generated normalized Arabic name for catalog search.';
comment on column public.products.name_en_search is
  'Generated normalized English name for catalog search.';

-- Trigram indexes make the %term% contains search fast as the
-- catalog grows past the seed size.
create index if not exists products_name_ar_search_trgm_idx
  on public.products using gin (name_ar_search gin_trgm_ops);
create index if not exists products_name_en_search_trgm_idx
  on public.products using gin (name_en_search gin_trgm_ops);
