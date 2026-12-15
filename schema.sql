-- =====================================================================
-- 아마존 브랜드샵 디자인 아카이브 — Supabase 스키마
-- Supabase 대시보드 > SQL Editor 에 전체를 붙여넣고 Run 하세요.
-- 여러 번 실행해도 안전하도록(idempotent) 작성했습니다.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- 1) 배너 테이블
-- ---------------------------------------------------------------------
create table if not exists public.banners (
  id           uuid primary key default gen_random_uuid(),
  created_at   timestamptz not null default now(),
  image_path   text not null,                       -- storage 경로 (banners 버킷 안)
  width        int,
  height       int,
  brand        text not null check (char_length(brand) between 1 and 80),
  region       text not null check (region in ('domestic', 'global')),  -- 국내 / 해외
  year         smallint check (year is null or year between 2000 and 2100), -- 집행 연도
  season       text not null check (char_length(season) between 1 and 60),
  format       text not null check (char_length(format) between 1 and 60),
  source_url   text check (source_url is null or char_length(source_url) <= 500),
  note         text check (note is null or char_length(note) <= 500),
  uploader     text check (uploader is null or char_length(uploader) <= 60),
  status       text not null default 'pending'
               check (status in ('pending', 'approved', 'rejected')),
  reviewed_at  timestamptz
);

create index if not exists banners_status_created_idx
  on public.banners (status, created_at desc);

-- 이전 버전에서 만든 테이블에도 연도 컬럼 보장
alter table public.banners add column if not exists year smallint
  check (year is null or year between 2000 and 2100);

-- ---------------------------------------------------------------------
-- 2) 관리자 목록 (관리자 계정 1개를 여기에 등록)
--    API로는 아무도 읽거나 쓸 수 없고, SQL Editor 에서만 관리합니다.
-- ---------------------------------------------------------------------
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.admins enable row level security;
revoke all on public.admins from anon, authenticated;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.admins where user_id = auth.uid());
$$;

grant execute on function public.is_admin() to anon, authenticated;

-- ---------------------------------------------------------------------
-- 3) 행 단위 보안(RLS)
--    - 누구나: 승인된 배너만 조회 / '대기(pending)' 상태로만 제출 가능
--    - 관리자: 전체 조회·수정·삭제, 바로 승인 상태로 등록 가능
-- ---------------------------------------------------------------------
alter table public.banners enable row level security;

drop policy if exists "read approved or admin" on public.banners;
create policy "read approved or admin" on public.banners
  for select to anon, authenticated
  using (status = 'approved' or public.is_admin());

drop policy if exists "submit pending or admin" on public.banners;
create policy "submit pending or admin" on public.banners
  for insert to anon, authenticated
  with check (
    (status = 'pending' and reviewed_at is null)
    or public.is_admin()
  );

drop policy if exists "admin update" on public.banners;
create policy "admin update" on public.banners
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "admin delete" on public.banners;
create policy "admin delete" on public.banners
  for delete to authenticated
  using (public.is_admin());

grant select, insert on public.banners to anon, authenticated;
grant update, delete on public.banners to authenticated;

-- ---------------------------------------------------------------------
-- 4) 이미지 저장소 (Storage 버킷)
--    공개 버킷: 이미지 URL로 누구나 볼 수 있음 (게시판 노출은 승인된 것만)
--    파일당 10MB, 이미지 형식만 허용
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('banners', 'banners', true, 10485760,
        array['image/jpeg', 'image/png', 'image/webp', 'image/gif'])
on conflict (id) do update
  set public             = excluded.public,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "banners: anyone upload to uploads/" on storage.objects;
create policy "banners: anyone upload to uploads/" on storage.objects
  for insert to anon, authenticated
  with check (bucket_id = 'banners' and (storage.foldername(name))[1] = 'uploads');

drop policy if exists "banners: admin read" on storage.objects;
create policy "banners: admin read" on storage.objects
  for select to authenticated
  using (bucket_id = 'banners' and public.is_admin());

drop policy if exists "banners: admin update" on storage.objects;
create policy "banners: admin update" on storage.objects
  for update to authenticated
  using (bucket_id = 'banners' and public.is_admin());

drop policy if exists "banners: admin delete" on storage.objects;
create policy "banners: admin delete" on storage.objects
  for delete to authenticated
  using (bucket_id = 'banners' and public.is_admin());

-- =====================================================================
-- 5) 관리자 등록 (관리자 계정을 Authentication > Users 에서 만든 뒤 실행)
--    아래 이메일을 실제 관리자 이메일로 바꾸고, 주석(--)을 지운 뒤 실행하세요.
-- =====================================================================
-- insert into public.admins (user_id)
-- select id from auth.users where email = 'admin@example.com'
-- on conflict do nothing;
