-- ============================================================
--  성탄 트리 · Supabase 스키마 (무료 플랜에서 그대로 실행)
--  Supabase 대시보드 > SQL Editor 에 붙여 넣고 RUN 하세요.
-- ============================================================

-- 1) 마음(메시지) 테이블 -------------------------------------
create table if not exists public.messages (
  id          text primary key,
  ornament    text not null default 'heart',
  message     text not null,
  name        text not null default '익명',
  created_at  timestamptz not null default now()
);

create index if not exists messages_created_at_idx
  on public.messages (created_at);

-- 2) 트리 설정(제목·모임 이름·부제·디자인·눈) -----------------
create table if not exists public.tree_settings (
  key    text primary key,
  value  text not null
);

-- 3) 행 수준 보안 (RLS) --------------------------------------
alter table public.messages      enable row level security;
alter table public.tree_settings enable row level security;

-- 누구나 읽을 수 있고, 새 글은 넣을 수만 있습니다. (수정·삭제 불가)
drop policy if exists "read messages"   on public.messages;
drop policy if exists "insert messages" on public.messages;
create policy "read messages"   on public.messages for select using (true);
create policy "insert messages" on public.messages for insert
  with check (
    char_length(message) between 1 and 80
    and char_length(name) <= 20
    and char_length(ornament) <= 20
  );

-- 설정은 읽기 + upsert(제목 바꾸기)를 허용합니다.
drop policy if exists "read settings"   on public.tree_settings;
drop policy if exists "insert settings" on public.tree_settings;
drop policy if exists "update settings" on public.tree_settings;
create policy "read settings"   on public.tree_settings for select using (true);
create policy "insert settings" on public.tree_settings for insert with check (true);
create policy "update settings" on public.tree_settings for update using (true);

-- ============================================================
-- 참고
-- * 설정까지 운영자만 바꾸게 하려면 "insert settings" / "update settings"
--   정책을 지우세요. 그러면 제목·디자인은 대시보드(service_role)에서만
--   바꿀 수 있고, 앱에서는 이 기기 저장소(localStorage) 값만 바뀝니다.
-- * 욕설·도배가 문제가 되면 messages 에 신고/숨김 컬럼을 두거나
--   Cloudflare Turnstile 같은 캡차를 Pages Functions 로 붙이세요.
-- * 개인정보를 오래 두지 않으려면 1월 초에 아래를 실행해 정리합니다.
--     delete from public.messages where created_at < '2027-01-15';
-- ============================================================
