-- 002_event_log_przycinanie.sql – automatyczne usuwanie logów starszych niż 30 dni
-- (baza w darmowym planie ma 500 MB – logi nie mogą rosnąć bez końca).
-- Uruchamianie: zaznacz CZĘŚĆ 1 i uruchom, potem zaznacz CZĘŚĆ 2 i uruchom.

-- ============ CZĘŚĆ 1 – zmiana ============
begin;

-- security definer: klucz publikowalny może tylko dopisywać logi, a sprzątanie robi właściciel funkcji.
create or replace function public.event_log_trim()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.event_log where created_at < now() - interval '30 days';
  return null;
end $$;

drop trigger if exists trg_event_log_trim on public.event_log;
create trigger trg_event_log_trim
  after insert on public.event_log
  for each statement execute function public.event_log_trim();

commit;

-- ============ CZĘŚĆ 2 – test (dopisuje 2 logi, sprawdza i wszystko cofa) ============
do $$
declare
  n_old int;
  n_new int;
begin
  insert into public.event_log (created_at, source, type) values (now() - interval '40 days', 'test', 'test_old');
  insert into public.event_log (source, type) values ('test', 'test_new');

  select count(*) into n_old from public.event_log where type = 'test_old';
  select count(*) into n_new from public.event_log where type = 'test_new';

  if n_old <> 0 then raise exception 'WYNIK TESTU: BŁĄD – stary log nie został usunięty'; end if;
  if n_new <> 1 then raise exception 'WYNIK TESTU: BŁĄD – nowy log zniknął'; end if;

  -- Wyjątek cofa wpisy testowe.
  raise exception 'WYNIK TESTU: OK – logi starsze niż 30 dni są usuwane, nowe zostają';
end $$;
