-- Yogis — member profile pictures (emoji or uploaded photo)
-- Run in the Supabase SQL editor AFTER schema.sql. Safe to re-run.
--
-- * members.avatar_emoji : an emoji chosen from the picker on /account
-- * members.avatar_path  : path of an uploaded photo inside the `avatars` bucket
-- * `avatars` bucket     : PUBLIC (photos are viewable by anyone who has the link),
--                          1 MB limit, JPEG/PNG/WebP only. Each member can only
--                          write inside their own folder (<user id>/...).
--
-- The site resizes photos to 256x256 JPEG in the browser before uploading.

alter table members add column if not exists avatar_emoji text;
alter table members add column if not exists avatar_path  text;

alter table members drop constraint if exists members_avatar_emoji_len;
alter table members add  constraint members_avatar_emoji_len
  check (avatar_emoji is null or char_length(avatar_emoji) <= 8);

-- A member can only point at a file inside their own folder.
alter table members drop constraint if exists members_avatar_path_own;
alter table members add  constraint members_avatar_path_own
  check (avatar_path is null or avatar_path like id::text || '/%');

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 1048576, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Public bucket: anyone can VIEW a photo by its URL. These policies control who
-- can list / upload / replace / delete, and only inside their own folder.
drop policy if exists "avatars select own" on storage.objects;
drop policy if exists "avatars insert own" on storage.objects;
drop policy if exists "avatars update own" on storage.objects;
drop policy if exists "avatars delete own" on storage.objects;

create policy "avatars select own" on storage.objects for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars insert own" on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars update own" on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars delete own" on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

-- Sanity check (run separately):
--   select column_name from information_schema.columns
--    where table_name = 'members' and column_name like 'avatar%';
--   select id, public, file_size_limit from storage.buckets where id = 'avatars';
