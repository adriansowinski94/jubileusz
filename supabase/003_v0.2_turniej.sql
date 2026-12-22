-- 003_v0.2_turniej.sql – baza pod wersję 0.2.0
--  * faworyt gry (kolumna `favorite`: -2 mocno gracz 1 … 0 równo … 2 mocno gracz 2),
--  * zapis tylko dla konta turnieju (rola `host`), odczyt dla wszystkich,
--  * kasowanie logów starszych niż 30 dni (zawiera skrypt 002 – nie trzeba go uruchamiać osobno).
--
-- NAJPIERW dodaj konto turnieju: Supabase → Authentication → Users → Add user.
-- Bez niego skrypt przerwie się i niczego nie zmieni.
-- Uruchamianie: zaznacz CZĘŚĆ 1 i uruchom, potem zaznacz CZĘŚĆ 2 i uruchom.

-- ============ CZĘŚĆ 1 – zmiana ============
begin;

-- Konto turnieju: jedyny użytkownik dostaje rolę `host`.
do $$
declare
  n int;
begin
  if not exists (select 1 from auth.users where raw_app_meta_data ->> 'role' = 'host') then
    select count(*) into n from auth.users;
    if n = 0 then
      raise exception 'Najpierw dodaj konto: Authentication → Users → Add user. Nic nie zmieniono.';
    elsif n > 1 then
      raise exception 'Kont jest %, a powinno być jedno. Usuń zbędne i uruchom ponownie. Nic nie zmieniono.', n;
    end if;
    update auth.users
      set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) || '{"role":"host"}'::jsonb;
  end if;
end $$;

-- Faworyci
alter table public.games add column if not exists favorite smallint not null default 0;
alter table public.tournament_games add column if not exists favorite smallint not null default 0;
alter table public.games drop constraint if exists games_favorite_check;
alter table public.games add constraint games_favorite_check check (favorite between -2 and 2);
alter table public.tournament_games drop constraint if exists tournament_games_favorite_check;
alter table public.tournament_games add constraint tournament_games_favorite_check check (favorite between -2 and 2);

update public.games g
set favorite = v.favorite, default_odds_p1 = v.odds_p1, default_odds_p2 = v.odds_p2
from (values
  -- Asinho mocno: Worms, Crash Team Racing, RTL Ski Jumping, DSJ2, Wyścigówki
  (5, -2, 1.20, 3.00), (13, -2, 1.20, 3.00), (14, -2, 1.20, 3.00), (15, -2, 1.20, 3.00), (20, -2, 1.20, 3.00),
  -- Asinho lekko: EA FC, Olimpiada, Pocket Tanks, UFL, Lego Racers
  (1, -1, 1.50, 2.10), (3, -1, 1.50, 2.10), (7, -1, 1.50, 2.10), (12, -1, 1.50, 2.10), (19, -1, 1.50, 2.10),
  -- Równo: eFootball, THPS 4, TopSpin, Rajdy, Lego Party, Brain Show, Stick Fight
  (4, 0, 1.85, 1.85), (8, 0, 1.85, 1.85), (9, 0, 1.85, 1.85), (16, 0, 1.85, 1.85), (22, 0, 1.85, 1.85),
  (23, 0, 1.85, 1.85), (24, 0, 1.85, 1.85),
  -- Kokog lekko: Tekken, NBA, SoulCalibur, Injustice, NHL 09
  (2, 1, 2.10, 1.50), (6, 1, 2.10, 1.50), (18, 1, 2.10, 1.50), (21, 1, 2.10, 1.50), (25, 1, 2.10, 1.50),
  -- Kokog mocno: Mortal Kombat, Hellish Quart, Undisputed
  (10, 2, 3.00, 1.20), (11, 2, 3.00, 1.20), (17, 2, 3.00, 1.20)
) as v(id, favorite, odds_p1, odds_p2)
where g.id = v.id
  -- ponowne uruchomienie nie nadpisuje faworytów zmienionych już w apce
  and not exists (select 1 from public.games where favorite <> 0);

-- Zapis tylko dla konta turnieju (rola z tokenu logowania), odczyt dla wszystkich.
create or replace function public.is_host()
returns boolean
language sql
stable
set search_path = ''
as $$
  select coalesce(auth.jwt() -> 'app_metadata' ->> 'role', '') = 'host'
$$;

do $$
declare
  t text;
