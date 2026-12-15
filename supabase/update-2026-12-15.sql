-- ============================================================
--  성탄 트리 · 2026-12-15 업데이트 (이미 쓰던 프로젝트에 덧붙이기)
--  Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 RUN 하세요.
--  몇 번을 다시 RUN 해도 안전합니다.
--
--  하는 일
--   1) messages 에 team 열 추가 (기존 글은 모두 'default' = 명덕 4가족)
--   2) 고치기·지우기 함수에 팀 기준 추가
--   3) 관리자 모드 부분 삭제 함수 delete_message_as_admin 추가
-- ============================================================

-- 1) 팀 열 ----------------------------------------------------
alter table public.messages add column if not exists team text not null default 'default';
create index if not exists messages_team_created_idx on public.messages (team, created_at);

-- 새 글 넣기 정책에 팀 길이 확인만 더합니다(기존 정책 교체)
drop policy if exists "insert messages" on public.messages;
create policy "insert messages" on public.messages for insert
  with check (
    char_length(message) between 1 and 80
    and char_length(name) <= 20
    and char_length(ornament) <= 20
    and char_length(team) <= 40
    and (pin_hash is null or char_length(pin_hash) between 8 and 120)
  );

-- 2) 고치기·지우기 (팀 인자 추가 → 예전 함수는 지우고 새로 만듭니다)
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

-- 3) 관리자 모드 부분 삭제 ------------------------------------
-- 관리자 비밀번호의 해시(두 가지 계산법)만 대조합니다. 평문은 없습니다.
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
