-- ============================================================
--  성탄 트리 · Supabase 스키마 (무료 플랜에서 그대로 실행)
--  Supabase 대시보드 > SQL Editor 에 붙여 넣고 RUN 하세요.
--  이미 한 번 실행한 프로젝트라면 이 파일을 다시 RUN 해도 됩니다
--  (alter ... add column if not exists / create or replace 사용).
--
--  2026-12-15 갱신 내용
--   · messages.team 열 추가 — 한 DB로 여러 모임 트리(명덕 4가족 / 장성교회 초등부 JSC 등)를
--     나눠 씁니다. 기존 글은 모두 'default'(명덕 4가족)로 남습니다.
--   · 관리자 삭제 함수 delete_message_as_admin 추가 — 관리자 비밀번호를 아는 사람이
--     작성자 비밀번호 없이 글 하나를 지울 수 있습니다(해시만 대조, 평문 없음).
--   · 고치기·지우기 함수에 p_team 추가(팀이 다르면 건드리지 못함).
-- ============================================================

-- 1) 마음(메시지) 테이블 -------------------------------------
create table if not exists public.messages (
  id          text primary key,
  ornament    text not null default 'heart',
  message     text not null,
  name        text not null default '익명',
  created_at  timestamptz not null default now()
);

-- 남길 때 정한 숫자 4자리 비밀번호의 해시. 평문은 저장하지 않습니다.
alter table public.messages add column if not exists pin_hash text;

-- 목록에서 '비밀번호가 있는 글'인지만 알려 주기 위한 열 (해시는 목록에 싣지 않음)
alter table public.messages add column if not exists has_pin boolean
  generated always as (pin_hash is not null) stored;

-- 어느 모임의 트리인가 (default = 명덕 4가족, JSC = 장성교회 초등부 …)
alter table public.messages add column if not exists team text not null default 'default';

create index if not exists messages_created_at_idx
  on public.messages (created_at);
create index if not exists messages_team_created_idx
  on public.messages (team, created_at);

-- 2) 트리 설정(제목·모임 이름·부제·디자인·눈) -----------------
--    팀이 여러 개일 때 앱은 'JSC:title' 처럼 '팀이름:' 을 붙인 키를 씁니다.
--    (기본 팀 default 는 예전 키 그대로 — 기존 설정이 그대로 살아 있습니다)
create table if not exists public.tree_settings (
  key    text primary key,
  value  text not null
);

-- 3) 행 수준 보안 (RLS) --------------------------------------
alter table public.messages      enable row level security;
alter table public.tree_settings enable row level security;

-- 누구나 읽을 수 있고, 새 글은 넣을 수만 있습니다.
-- (수정·삭제는 아래 4)의 함수로만 — 함수가 비밀번호를 대조합니다)
drop policy if exists "read messages"   on public.messages;
drop policy if exists "insert messages" on public.messages;
create policy "read messages"   on public.messages for select using (true);
create policy "insert messages" on public.messages for insert
  with check (
    char_length(message) between 1 and 80
    and char_length(name) <= 20
    and char_length(ornament) <= 20
    and char_length(team) <= 40
    and (pin_hash is null or char_length(pin_hash) between 8 and 120)
  );

-- 설정은 읽기 + upsert(제목 바꾸기)를 허용합니다.
drop policy if exists "read settings"   on public.tree_settings;
drop policy if exists "insert settings" on public.tree_settings;
drop policy if exists "update settings" on public.tree_settings;
create policy "read settings"   on public.tree_settings for select using (true);
create policy "insert settings" on public.tree_settings for insert with check (true);
create policy "update settings" on public.tree_settings for update using (true);

-- 4) 비밀번호로 고치기 · 지우기 -------------------------------
-- 앱은 남길 때 정한 4자리 비밀번호를 해시로 바꿔 pin_hash 에 저장하고,
-- 고치거나 지울 때는 입력한 비밀번호로 계산한 해시 '후보들'을 넘깁니다.
-- (SHA-256 을 쓸 수 없는 화면에서는 단순 해시를 쓰므로 후보가 두 개일 수 있습니다.)
-- 저장된 pin_hash 와 하나라도 같을 때만 바뀌고, 팀(p_team)이 같은 글만 건드립니다.
-- SECURITY DEFINER: RLS(읽기·쓰기만 허용)를 지나 이 함수 안에서만 고치고 지웁니다.
-- (팀 인자가 늘어난 새 함수로 바꾸므로, 예전 함수는 먼저 지웁니다)
drop function if exists public.update_message_with_pin(text, text[], text, text, text);
drop function if exists public.delete_message_with_pin(text, text[]);