begin
  foreach t in array array['players','categories','games','tournaments','tournament_games','event_log'] loop
    execute format('drop policy if exists read_all on public.%I', t);
    execute format('create policy read_all on public.%I for select to anon, authenticated using (true)', t);
    execute format('drop policy if exists host_insert on public.%I', t);
    execute format('create policy host_insert on public.%I for insert to authenticated with check ((select public.is_host()))', t);
    if t <> 'event_log' then
      execute format('drop policy if exists host_update on public.%I', t);
      execute format('create policy host_update on public.%I for update to authenticated using ((select public.is_host())) with check ((select public.is_host()))', t);
      execute format('drop policy if exists host_delete on public.%I', t);
      execute format('create policy host_delete on public.%I for delete to authenticated using ((select public.is_host()))', t);
    end if;
  end loop;
end $$;

-- Stare zasady „każdy może wszystko”
drop policy if exists players_all on public.players;
drop policy if exists categories_all on public.categories;
drop policy if exists games_all on public.games;
drop policy if exists tournaments_all on public.tournaments;
drop policy if exists tgames_all on public.tournament_games;
drop policy if exists log_select on public.event_log;
drop policy if exists log_insert on public.event_log;

-- Logi starsze niż 30 dni kasują się same (to samo co 002).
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
revoke execute on function public.event_log_trim() from public, anon, authenticated;

drop trigger if exists trg_event_log_trim on public.event_log;
create trigger trg_event_log_trim
  after insert on public.event_log
  for each statement execute function public.event_log_trim();

commit;

-- ============ CZĘŚĆ 2 – test (wszystko cofa, kończy się komunikatem) ============
do $$
declare
  n int;
  host_claims text := '{"role":"authenticated","app_metadata":{"role":"host"}}';
  other_claims text := '{"role":"authenticated","app_metadata":{}}';
begin
  select count(*) into n from auth.users where raw_app_meta_data ->> 'role' = 'host';
  if n = 0 then raise exception 'WYNIK TESTU: BŁĄD – żadne konto nie ma roli host'; end if;

  select count(*) into n from public.games
  where (id in (10, 11, 17) and favorite = 2) or (id in (5, 13, 14, 15, 20) and favorite = -2) or (id = 23 and favorite = 0);
  if n <> 9 then raise exception 'WYNIK TESTU: BŁĄD – faworyci ustawieni w % z 9 sprawdzanych gier', n; end if;

  -- Stary log ma zniknąć, nowy zostać.
  insert into public.event_log (created_at, source, type) values (now() - interval '40 days', 'test', 'test_old');
  insert into public.event_log (source, type) values ('test', 'test_new');
  select count(*) into n from public.event_log where type = 'test_old';
  if n <> 0 then raise exception 'WYNIK TESTU: BŁĄD – stary log nie został usunięty'; end if;
  select count(*) into n from public.event_log where type = 'test_new';
  if n <> 1 then raise exception 'WYNIK TESTU: BŁĄD – nowy log zniknął'; end if;

  -- Gość czyta, ale nie zapisuje.
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  set local role anon;
  select count(*) into n from public.games;
  if n = 0 then raise exception 'WYNIK TESTU: BŁĄD – gość nie widzi gier'; end if;
  update public.games set name = name where id = 1;
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'WYNIK TESTU: BŁĄD – gość może zmieniać gry'; end if;
  begin
    insert into public.players (name) values ('test_gosc');
    raise exception 'WYNIK TESTU: BŁĄD – gość może dodawać wiersze';
  exception when insufficient_privilege then null;
  end;

  -- Obce konto (ktoś sam się zarejestrował) też nie zapisuje.
  reset role;
  perform set_config('request.jwt.claims', other_claims, true);
  set local role authenticated;
  delete from public.games where id = 1;
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'WYNIK TESTU: BŁĄD – obce konto może usuwać gry'; end if;

  -- Konto turnieju zapisuje.
  reset role;
  perform set_config('request.jwt.claims', host_claims, true);
  set local role authenticated;
  update public.games set name = name where id = 1;
  get diagnostics n = row_count;
  if n <> 1 then raise exception 'WYNIK TESTU: BŁĄD – konto turnieju nie może zapisywać'; end if;
  insert into public.event_log (source, type) values ('test', 'test_host');

  reset role;
  -- Wyjątek cofa wszystkie zmiany z testu.
  raise exception 'WYNIK TESTU: OK – faworyci, logowanie i logi działają';
end $$;
