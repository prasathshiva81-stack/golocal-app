-- ============================================================
--  GoLocal — Supabase Database Setup  (v2 — fixed schema)
--  Run this entire file in: Supabase → SQL Editor → New Query
-- ============================================================

-- ── Extensions ───────────────────────────────────────────────
create extension if not exists "uuid-ossp";

-- ── Drop old tables if re-running (safe re-run) ───────────────
drop table if exists favorites        cascade;
drop table if exists bookings         cascade;
drop table if exists folklore_content cascade;
drop table if exists food_items       cascade;
drop table if exists artisans         cascade;
drop table if exists user_profiles    cascade;

-- Drop old trigger and function if re-running
drop trigger if exists on_auth_user_created on auth.users;
drop function if exists public.handle_new_user();

-- ── 1. USER PROFILES ─────────────────────────────────────────
-- Column names match UserProfile.fromJson() / toJson() EXACTLY
create table public.user_profiles (
  id              uuid primary key references auth.users(id) on delete cascade,
  email           text unique not null,
  full_name       text not null default '',
  avatar_url      text,
  phone_number    text,          -- matches json['phone_number']
  location        text,
  bio             text,
  role            text not null default 'customer',   -- matches json['role']
  is_verified     boolean not null default false,     -- matches json['is_verified']
  location_point  text,          -- stores 'POINT(lng lat)' string
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

-- Auto-create a minimal profile the moment a user signs up
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.user_profiles (id, email, full_name, role, is_verified)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', split_part(new.email, '@', 1)),
    'customer',
    false
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ── 2. ARTISANS ──────────────────────────────────────────────
create table public.artisans (
  id              uuid primary key default uuid_generate_v4(),
  user_id         uuid references public.user_profiles(id) on delete set null,
  name            text not null,
  description     text not null,
  category        text not null default 'other',
  image_url       text,
  location        text not null default '',
  rating          numeric(3,2) not null default 0,
  review_count    int not null default 0,
  is_verified     boolean not null default false,
  story           text,
  skills          text[] not null default '{}',
  whatsapp_number text,
  latitude        double precision,
  longitude       double precision,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

-- ── 3. FOOD ITEMS ────────────────────────────────────────────
create table public.food_items (
  id            uuid primary key default uuid_generate_v4(),
  name          text not null,
  description   text not null,
  image_url     text,
  category      text not null default 'other',
  location      text not null default '',
  rating        numeric(3,2) not null default 0,
  review_count  int not null default 0,
  price         numeric(10,2),
  restaurant    text,
  is_vegetarian boolean not null default true,
  is_vegan      boolean not null default false,
  ingredients   text[] not null default '{}',
  latitude      double precision,
  longitude     double precision,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- ── 4. FOLKLORE CONTENT ──────────────────────────────────────
create table public.folklore_content (
  id            uuid primary key default uuid_generate_v4(),
  title         text not null,
  description   text not null,
  image_url     text,
  type          text not null default 'other',
  location      text not null default '',
  rating        numeric(3,2) not null default 0,
  review_count  int not null default 0,
  origin        text,
  significance  text,
  tags          text[] not null default '{}',
  video_url     text,
  audio_url     text,
  latitude      double precision,
  longitude     double precision,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

-- ── 5. BOOKINGS ──────────────────────────────────────────────
create table public.bookings (
  id           uuid primary key default uuid_generate_v4(),
  user_id      uuid not null references public.user_profiles(id) on delete cascade,
  artisan_id   uuid references public.artisans(id) on delete set null,
  artisan_name text,
  service      text not null,
  booking_date timestamptz not null,
  status       text not null default 'pending',
  amount       numeric(10,2),
  notes        text,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- ── 6. FAVORITES ─────────────────────────────────────────────
create table public.favorites (
  id         uuid primary key default uuid_generate_v4(),
  user_id    uuid not null references public.user_profiles(id) on delete cascade,
  item_type  text not null,
  item_id    uuid not null,
  created_at timestamptz not null default now(),
  unique(user_id, item_type, item_id)
);

-- ── ROW LEVEL SECURITY ────────────────────────────────────────
alter table public.user_profiles   enable row level security;
alter table public.artisans        enable row level security;
alter table public.food_items      enable row level security;
alter table public.folklore_content enable row level security;
alter table public.bookings        enable row level security;
alter table public.favorites       enable row level security;

-- user_profiles
create policy "profiles_read_all"   on public.user_profiles for select using (true);
create policy "profiles_insert_own" on public.user_profiles for insert with check (auth.uid() = id);
create policy "profiles_update_own" on public.user_profiles for update using (auth.uid() = id);
create policy "profiles_delete_own" on public.user_profiles for delete using (auth.uid() = id);

-- artisans, food_items, folklore_content — public read
create policy "artisans_read"    on public.artisans         for select using (true);
create policy "artisans_insert"  on public.artisans         for insert with check (auth.uid() = user_id);
create policy "artisans_update"  on public.artisans         for update using (auth.uid() = user_id);
create policy "food_read"        on public.food_items       for select using (true);
create policy "folklore_read"    on public.folklore_content for select using (true);

-- bookings, favorites — own rows only
create policy "bookings_own"  on public.bookings  for all using (auth.uid() = user_id);
create policy "favorites_own" on public.favorites for all using (auth.uid() = user_id);

-- ── SEED DATA ─────────────────────────────────────────────────
insert into public.artisans (name, description, category, image_url, location, rating, review_count, is_verified, skills, whatsapp_number, latitude, longitude) values
  ('Rajan Pottery Works',  'Traditional terracotta pottery passed down 4 generations',        'pottery',     'https://images.unsplash.com/photo-1565193566173-7a0ee3dbe261?w=500', 'Pondicherry', 4.8, 124, true,  ARRAY['Terracotta','Glazed pottery','Decorative tiles'], '+919876543210', 11.9390, 79.8170),
  ('Meera Handlooms',      'Handwoven silk and cotton using traditional techniques',           'weaving',     'https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=500', 'Pondicherry', 4.6, 89,  true,  ARRAY['Silk weaving','Cotton textiles','Block printing'], null,            11.9350, 79.8150),
  ('Arjun Wood Craft',     'Intricate wood carvings inspired by temple art',                  'woodCarving', 'https://images.unsplash.com/photo-1608501078713-8e445a709b39?w=500', 'Pondicherry', 4.7, 67,  false, ARRAY['Temple carvings','Furniture','Decorative panels'], null,           11.9500, 79.8050),
  ('Lakshmi Jewellers',    'Traditional South Indian gold and silver jewellery',              'jewelry',     'https://images.unsplash.com/photo-1515562141207-7a88fb7ce338?w=500', 'Pondicherry', 4.9, 210, true,  ARRAY['Gold jewellery','Silver work','Filigree'],          '+919876543211', 11.9380, 79.8200);

insert into public.food_items (name, description, image_url, category, location, rating, review_count, price, restaurant, is_vegetarian, is_vegan, ingredients, latitude, longitude) values
  ('Pondicherry Laddu',  'Sweet gram flour spheres with cardamom and dry fruits',      'https://images.unsplash.com/photo-1606313564200-e75d5e30476c?w=500', 'sweets',      'MG Road, Pondicherry',         4.7, 234, 60,  'Ananda Bhavan Sweets',        true,  false, ARRAY['Gram flour','Ghee','Sugar','Cardamom'], 11.9420, 79.8200),
  ('Fish Curry Thali',   'Traditional Pondicherry fish curry with rice and rasam',     'https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=500', 'traditional', 'Tamil Quarter, Pondicherry',   4.8, 456, 180, 'Sathyam Traditional Foods',   false, false, ARRAY['Fish','Tamarind','Tomato','Spices'],    11.9440, 79.8120),
  ('Filter Coffee',      'Strong South Indian filter coffee with frothy milk',         'https://images.unsplash.com/photo-1571934811356-5cc061b6821f?w=500', 'beverages',   'Old Bus Stand, Pondicherry',   4.9, 890, 20,  'Tamil Traditional Tea Stall', true,  false, ARRAY['Coffee decoction','Milk','Sugar'],      11.9480, 79.8080),
  ('Masala Dosa',        'Crispy rice crepe with spiced potato filling and chutneys',  'https://images.unsplash.com/photo-1630383249896-424e482df921?w=500', 'streetFood',  'French Quarter, Pondicherry',  4.6, 345, 80,  'Murugan Tiffin Centre',       true,  true,  ARRAY['Rice batter','Potato','Onion','Oil'],   11.9310, 79.8270);

insert into public.folklore_content (title, description, image_url, type, location, rating, review_count, origin, significance, tags, latitude, longitude) values
  ('The Legend of Ariyankuppam River', 'An ancient tale of fishermen who prayed to the sea goddess for protection after a great storm.',  'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=500', 'legend',   'Ariyankuppam, Pondicherry', 4.5, 89,  '17th century',       'Sacred status of the river for local fishermen',       ARRAY['river','fishermen','goddess'], 11.9100, 79.8300),
  ('Karagattam Dance Tradition',       'Vibrant folk dance where dancers balance a pot on their head — offered to rain goddess Mariamman.', 'https://images.unsplash.com/photo-1504609773096-104ff2c73ba4?w=500', 'dance',    'Villupuram, Tamil Nadu',    4.7, 156, 'Ancient Tamil',      'Cultural offering to rain goddess at harvest time',    ARRAY['dance','festival','goddess'],  11.9200, 79.4900),
  ('Pongal Harvest Festival',          'Four-day harvest festival — Bhogi, Thai Pongal, Mattu Pongal, Kaanum Pongal.',                    'https://images.unsplash.com/photo-1609630875171-b1321377ee65?w=500', 'festival', 'Tamil Nadu',                4.9, 432, 'Sangam era 200 BCE', 'Thanksgiving to sun god and cattle for the harvest',  ARRAY['festival','harvest','sun'],    11.9416, 79.8083),
  ('Story of Saint Ramalinga',         'Mystical journey of Saint Ramalinga Vallalar who attained divine light and preached compassion.',  'https://images.unsplash.com/photo-1492691527719-9d1e07e534b4?w=500', 'story',    'Vadalur, Tamil Nadu',       4.8, 201, '19th century',       'Foundation of Samarasa Sutha Sanmarga philosophy',    ARRAY['saint','spiritual','hymns'],   11.5550, 79.5620);

-- ── EMAIL CONFIRMATION ───────────────────────────────────────────────────────
-- Email confirmation is ON by default in Supabase — this is correct and secure.
-- After signing up, users get a verification email. They click the link, 
-- then come back and log in. The app now shows clear instructions for this.
--
-- If you want to disable it for testing only:
-- Supabase → Authentication → Providers → Email → toggle OFF "Confirm email"
-- (Turn it back ON for production)

select 'GoLocal database setup complete! ✅' as status;
