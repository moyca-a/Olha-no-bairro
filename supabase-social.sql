-- Migração social do Olho no Bairro
-- Execute no SQL Editor do Supabase. Não apaga publicações nem perfis existentes.

create extension if not exists pgcrypto;

-- Campos adicionais do perfil e da publicação.
alter table public.profiles add column if not exists bio text not null default '';
alter table public.profiles add column if not exists avatar_url text;
alter table public.profiles add column if not exists updated_at timestamptz not null default now();

alter table public.posts add column if not exists image_url text;
alter table public.posts add column if not exists category text not null default 'Outros';
alter table public.posts add column if not exists bairro text;
alter table public.posts add column if not exists rua text;
alter table public.posts add column if not exists ponto_referencia text;

-- Curtidas em publicações: uma por pessoa em cada publicação.
create table if not exists public.post_likes (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

-- Favoritos privados por conta.
create table if not exists public.post_favorites (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

-- Comentários sincronizados.
create table if not exists public.post_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  content text not null check (char_length(trim(content)) between 1 and 400),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Curtidas em comentários.
create table if not exists public.comment_likes (
  comment_id uuid not null references public.post_comments(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (comment_id, user_id)
);

-- Republicações e seguidores.
create table if not exists public.post_reposts (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table if not exists public.user_follows (
  follower_id uuid not null references auth.users(id) on delete cascade,
  following_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, following_id),
  check (follower_id <> following_id)
);

-- Índices para o feed e as interações.
create index if not exists post_comments_post_created_idx on public.post_comments (post_id, created_at desc);
create index if not exists post_likes_post_idx on public.post_likes (post_id);
create index if not exists post_reposts_post_idx on public.post_reposts (post_id);
create index if not exists user_follows_following_idx on public.user_follows (following_id);

-- RLS
alter table public.profiles enable row level security;
alter table public.posts enable row level security;
alter table public.post_likes enable row level security;
alter table public.post_favorites enable row level security;
alter table public.post_comments enable row level security;
alter table public.comment_likes enable row level security;
alter table public.post_reposts enable row level security;
alter table public.user_follows enable row level security;

-- Perfis: leitura pública e cada pessoa altera somente o próprio.
drop policy if exists "olho_profiles_read_all" on public.profiles;
create policy "olho_profiles_read_all" on public.profiles
for select to anon, authenticated using (true);
drop policy if exists "olho_profiles_insert_own" on public.profiles;
create policy "olho_profiles_insert_own" on public.profiles
for insert to authenticated with check (auth.uid() = id);
drop policy if exists "olho_profiles_update_own" on public.profiles;
create policy "olho_profiles_update_own" on public.profiles
for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

-- Publicações.
drop policy if exists "olho_posts_read_all" on public.posts;
create policy "olho_posts_read_all" on public.posts
for select to anon, authenticated using (true);
drop policy if exists "olho_posts_insert_own" on public.posts;
create policy "olho_posts_insert_own" on public.posts
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "olho_posts_update_own" on public.posts;
create policy "olho_posts_update_own" on public.posts
for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "olho_posts_delete_own" on public.posts;
create policy "olho_posts_delete_own" on public.posts
for delete to authenticated using (auth.uid() = user_id);

-- Curtidas.
drop policy if exists "olho_post_likes_read" on public.post_likes;
create policy "olho_post_likes_read" on public.post_likes
for select to anon, authenticated using (true);
drop policy if exists "olho_post_likes_insert_own" on public.post_likes;
create policy "olho_post_likes_insert_own" on public.post_likes
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "olho_post_likes_delete_own" on public.post_likes;
create policy "olho_post_likes_delete_own" on public.post_likes
for delete to authenticated using (auth.uid() = user_id);

-- Favoritos: cada conta enxerga e gerencia somente os próprios.
drop policy if exists "olho_favorites_read_own" on public.post_favorites;
create policy "olho_favorites_read_own" on public.post_favorites
for select to authenticated using (auth.uid() = user_id);
drop policy if exists "olho_favorites_insert_own" on public.post_favorites;
create policy "olho_favorites_insert_own" on public.post_favorites
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "olho_favorites_delete_own" on public.post_favorites;
create policy "olho_favorites_delete_own" on public.post_favorites
for delete to authenticated using (auth.uid() = user_id);

-- Comentários.
drop policy if exists "olho_comments_read" on public.post_comments;
create policy "olho_comments_read" on public.post_comments
for select to anon, authenticated using (true);
drop policy if exists "olho_comments_insert_own" on public.post_comments;
create policy "olho_comments_insert_own" on public.post_comments
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "olho_comments_update_own" on public.post_comments;
create policy "olho_comments_update_own" on public.post_comments
for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "olho_comments_delete_own" on public.post_comments;
create policy "olho_comments_delete_own" on public.post_comments
for delete to authenticated using (auth.uid() = user_id);

-- Curtidas em comentários.
drop policy if exists "olho_comment_likes_read" on public.comment_likes;
create policy "olho_comment_likes_read" on public.comment_likes
for select to anon, authenticated using (true);
drop policy if exists "olho_comment_likes_insert_own" on public.comment_likes;
create policy "olho_comment_likes_insert_own" on public.comment_likes
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "olho_comment_likes_delete_own" on public.comment_likes;
create policy "olho_comment_likes_delete_own" on public.comment_likes
for delete to authenticated using (auth.uid() = user_id);

-- Republicações.
drop policy if exists "olho_reposts_read" on public.post_reposts;
create policy "olho_reposts_read" on public.post_reposts
for select to anon, authenticated using (true);
drop policy if exists "olho_reposts_insert_own" on public.post_reposts;
create policy "olho_reposts_insert_own" on public.post_reposts
for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "olho_reposts_delete_own" on public.post_reposts;
create policy "olho_reposts_delete_own" on public.post_reposts
for delete to authenticated using (auth.uid() = user_id);

-- Seguidores.
drop policy if exists "olho_follows_read" on public.user_follows;
create policy "olho_follows_read" on public.user_follows
for select to authenticated using (true);
drop policy if exists "olho_follows_insert_own" on public.user_follows;
create policy "olho_follows_insert_own" on public.user_follows
for insert to authenticated with check (auth.uid() = follower_id);
drop policy if exists "olho_follows_delete_own" on public.user_follows;
create policy "olho_follows_delete_own" on public.user_follows
for delete to authenticated using (auth.uid() = follower_id);

-- Buckets públicos para que as imagens apareçam no feed e nos perfis.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars', 'avatars', true, 5242880, array['image/jpeg','image/png','image/webp','image/gif']),
  ('post-images', 'post-images', true, 8388608, array['image/jpeg','image/png','image/webp','image/gif'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "olho_public_images_read" on storage.objects;
create policy "olho_public_images_read" on storage.objects
for select to anon, authenticated
using (bucket_id in ('avatars', 'post-images'));

drop policy if exists "olho_user_upload_own_images" on storage.objects;
create policy "olho_user_upload_own_images" on storage.objects
for insert to authenticated
with check (
  bucket_id in ('avatars', 'post-images')
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "olho_user_update_own_images" on storage.objects;
create policy "olho_user_update_own_images" on storage.objects
for update to authenticated
using (
  bucket_id in ('avatars', 'post-images')
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id in ('avatars', 'post-images')
  and (storage.foldername(name))[1] = auth.uid()::text
);

drop policy if exists "olho_user_delete_own_images" on storage.objects;
create policy "olho_user_delete_own_images" on storage.objects
for delete to authenticated
using (
  bucket_id in ('avatars', 'post-images')
  and (storage.foldername(name))[1] = auth.uid()::text
);

-- Atualização em tempo real das tabelas sociais.
do $$
declare t text;
begin
  foreach t in array array['posts','profiles','post_likes','post_favorites','post_comments','comment_likes','post_reposts','user_follows']
  loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception
      when duplicate_object then null;
      when undefined_object then raise notice 'A publicação supabase_realtime não está disponível.';
    end;
  end loop;
end $$;