create or replace function public.update_message_with_pin(
  p_id         text,
  p_pin_hashes text[],
  p_ornament   text,
  p_message    text,
  p_name       text,
  p_team       text default 'default'
) returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  changed int := 0;
begin
  if p_id is null or p_message is null or char_length(btrim(p_message)) = 0
     or char_length(p_message) > 80 then
    return false;
  end if;
  update public.messages
     set ornament = coalesce(nullif(btrim(coalesce(p_ornament, '')), ''), ornament),
         message = p_message,
         name    = coalesce(nullif(btrim(coalesce(p_name, '')), ''), '익명')
   where id = p_id
     and team = coalesce(nullif(btrim(coalesce(p_team, '')), ''), 'default')
     and pin_hash is not null
     and pin_hash = any(coalesce(p_pin_hashes, array[]::text[]));
  get diagnostics changed = row_count;
  return changed > 0;
end;
$$;

create or replace function public.delete_message_with_pin(
  p_id         text,
  p_pin_hashes text[],
  p_team       text default 'default'
) returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  removed int := 0;
begin
  delete from public.messages
   where id = p_id
     and team = coalesce(nullif(btrim(coalesce(p_team, '')), ''), 'default')
     and pin_hash is not null
     and pin_hash = any(coalesce(p_pin_hashes, array[]::text[]));
  get diagnostics removed = row_count;
  return removed > 0;
end;
$$;

-- 5) 관리자 모드에서 글 하나 바로 지우기 -----------------------
-- 관리자 비밀번호(숫자 4자리)의 해시만 대조합니다. 평문은 어디에도 두지 않습니다.
-- 앱은 관리자 잠금을 풀 때 계산한 해시 후보들(SHA-256 · 단순 해시)을 넘깁니다.
-- 비밀번호를 남기지 않은 글도 지울 수 있지만, 관리자 해시가 맞아야만 지워집니다.
create or replace function public.delete_message_as_admin(
  p_id           text,
  p_admin_hashes text[],
  p_team         text default 'default'
) returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  removed  int := 0;
  ok_admin boolean;
begin
  if p_id is null or p_admin_hashes is null then
    return false;
  end if;
  ok_admin := coalesce(p_admin_hashes && array[
    's256-636ef767fab762ef55fa10e3d7b971b679c624a955a7f8f0b6de86f730ee392b',
    'f1-a01274360e12f4c4'
  ]::text[], false);
  if not ok_admin then
    return false;
  end if;
  delete from public.messages
   where id = p_id
     and team = coalesce(nullif(btrim(coalesce(p_team, '')), ''), 'default');
  get diagnostics removed = row_count;
  return removed > 0;
end;
$$;

revoke all on function public.update_message_with_pin(text, text[], text, text, text, text) from public;
revoke all on function public.delete_message_with_pin(text, text[], text) from public;
revoke all on function public.delete_message_as_admin(text, text[], text) from public;
grant execute on function public.update_message_with_pin(text, text[], text, text, text, text) to anon, authenticated;
grant execute on function public.delete_message_with_pin(text, text[], text) to anon, authenticated;
grant execute on function public.delete_message_as_admin(text, text[], text) to anon, authenticated;

-- ============================================================
-- 참고
-- * 설정까지 운영자만 바꾸게 하려면 "insert settings" / "update settings"
--   정책을 지우세요. 그러면 제목·디자인은 대시보드(service_role)에서만
--   바꿀 수 있고, 앱에서는 이 기기 저장소(localStorage) 값만 바뀝니다.
-- * 비밀번호를 잊은 글은 앱에서 고칠 수 없습니다. 관리자 모드에서 지우거나
--   대시보드 Table Editor > messages 에서 직접 지우면 됩니다.
-- * 읽기는 팀과 상관없이 열려 있습니다(공개 트리). 글 목록은 앱이 team 으로
--   걸러 보여 줍니다. 팀별로 읽기까지 막으려면 로그인 기반 정책이 필요합니다.
-- * 욕설·도배가 문제가 되면 messages 에 신고/숨김 컬럼을 두거나
--   Cloudflare Turnstile 같은 캡차를 Pages Functions 로 붙이세요.
-- * 개인정보를 오래 두지 않으려면 1월 초에 아래를 실행해 정리합니다.
--     delete from public.messages where created_at < '2027-01-15';
-- * 이 파일을 다시 실행하기만 하면 위 기능이 추가됩니다.
--   예전에 만든 글(비밀번호 없음)은 그대로 남고, 앱에서 고치거나 지울 수
--   없습니다(pin_hash is null 이라 함수가 아무것도 바꾸지 않음).
-- ============================================================
