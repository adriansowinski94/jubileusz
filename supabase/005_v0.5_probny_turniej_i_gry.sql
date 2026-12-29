-- 005_v0.5_probny_turniej_i_gry.sql – baza pod wersję 0.5.0
--  * próbny turniej (kolumna `is_test`) – bez niej kreator i historia nie działają,
--  * 7 kolejnych gier i faworyci wszystkich 14 nowych (razem 39 w puli).
-- Uruchom po 004. Niczego nie kasuje, można uruchomić ponownie.
-- Uruchamianie: zaznacz CZĘŚĆ 1 i uruchom, potem zaznacz CZĘŚĆ 2 i uruchom.

-- ============ CZĘŚĆ 1 – zmiana ============
begin;

alter table public.tournaments add column if not exists is_test boolean not null default false;

-- Nowe gry. Faworyt: -1 = Asinho lekko, 1 = Kokog lekko (zmienisz w apce: Pula gier).
do $$
declare
  n record;
begin
  for n in select * from (values
  (1, 'F1 24', 4, -1, 2, '1 wyścig, 25% dystansu, te same ustawienia dla obu. Wygrywa ten, kto dojedzie wyżej.', 'place', null::int,
    'general', 'TOR', '["Monza", "Spa", "Silverstone", "Monako", "Suzuka", "Interlagos", "Zandvoort"]'),
  (2, 'FIFA Street 2', 1, -1, 2, '1 mecz do 5 goli.', 'match', null,
    'teams_reroll', 'MECZ ULICZNY', '["Brazylia", "Argentyna", "Francja", "Anglia", "Holandia", "Portugalia", "Hiszpania", "Włochy"]'),
  (3, 'NFS Underground 2', 4, -1, 2, 'Wyścigi do 2 wygranych: okrążenia, sprint i w razie remisu drift.', 'wins', 2, null, null, null),
  (4, 'Rocket League', 3, 1, 2, 'Mecze 1 na 1 do 2 wygranych.', 'wins', 2, null, null, null),
  (5, 'Ski Jumping', 3, -1, 2, 'Turniej na 4 skoczniach. Wygrywa ten, kto zajmie wyższe miejsce.', 'place', null, null, null, null),
  (6, 'Crash Team Racing: Nitro Fueled', 4, -1, 2, '1 puchar (4 wyścigi). Wygrywa ten, kto zdobędzie więcej punktów.', 'points', null,
    'general', 'PUCHAR', '["🏆 WUMPA", "🏆 CRYSTAL", "🏆 NITRO", "🏆 CRASH"]'),
  (7, 'Pummel Party', 5, 1, 2, '1 plansza z botami, 10 rund. Wygrywa ten, kto zajmie wyższe miejsce.', 'place', null, null, null, null),
  (8, 'Mario Kart', 4, -1, 2, '1 puchar (4 wyścigi). Wygrywa ten, kto zdobędzie więcej punktów.', 'points', null, null, null, null),
  (9, 'Lego 2K Drive', 4, -1, 2, '1 puchar. Wygrywa ten, kto zdobędzie więcej punktów.', 'points', null, null, null, null),
  (10, 'ShellShock Live', 5, -1, 1, 'Pojedynki czołgów do 3 wygranych.', 'wins', 3, null, null, null),
  (11, 'RIDE 6', 4, 1, 2, '1 wyścig, 5 okrążeń, taki sam motocykl dla obu. Wygrywa ten, kto dojedzie wyżej.', 'place', null, null, null, null),
  (12, 'MX vs ATV Legends', 4, 1, 2, 'Wyścigi do 2 wygranych.', 'wins', 2, null, null, null),
  (13, 'ROUNDS', 5, 1, 1, 'Pojedynek do 5 wygranych rund.', 'wins', 5, null, null, null),
  (14, 'PGA Tour 2K25', 3, 1, 2, '9 dołków. Wpisujecie liczbę uderzeń, mniej wygrywa.', 'place', null, null, null, null)
) as v (pos, name, category_id, favorite, weight, rules, score_type, score_target, draw_type, draw_label, draw_pool)
  order by pos
  loop
    insert into public.games (name, category_id, rules, kind, weight, score_type, score_target, draw_type, draw_label, draw_pool)
    select n.name, n.category_id, n.rules, 'single', n.weight, n.score_type, n.score_target, n.draw_type, n.draw_label, n.draw_pool::jsonb
    where not exists (select 1 from public.games g where lower(g.name) = lower(n.name));
    -- Tylko gra bez faworyta, żeby nie nadpisać zmian zrobionych w apce.
    update public.games
    set favorite = n.favorite,
        default_odds_p1 = case when n.favorite < 0 then 1.50 else 2.10 end,
        default_odds_p2 = case when n.favorite < 0 then 2.10 else 1.50 end
    where lower(name) = lower(n.name) and favorite = 0;
  end loop;
end $$;

-- Żeby apka od razu zobaczyła nową kolumnę.
notify pgrst, 'reload schema';

commit;

-- ============ CZĘŚĆ 2 – test (wszystko cofa, kończy się komunikatem) ============
do $$
declare
  n int;
  t uuid;
begin
  select count(*) into n from public.games where lower(name) in
    ('f1 24', 'fifa street 2', 'nfs underground 2', 'rocket league', 'ski jumping', 'crash team racing: nitro fueled', 'pummel party',
     'mario kart', 'lego 2k drive', 'shellshock live', 'ride 6', 'mx vs atv legends', 'rounds', 'pga tour 2k25')
    and favorite <> 0;
  if n <> 14 then raise exception 'WYNIK TESTU: BŁĄD – nowych gier z faworytem jest % z 14', n; end if;

  -- Konto turnieju zakłada próbny turniej, tak jak robi to apka.
  perform set_config('request.jwt.claims', '{"role":"authenticated","app_metadata":{"role":"host"}}', true);
  set local role authenticated;
  insert into public.tournaments (name, year, anniversary_no, game_count, category_quota, player1_id, player2_id,
      player1_color, player2_color, entry_fee, per_game_rate, base_jokers, status, cards_mode, is_test)
    select 'test 005', 2027, 26, 1, '{}', a.id, k.id, '#2D8CFF', '#39FF14', 5, 0.2, 3, 'active', 'app', true
    from (select id from public.players order by name limit 1) a,
         (select id from public.players order by name offset 1 limit 1) k
    returning id into t;
  select count(*) into n from public.tournaments where id = t and is_test;
  reset role;
  if n <> 1 then raise exception 'WYNIK TESTU: BŁĄD – nie można założyć próbnego turnieju'; end if;

  -- Wyjątek cofa wszystkie zmiany z testu.
  raise exception 'WYNIK TESTU: OK – próbny turniej i 14 nowych gier z faworytami';
end $$;
