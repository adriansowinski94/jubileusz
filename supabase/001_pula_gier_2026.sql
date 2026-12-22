-- 001_pula_gier_2026.sql – kategorie, gracze i 25 gier z turnieju 2026
-- Nie nadpisuje istniejących wierszy (ON CONFLICT DO NOTHING) – na obecnej bazie nic nie zmienia.
-- Uruchamianie: zaznacz CZĘŚĆ 1 i uruchom, potem zaznacz CZĘŚĆ 2 i uruchom.

-- ============ CZĘŚĆ 1 – zmiana ============
begin;

insert into public.categories (id, name, icon, sort_order) values
  (1, 'Piłka nożna', 'sports_soccer', 1),
  (2, 'Bijatyka', 'sports_mma', 2),
  (3, 'Sport', 'sports', 3),
  (4, 'Wyścigi', 'sports_motorsports', 4),
  (5, 'Party', 'celebration', 5)
on conflict (id) do nothing;

insert into public.players (name, color) values
  ('Asinho', '#2D8CFF'),
  ('Kokog', '#39FF14')
on conflict (name) do nothing;

insert into public.games (id, name, rules, category_id, kind, components, weight, score_type, score_target,
  default_odds_p1, default_odds_p2, draw_type, draw_label, draw_pool, media, active) values
  (1, 'EA FC 26', '1 mecz, 8 minut połowa. Zwycięzca zdobywa punkt.', 1, 'single', null, 2, 'match', null, 1.20, 1.60, 'teams_reroll', 'MECZ KLUBOWY', '["Real Madryt","Manchester City","Bayern Monachium","PSG","Liverpool","FC Barcelona","Arsenal"]'::jsonb, '{"bg":"tlo1.jpg","beat":"beat1.mp3","logo":"logo_1.jpg","photo":"gra_1.jpg","video":"Gol.mp4"}'::jsonb, true),
  (2, 'Tekken 8', 'Bijemy się do 5 wygranych pojedynków. Zwycięzca zdobywa punkt.', 2, 'single', null, 2, 'wins', 5, 1.50, 1.20, null, null, null, '{"bg":"tlo2.jpg","beat":"beat2.mp3","logo":"logo_2.jpg","photo":"gra_2.jpg","video":"dzik.mp4"}'::jsonb, true),
  (3, 'OLIMPIADA: Summer Athletics, Pekin 2008, Londyn 2012', 'W każdej grze wybieramy kilka dyscyplin, spisujemy wynik łączny z wszystkich gier (wygrana konkurencja = punkt). Po zsumowaniu zwycięzca zdobywa punkt.', 3, 'group', '["Summer Athletics","Pekin 2008","Londyn 2012"]'::jsonb, 3, 'aggregate', null, 1.30, 1.50, null, null, null, '{"bg":"tlo3.jpg","beat":"beat3.mp3","logo":"logo_3.jpg","photo":"gra_3.jpg","video":"bank.mp4"}'::jsonb, true),
  (4, 'eFootball', '1 mecz, 8 minut połowa. Zwycięzca zdobywa punkt.', 1, 'single', null, 2, 'match', null, 1.30, 1.20, 'teams_reroll', 'MECZ REPREZENTACJI', '["Francja","Brazylia","Argentyna","Anglia","Portugalia","Niemcy","Hiszpania","Holandia"]'::jsonb, '{"bg":"tlo4.jpg","beat":"beat4.mp3","logo":"logo_4.jpg","photo":"gra_4.jpg","video":"legia.mp4"}'::jsonb, true),
  (5, 'Worms Armageddon', 'Gramy normalnie, z jednym botem, do 2 wygranych, ustawienia standardowe, wybieramy obaj po 3 dodatkowe bronie i po jednym dodatkowym ustawieniu. Zwycięzca zdobywa punkt.', 5, 'single', null, 2, 'wins', 2, 1.01, 5.00, null, null, null, '{"bg":"tlo5.jpg","beat":"beat5.mp3","logo":"logo_5.jpg","photo":"gra_5.jpg","video":"glowa.mp4"}'::jsonb, true),
  (6, 'NBA 2K26', 'Gramy mecz gwiazd, Wschód vs Zachód, na podkręconych ustawieniach, takich lepsze rzuty za 3 itp. Zwycięzca zdobywa punkt.', 3, 'single', null, 2, 'match', null, 1.50, 1.20, 'vs_assign', 'MECZ GWIAZD', '["Wschód","Zachód"]'::jsonb, '{"bg":"tlo6.jpg","beat":"beat6.mp3","logo":"logo_6.jpg","photo":"gra_6.jpg","video":"czarni.mp4"}'::jsonb, true),
  (7, 'Pocket Tanks', 'Gramy do 5 wygranych. Zwycięzca zdobywa punkt.', 5, 'single', null, 1, 'wins', 5, 1.20, 1.40, null, null, null, '{"bg":"tlo7.jpg","beat":"beat7.mp3","logo":"logo_7.jpg","photo":"gra_7.jpg","video":"ibum.mp4"}'::jsonb, true),
  (8, 'Tony Hawks Pro Skater 4', 'Gramy tryb punktowany. Zwycięzca zdobywa punkt.', 4, 'single', null, 1, 'points', null, 1.30, 1.20, null, null, null, '{"bg":"tlo8.jpg","beat":"beat8.mp3","logo":"logo_8.jpg","photo":"gra_8.jpg","video":"Ogor.mp4"}'::jsonb, true),
  (9, 'TopSpin 2K25', '1 pełny mecz, do 3 wygranych setów. Zwycięzca zdobywa punkt.', 3, 'single', null, 2, 'wins', 3, 1.40, 1.30, 'general', 'LOSOWANIE PŁCI', '["Mężczyźni","Kobiety"]'::jsonb, '{"bg":"tlo9.jpg","beat":"beat9.mp3","logo":"logo_9.jpg","photo":"gra_9.jpg","video":"orbit.mp4"}'::jsonb, true),
  (10, 'Mortal Kombat 1', 'Bijemy się do 5 wygranych pojedynków. Zwycięzca zdobywa punkt.', 2, 'single', null, 2, 'wins', 5, 1.60, 1.30, null, null, null, '{"bg":"tlo10.jpg","beat":"beat10.mp3","logo":"logo_10.jpg","photo":"gra_10.jpg","video":"GTA_Kiepscy.mp4"}'::jsonb, true),
  (11, 'Hellish Quart', 'Bijemy się do 5 wygranych pojedynków. Zwycięzca zdobywa punkt.', 2, 'single', null, 2, 'wins', 5, 1.60, 1.30, null, null, null, '{"bg":"tlo11.jpg","beat":"beat11.mp3","logo":"logo_11.jpg","photo":"gra_11.jpg","video":"shopee.mp4"}'::jsonb, true),
  (12, 'UFL', '1 mecz, 8 minut połowa. Zwycięzca zdobywa punkt.', 1, 'single', null, 2, 'match', null, 1.30, 1.50, 'teams_fixed', 'MECZ SPECJALNY', '["GOFT Black","GOFT White","GOFT Red","GOFT Green","GOFT Purple"]'::jsonb, '{"bg":"tlo12.jpg","beat":"beat12.mp3","logo":"logo_12.jpg","photo":"gra_12.jpg","video":"mecz.mp4"}'::jsonb, true),
  (13, 'Crash Team Racing', '1 puchar (4 wyścigi). Zwycięzca zdobywa punkt.', 4, 'single', null, 2, 'points', null, 1.01, 5.00, 'general', 'PUCHAR', '["🏆 WUMPA","🏆 CRYSTAL","🏆 NITRO","🏆 CRASH"]'::jsonb, '{"bg":"tlo13.jpg","beat":"beat13.mp3","logo":"logo_13.jpg","photo":"gra_13.jpg","video":"pazdzioch.mp4"}'::jsonb, true),
  (14, 'RTL Ski Jumping 2007', 'Gramy turniej 4 skoczni, kto zajmie wyższe miejsce zdobywa punkt.', 3, 'single', null, 2, 'place', null, 1.10, 2.50, null, null, null, '{"bg":"tlo14.jpg","beat":"beat14.mp3","logo":"logo_14.jpg","photo":"gra_14.jpg","video":"Piwo.mp4"}'::jsonb, true),
  (15, 'DSJ2', 'Gramy puchar z 3 botami, każdy wybiera po 5 skoczni. Zwycięzca zdobywa punkt', 3, 'single', null, 2, 'place', null, 1.10, 3.00, null, null, null, '{"bg":"tlo15.jpg","beat":"beat15.mp3","logo":"logo_15.jpg","photo":"gra_15.jpg","video":"tatra.mp4"}'::jsonb, true),
  (16, 'RAJDY: DIRT5, WRC Generations', 'Po jednym wyścigu w obu grach. Jak będzie remis, to dodatkowy wyścig w jednej z nich. Zwycięzca zdobywa punkt.', 4, 'group', '["DIRT 5","WRC Generations"]'::jsonb, 3, 'aggregate', null, 1.20, 1.30, null, null, null, '{"bg":"tlo16.jpg","beat":"beat16.mp3","logo":"logo_16.jpg","photo":"gra_16.jpg","video":"nawigacja.mp4"}'::jsonb, true),
  (17, 'Undisputed', 'Bijemy się 1 pełny pojedynek. Zwycięzca zdobywa punkt.', 2, 'single', null, 2, 'single', null, 2.00, 1.40, 'general', 'KATEGORIA WAGOWA', '["Lightweight","Welterweight","Middleweight","Light Heavyweight","Cruiserweight","Heavyweight"]'::jsonb, '{"bg":"tlo17.jpg","beat":"beat17.mp3","logo":"logo_17.jpg","photo":"gra_17.jpg","video":"shopee2.mp4"}'::jsonb, true),
  (18, 'SoulCalibur 6', 'Bijemy się do 5 wygranych pojedynków. Zwycięzca zdobywa punkt.', 2, 'single', null, 2, 'wins', 5, 1.60, 1.40, null, null, null, '{"bg":"tlo18.jpg","beat":"beat18.mp3","logo":"logo_18.jpg","photo":"gra_18.jpg","video":"LOKOMOTIV.mp4"}'::jsonb, true),
  (19, 'Lego Racers', '1 puchar (4 wyścigi). Zwycięzca zdobywa punkt.', 4, 'single', null, 2, 'points', null, 1.40, 1.70, 'general', 'PUCHAR', '["🏆 1","🏆 2","🏆 3","🏆 4","🏆 5","🏆 6","🏆 7"]'::jsonb, '{"bg":"tlo19.jpg","beat":"beat19.mp3","logo":"logo_19.jpg","photo":"gra_19.jpg","video":"radiotelegrafista.mp4"}'::jsonb, true),
  (20, 'WYŚCIGÓWKI: Big Scale Racing, GeneRally, The Karters 2, Disney Speedstorm, Re-Volt, F1 Race Stars', 'W każdej grze mini-puchar - zwycięstwo w pucharze = punkt. W przypadku remisu dogrywka w wybranej losowo grze. Zwycięzca zdobywa punkt.', 4, 'group', '["Big Scale Racing","GeneRally","The Karters 2","Disney Speedstorm","Re-Volt","F1 Race Stars"]'::jsonb, 3, 'aggregate', null, 1.30, 1.90, 'order', 'KOLEJNOŚĆ GIER', '["Big Scale Racing","GeneRally","The Karters 2","Disney Speedstorm","Re-Volt","F1 Race Stars"]'::jsonb, '{"bg":"tlo20.jpg","beat":"beat20.mp3","logo":"logo_20.jpg","photo":"gra_20.jpg","video":"ferdek_spiewa.mp4"}'::jsonb, true),
  (21, 'Injustice 2', 'Bijemy się do 5 wygranych pojedynków. Zwycięzca zdobywa punkt.', 2, 'single', null, 2, 'wins', 5, 1.60, 1.20, null, null, null, '{"bg":"tlo21.jpg","beat":"beat21.mp3","logo":"logo_21.jpg","photo":"gra_21.jpg","video":"karol.mp4"}'::jsonb, true),
  (22, 'Lego Party', 'Gramy w 7 wybranych dyscyplin, wybieramy na zmianę po 3 + 1 wspólnie. Zwycięzca zdobywa punkt.', 5, 'single', null, 3, 'aggregate', null, 1.40, 1.40, null, null, null, '{"bg":"tlo22.jpg","beat":"beat22.mp3","logo":"logo_22.jpg","photo":"gra_22.jpg","video":"kashanka.mp4"}'::jsonb, true),
  (23, 'Brain Show', 'Gramy jeden pełny turniej. Zwycięzca zdobywa punkt.', 5, 'single', null, 1, 'points', null, 1.30, 1.70, null, null, null, '{"bg":"tlo23.jpg","beat":"beat23.mp3","logo":"logo_23.jpg","photo":"gra_23.jpg","video":"gajos.mp4"}'::jsonb, true),
  (24, 'Stick Fight: The Game', 'Gramy do 10 punktów. Zwycięzca zdobywa punkt.', 5, 'single', null, 1, 'wins', 10, 1.50, 1.60, null, null, null, '{"bg":"tlo24.jpg","beat":"beat24.mp3","logo":"logo_24.jpg","photo":"gra_24.jpg","video":"matiz.mp4"}'::jsonb, true),
  (25, 'NHL09', '1 mecz, 5 minut tercja. Zwycięzca zdobywa punkt.', 3, 'single', null, 2, 'match', null, 1.50, 1.30, 'vs_assign', 'MECZ GWIAZD', '["Wschód","Zachód"]'::jsonb, '{"bg":"tlo25.jpg","beat":"beat25.mp3","logo":"logo_25.jpg","photo":"gra_25.jpg","video":"sasiedzi.mp4"}'::jsonb, true)
on conflict (id) do nothing;

-- Liczniki id za ostatnim wierszem (nowe gry dostaną kolejne numery).
select setval(pg_get_serial_sequence('public.categories', 'id'), (select max(id) from public.categories));
select setval(pg_get_serial_sequence('public.games', 'id'), (select max(id) from public.games));

commit;

-- ============ CZĘŚĆ 2 – test (tylko odczyt, kończy się komunikatem) ============
do $$
declare
  n int;
begin
  select count(*) into n from public.categories where id between 1 and 5;
  if n <> 5 then raise exception 'WYNIK TESTU: BŁĄD – kategorii 1–5: % z 5', n; end if;

  select count(*) into n from public.players where name in ('Asinho', 'Kokog');
  if n <> 2 then raise exception 'WYNIK TESTU: BŁĄD – graczy: % z 2', n; end if;

  select count(*) into n from public.games where id between 1 and 25 and media ? 'bg' and media ? 'video';
  if n <> 25 then raise exception 'WYNIK TESTU: BŁĄD – gier 1–25 z mediami: % z 25', n; end if;

  raise exception 'WYNIK TESTU: OK – 5 kategorii, 2 graczy, 25 gier z 2026 r.';
end $$;
