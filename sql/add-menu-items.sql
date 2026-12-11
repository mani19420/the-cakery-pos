-- =====================================================================
-- The Cakery POS — menu_items table fix
-- =====================================================================
-- KAB CHALAYEIN: agar POS → Manage Menu (On/Off) mein toggle karte
-- waqt ye error aaye:
--   "Could not find the table 'public.menu_items' in the schema cache"
-- to aapke Supabase mein menu_items table bani hi nahi hai — menu
-- filhaal local file se chal raha hai, isliye On/Off save nahi hota.
--
-- FIX: Supabase Dashboard → SQL Editor → New Query →
--      poora file paste karein → Run.
--
-- SAFE TO RE-RUN: sab statements IF NOT EXISTS / drop-if-exists hain.
-- orders, staff_users, tax_settings, brand_settings ko bilkul nahi
-- chhedta — sirf menu_items banata hai.
-- =====================================================================

-- 1. Table
create table if not exists public.menu_items (
  id              text primary key,           -- e.g. 'br01', 'vi05'
  name            text not null,
  category        text not null,              -- 'breads', 'viennoiserie', ...
  price           numeric not null default 0,
  original_price  numeric,                     -- nullable, for "sale" items
  description     text default '',
  emoji           text default '🍽️',
  image_url       text default '',            -- optional real photo
  popular         boolean not null default false,
  available       boolean not null default true,  -- set false to hide temporarily
  sort_order      integer not null default 0,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

-- 2. updated_at trigger (orders already use this function; create-if-missing)
create or replace function public.handle_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_menu_updated on public.menu_items;
create trigger trg_menu_updated
  before update on public.menu_items
  for each row execute function public.handle_updated_at();

-- 3. Indexes
create index if not exists idx_menu_items_category   on public.menu_items(category);
create index if not exists idx_menu_items_available  on public.menu_items(available);

-- 4. Row Level Security + open policies (anon public ordering system)
alter table public.menu_items enable row level security;

drop policy if exists "Anyone can read menu" on public.menu_items;
create policy "Anyone can read menu"
  on public.menu_items for select
  to anon, authenticated
  using (true);

drop policy if exists "Admin can write menu" on public.menu_items;
create policy "Admin can write menu"
  on public.menu_items for insert
  to anon, authenticated
  with check (true);

drop policy if exists "Admin can update menu" on public.menu_items;
create policy "Admin can update menu"
  on public.menu_items for update
  to anon, authenticated
  using (true)
  with check (true);

drop policy if exists "Admin can delete menu" on public.menu_items;
create policy "Admin can delete menu"
  on public.menu_items for delete
  to anon, authenticated
  using (true);

-- 5. Realtime — customer menu instantly hides an item when toggled OFF.
--    NOTE: agar "already a member of publication" error aaye to wo
--    harmless hai (table pehle se publication mein hai).
alter publication supabase_realtime add table public.menu_items;
