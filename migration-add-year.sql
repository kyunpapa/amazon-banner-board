-- =====================================================================
-- 연도 항목 추가 (2026-12-15)
-- 기존 banners 테이블에 year 컬럼을 추가하고,
-- 시즌에 섞여 있던 연도('홀리데이 2026' 등)를 연도 칸으로 옮깁니다.
-- 여러 번 실행해도 안전합니다.
-- =====================================================================

alter table public.banners
  add column if not exists year smallint
  check (year is null or year between 2000 and 2100);

create index if not exists banners_year_idx on public.banners (year desc);

-- 시즌 글자에 4자리 연도가 들어 있으면 연도 칸으로 옮기고 시즌에서는 지움
update public.banners
set year   = coalesce(year, substring(season from '(20[0-9]{2})')::smallint),
    season = btrim(regexp_replace(
               regexp_replace(season, '\s*\(?20[0-9]{2}\s*년?\)?\s*', ' ', 'g'),
               '\s+', ' ', 'g'))
where season ~ '20[0-9]{2}';

-- 결과 확인
select status, year, season, brand, format from public.banners order by created_at desc;
