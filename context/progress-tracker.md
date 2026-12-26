# Progress Tracker

## Jelenlegi állapot

**Csak a 2026/27-es szezon van az adatbázisban (2026-12-26):** a 2025/26-os szezon minden adata törölve (tárhelykeret), az alapértelmezett szezon a 2026/27. A projekt 570 MB → 438 MB, a cron- és HTTP-naplók takarítása után 183 MB. A naplókat heti `pg_cron` feladat takarítja (migráció 005, élesítve). A lentebbi, 2025/2026-ra vonatkozó várt értékek és böngészős próbák már nem reprodukálhatók; a próbákat a 2026/27-es adaton kell elvégezni.

**0. fázis kész (2026-09-29):** projekt-alap és bizonyított adatút.

- Repó felállítva az ASEStats configjaiból; a függőségek ugyanazok, Playwright nélkül.
- Átmásolva a Dark Command Center design, a `components/ui/*`, az auth és az AI-kliens, valamint a domain-független `lib` modulok. A branding NBAStats-ra cserélve.
- Az app-váz kész (`app/page.tsx`): auth guard, sidebar és topbar. A nézetek helyén „épül” üzenet áll.
- Alapséma: `migrations/001-initial-schema.sql`.
- ESPN adapter (`lib/espn/*`) és `ingest-games.ts --date [--dry-run]`.
  - A dry-run a 2025-03-01-i 6 meccsen 6/6-os eredményt adott, konzisztencia-figyelmeztetés nélkül.
  - Ellenőrizve: pontösszeg, FGA-összeg, dobásszám = FGA, close+mid = kétpontos kísérlet.
- `npx tsc --noEmit`, `eslint` és `npm run build` hibátlan.
- A `CLAUDE.md` tartalmazza az ASEStats teljes, NBA-ra igazított szabályrendszerét.
- A `BACKLOG.md` részei: feladatok, fejlesztési történet és 30 ASEStats-tanulság (T1–T30). A tanulságokból három új teendő lett az ingesthez: szezon-kapu, dobás-dedup, nem-nulla exit figyelmeztetésnél.

**Adatbázis-előkészítés kész (2026-09-29):** migráció 002.

- A nyers ESPN JSON gzip-elt `bytea`-ként tárolódik (`espn_game_raw.payload_gz`, `lib/espn/raw-payload.ts`): kb. 38 KB/meccs 368 KB helyett.
- A szezon az ESPN szezonablakával előre fel van véve; ez a szezon-kapu (T4) alapja.
- Követett csapat: Los Angeles Lakers (ESPN `13`).
- Ellenőrzés: gzip round-trip egy valódi summary-n (azonos JSON, újra-parse figyelmeztetés nélkül), `tsc`, `lint`, `build` hibátlan. A SQL-t helyi Postgres hiányában nem futtattam; az első futás a Supabase-ben lesz.

**Adatbázis-elhelyezés átdöntve (2026-09-30):** `nba` séma a közös `ugkettlebell` projektben.

- Az első futtatás kiderítette, hogy a `.env.local` az ASEStats projektjére (`ugkettlebell`) mutat. A 001 ott `column "game_date" does not exist` hibával elbukott, mert az ASEStats `games` táblája miatt a `create table if not exists` kimaradt. A tranzakció visszagördült, ellenőrizve: NBA-tábla nem maradt a `public` sémában.
- Harmadik Supabase projekt fizetős lenne (kb. 20 USD/hó), ezt a felhasználó nem vállalja; a Synology DS218play adatbázisnak alkalmatlan.
- Döntés (felhasználó): saját `nba` séma az `ugkettlebell` projektben, és csak a 2025/2026-os szezon.
- Mérés: egy summary gzip-elve kb. 38 KB, 150–180 mezőnydobás. Egy szezon kb. 130–170 MB, az ASEStats 129 MB mellett kb. 260–300 MB lesz az 500-ból.
- **Kész:** a 001 + 002 összevonva egy `nba.`-minősített `migrations/001-initial-schema.sql`-be (csak a 2026-os szezon, jogosultságok az `nba` sémára); a 002 törölve.
- **Kész:** `lib/db-schema.ts` (`createNbaClient()`, `NbaClient`); a böngészős, az admin és a CLI kliens ezen át az `nba` sémát használja. A `Database` típus kulcsa `nba`.
- Ellenőrzés: a migráció PGlite-on (Postgres 17.5), Supabase-szerű szerepkörökkel és ütköző `public.games` táblával kétszer lefutott; a `public` érintetlen, az `authenticated` olvas, de nem ír, az `anon` nem olvas, a `service_role` ír (identity táblákba is). `tsc`, `eslint`, `build` hibátlan.
- Első éles import (2026-03-01): idempotens, a projekt 130 MB.
- Heave és ESPN ID nélküli játékos kezelve (2026-09-30): a kihagyott heave nem kerül a dobások közé, az ID és statisztika nélküli sor `ℹ` tájékoztatással kimarad. A 2026-03-01-i nap 11/11 meccse figyelmeztetés nélkül bent van.
- **2025/26-os szezon betöltve és javítva (2026-09-30):** 1322 meccs (alapszakasz 1231 a Cup-döntővel, rájátszás 85, play-in 6), 30 csapat, 234 884 dobás; az `nba` séma kb. 130 MB (projekt: 259 / 500 MB). Az All-Star meccsek törölve, a hosszú dobások javítva, a ±3-ig terjedő dobás/FGA eltérés `ℹ`. Maradék `⚠`: Olbrich hibás ESPN-rekordja (12 CHI-meccs).
- Szezon-kapu, dedup és exit kód kész (T4, T5, T6, 2026-09-30): az import nem hoz létre szezont, a szezonon kívüli meccset írás előtt elutasítja, az előszezont kihagyja; exit 0 / 1 / 2 összesítővel.

- **Ütemezett napi import megírva (2026-10-01):** `.github/workflows/ingest.yml` (09:00 UTC = 10:00 CET) + `HOWTO-auto-import.md`. Lépések: `ingest:games --season` (a szezon elejétől a mai napig, a mentett meccset kihagyja), majd `ingest:schedule`. A 2-es kilépési kód is piros futás. Helyben ellenőrizve (tiszta checkout, `.env.local` nélkül); **GitHubon még nem futott**: ehhez secretek és push kell (lásd Kézi teendők 6.).

- **Közös törzsadat-hookok kész (2026-10-10):** `useSeasons()`, `useTeams()`, `useFollowedTeam()` (`hooks/useMasterData.ts`), modul-szintű közös tárolóval (`lib/shared-resource.ts`) és a lekérdezésekkel (`lib/master-data.ts`). Akárhány komponens hívja, egy lekérdezés fut (T21). Ellenőrizve: tároló-teszt, valós DB-olvasás (2 szezon, 30 csapat, Lakers), `tsc`, `eslint`, `build`. **Böngészőben még nem futott:** nincs nézet, ami használná.

- **Migráció 003 kész (2026-10-10):** `nba.player_season_stats_by_season` view (játékos × szezon × szezontípus × csapat, DNP nélkül, csak lezárt meccsekből, `security_invoker`), a `Database` típusban `Views` + `ViewRow`. A felhasználó lefuttatta; a Supabase-ben ellenőrizve (csak olvasva): a view létezik, `security_invoker = true`, 661 / 240 / 92 sor, olvasási jog az `authenticated` és a `service_role` szerepnek.

- **Szezon- és csapatválasztó kész (2026-10-10):** `SeasonTeamSelector` a topbar alatt, minden tabon; állapota a `useSeasonTeamSelection()` hookban (`lib/selection.ts`: alapértelmezés 2025/26 + követett csapat). A választás az oldal szintjén él, frissítés után az alapértelmezés jön vissza. A `page.tsx`-ben a `Home` csak auth guard, a váz (`AppShell`) külön komponens. Ellenőrizve: logika, valós DB-alapértelmezés (2025/2026 + Lakers), headless Chrome (23 állítás, kicsonkolt klienssel), `tsc`, `eslint`, `build`. **Élesben, bejelentkezve még nem futott** (lásd Kézi teendők 8.).

- **Mérkőzések nézet kész (2026-10-10):** `useTeamGames()` (`hooks/useGameData.ts`, `lib/game-data.ts`) + `GamesView` a `games` tabon – a szezon- és csapatválasztó első fogyasztója. Szakaszonként (alapszakasz / play-in / rájátszás) külön mérleg-kártyák, a le nem zárt meccsek (első 5, kibontható) és a lejátszott meccsek táblája. Ellenőrizve: valós DB (Lakers 2025/26: 82 meccs, 53–29; rájátszás 4–6), headless Chrome valós adatokkal (37 állítás), képoptimalizáló az ESPN-logókra, `tsc`, `eslint`, `build`. **Élesben, bejelentkezve még nem futott** (lásd Kézi teendők 9.).

- **Játékosok nézet kész (2026-10-10):** `useTeamPlayerStats()` (`hooks/usePlayerData.ts`, `lib/player-data.ts`) + `PlayersView` a `players` tabon – a szezon-összesítő view első fogyasztója. A kiválasztott csapat játékosai szakaszonként (alapszakasz / play-in / rájátszás) külön: meccsenkénti átlagok, dobószázalékok az összesített dobásokból, TS%, eFG%, valuation, +/-. Új közös betöltő a szezonra + csapatra szűrt adathoz: `useSeasonScopedResource()`. Ellenőrizve: valós DB (Lakers 2025/26: 20 + 14 játékos, Dončić 33.5 pont; a 30 csapatra 993 sor = a view teljes szezonja), headless Chrome valós adatokkal (54 állítás), képoptimalizáló az ESPN-headshotokra, `tsc`, `eslint`, `build`. **Élesben, bejelentkezve még nem futott** (lásd Kézi teendők 10.).

- **Meccs-részletek kész (2026-10-10):** `useGameBoxScore()` (`hooks/useBoxScoreData.ts`, `lib/box-score-data.ts`) + `GameDetailsView` a Mérkőzések nézeten belül – az első lekérdezés a `player_game_stats` és a `team_game_stats` táblára. A „Lejátszott mérkőzések” sor végi „Box score” gombja a lista helyén nyitja meg: eredmény-fejléc, csapatstatisztika (a csapatsorból), a két csapat box score-ja (kezdők elöl), DNP-sor, hiányos forrásnál figyelmeztetés. Döntések (felhasználó): Meccs-részletek a Játékos-részletek előtt; a részletnézet a nézet saját állapota (nincs URL). Ellenőrizve: valós DB (Lakers 92, Bulls 82, Knicks 102 meccs: mindenhol 2 csapat, 5–5 kezdő, csapatsor = végeredmény; ligaszinten 2644 csapatsorból 17-nél tér el a játékosok összege, mind Bulls), headless Chrome valós adatokkal (67 állítás), `tsc`, `eslint`, `build`. **Élesben, bejelentkezve még nem futott** (lásd Kézi teendők 11.).

- **Játékos-részletek kész (2026-10-10):** `usePlayerGameLog()` (`hooks/usePlayerGameLogData.ts`, `lib/player-game-log-data.ts`) + `PlayerDetailsView` a Játékosok nézeten belül. A Játékosok tábla nevére kattintva a lista helyén nyílik meg: fejléc (kép, mez, poszt, csapat), a szakasz átlagai kártyákon (a lista soraiból, lekérdezés nélkül), a meccsenkénti napló (ellenfél, kimenetel, eredmény, box score sor) és a DNP-összesítő indokonként. Ellenőrizve: valós DB (Lakers, Knicks, Bulls – 68 játékos: a napló meccsszáma, kezdései és pontösszege minden szakaszban egyezik a szezon-összesítő view-val; 21 cserélt játékos), headless Chrome valós adatokkal (64 állítás), `tsc`, `eslint`, `build`. **Élesben, bejelentkezve még nem futott** (lásd Kézi teendők 12.).

- **Csapatstatisztika kész (2026-10-12):** `useLeagueTeamStats()` (`hooks/useTeamStatsData.ts`, `lib/team-stats-data.ts`, `lib/team-stats-metrics.ts`) + `TeamStatsView` az új *Analitika → Csapatstatisztika* tabon. A kiválasztott csapat meccsenkénti átlagai és fejlett mutatói szakaszonként, a 30 csapat átlagával és helyezésével. Döntések (felhasználó): átlagok + ligarangsor; fejlett mutatók az ASEStats-döntésekkel; szakaszonként külön, a rangsor azonos szakaszon belül. Ellenőrizve: valós DB (2025/26: a csapat- és ellenfélpont-összeg egyezik szakaszonként, 1231 / 85 / 6 meccs ×2 csapatsor, nincs hiányos meccs; Lakers 82 meccs, 9540 : 9396, 116.3 pont, TS% 2. hely), a táblák szerveroldali renderje valós adatból, `tsc`, `eslint`, `build`. **Böngészőben nem futott** (lásd Kézi teendők 13.).

- **Tabella-import kész (2026-10-12):** az `ingest-standings.ts` a besorolás mellett az `nba.standings`-et is írja (`level=2`, `lib/espn/write-standings.ts`, `parseConferenceStandings()`), szerkezeti ellenőrzéssel és `--dry-run`-nal; a napi `ingest.yml`-be új lépés került (csak push után hat, T7). Ellenőrizve: dry-run 2026 és 2027, éles írás 2026-ra kétszer (30 sor, idempotens), visszaolvasás (Lakers 53–29, seed 4, `y`, GB 11, 28-13 / 25-16, L10 7-3, W3), `tsc`, `eslint`. A GitHub Actions-ben nem futott. **A Tabella nézet még hátravan.**
- **Migráció 004 megírva és lefuttatva (2026-10-12):** `nba.standings` (csapat × szezon: W-L, seed, clincher, GB, hazai / idegen / divízió / konferencia mérleg, utolsó 10, sorozat, pont+/−), RLS és jogosultságok, `Database` típus. Döntések (felhasználó): ezek a 13 oszlop; az `ingest:standings` bekerül a napi futásba. **Futtatás a felhasználónál; az import-bővítés, a workflow és a nézet még hátravan.**

- **Tabella nézet kész (2026-10-12):** `useStandings()` (`hooks/useStandingsData.ts`, `lib/standings-data.ts`) + `StandingsView` / `StandingsTable` a *Liga → Tabella* tabon – az `nba.standings` első fogyasztója. Négy kulcskártya a kiválasztott csapatról, alatta Keleti / Nyugati konferencia-fül (a csapaté nyílik meg), kiemelés szerint rendezett tábla (mérleg, GY%, GB, hazai / idegen / div. / konf., L10, sorozat, PF / PA / különbség, clincher-jelvény), a kiválasztott csapat kiemelve. Döntések (felhasználó): két konferencia-fül; teljes oszlopkészlet. Ellenőrizve: valós DB (2025/26: 30 sor, konferenciánként 15, seed 1–15; Lakers 53–29, #4, `y`, GB 11, L10 7-3, GY3, PF 116.3 / PA 114.6; 2026/27: 0 sor → üres állapot), a Nyugati tábla szerveroldali renderje valós adatból (16 sor fejléccel, 1 kiemelt sor), a clincher-magyarázatok az ESPN válaszából, `tsc`, `eslint`, `build`. **Böngészőben nem futott** (lásd Kézi teendők 15.).

- **Szituációk nézet kész (2026-10-12):** a `situational-analysis` motor portja (`lib/situational-analysis.ts`), adapterrel (`lib/adapters/situational-adapter.ts`), `useTeamGameStatRows()` (`hooks/useSituationalData.ts`, `lib/situational-data.ts`) és `SituationalView` / `SituationalTables` az *Analitika → Szituációk* tabon. Hazai / vendég, szoros, gála és hosszabbításos mérleg, fejlett mutatók (összes / hazai / vendég), forma. Döntések (felhasználó): ez a motor az első; az adapter `lib/adapters/*.ts`. A negyedenkénti bontás kimaradt (nincs linescore). Ellenőrizve: valós DB (Lakers 2025/26: 28–13 / 25–16, ORtg 115.41 = a Csapatstatisztika értéke), `tsc`, `eslint`, `build`. **Böngészőben nem futott** (lásd Kézi teendők 16.).

- **Játékos-elemzés kész (2026-10-12):** a `player-analysis` motor portja (`lib/player-analysis.ts`), adapterrel (`lib/adapters/player-analysis-adapter.ts`), `useLeaguePlayerTotals()` (`hooks/useLeaguePlayerData.ts`, `lib/league-player-data.ts`) és `PlayerAnalysisPanel` / `PlayerAnalysisBlocks` a Játékos-részletekben. Szerepkörök, hat skill-pont, erősségek / limitációk / fejlesztendők és öt haladó blokk, a liga azonos posztú játékosaihoz képest, 36 percre vetítve. Döntések (felhasználó): a Játékos-részletek új szekciója; poszt szerinti liga-pool, 8 meccs / 18 perc küszöb; a használat marad proxy (nem USG%). Ellenőrizve: valós DB (2025/26: 993 sor, mind az 5 poszt-poolban van benchmark, Luka Doncic Pontszerzés 100 / Játéképítés 85), a komponensek szerveroldali renderje valós adatból, `tsc`, `eslint`, `build`. **Böngészőben nem futott** (lásd Kézi teendők 17.).

- **Csapat-elemzés kész (2026-10-12):** a `team-analysis` motor portja (`lib/team-analysis.ts`), adapterrel (`lib/adapters/team-analysis-adapter.ts`) és a `TeamAnalysisPanel` / `TeamAnalysisBlocks` a Csapatstatisztika nézetben. Stílus, klaszter, 11 sávos liga-profil, erősségek / limitációk / kockázatok, védekezési profil és roster a szakasz (≥ 10 meccset játszott) csapatai között. Döntések (felhasználó): a Csapatstatisztika új szekciója; a benchmark szakaszonként a 30 csapatból. Ellenőrizve: valós DB (Lakers ORtg 115.4 = a Csapatstatisztika értéke, 30 csapatra lefut, a komponensek szerveroldali renderje valós adatból), `tsc`, `eslint`, `build`. **Böngészőben nem futott** (lásd Kézi teendők 18.).

- **Scouting kész (2026-10-14):** a `pregame-scouting` motor portja (`lib/pregame-scouting.ts`), adapterrel (`lib/adapters/pregame-adapter.ts`) és `ScoutingView` / `ScoutingSummaryBlocks` / `ScoutingMatchupBlocks` az új *Analitika → Scouting* tabon. A kiválasztott csapat meccs előtti elemzése egy választott ellenfél ellen: nyerési esély, stílus-profilok, veszélyek és sebezhetőségek, poszt-párharcok, kulcsjátékosok, X-faktor, forgatókönyvek. Döntések (felhasználó): ez a motor a következő; új tab, az ellenfél a nézetben választható; dobásprofil és sérülések nélkül. Új lekérdezés nincs (a Csapatstatisztika és a Játékos-elemzés hookjai). Ellenőrizve: valós DB (Lakers–Thunder alapszakasz 35.5% / 64.5%, 5 különálló poszt, kulcsjátékosok névvel), a komponensek szerveroldali renderje valós adatból, `tsc`, `eslint`, `build`. **Böngészőben nem futott** (lásd Kézi teendők 19.).

- **Meccs utáni riport kész (2026-10-14):** a `postgame-report` és a `player-postgame` motor portja (`lib/postgame-report.ts`, `lib/player-postgame.ts`), adapterrel (`lib/adapters/postgame-adapter.ts`) és `PostgameReportPanel` / `PostgameReportBlocks` a Meccs-részletekben. Egy lezárt meccs a kiválasztott csapat nézőpontjából: ratingek, döntő tényezők, erősségek / problémák, következő fókusz, ellenfél profil, játékos-hatás táblával. Döntések (felhasználó): két motor egy lépésben; a Meccs-részletek új szekciója; dobástérkép, lineup, clutch, pontforrás nélkül. Új lekérdezés nincs. Ellenőrizve: valós DB (három Lakers-meccs, az Impact osztályok eloszlása, 6 meccs szerveroldali renderje), `tsc`, `eslint`, `build`. **Böngészőben nem futott** (lásd Kézi teendők 20.).

- **Markdown export kész (2026-10-14):** `lib/export-to-md.ts` (meccs utáni riport, box score, csapatstatisztika + Csapat-elemzés, játékos szezonértékelés + Játékos-elemzés) és a `CopyMarkdownButton` (csak vágólapra másolás) a Meccs-részletekben, a Csapatstatisztikában és a Játékos-részletekben. Döntések (felhasználó): AI riport nincs, csak az MD export; a Scouting nem; nincs fájlletöltés. Új lekérdezés nincs. Ellenőrizve: valós DB (4 export, nincs `NaN` / `undefined`, táblák épek), `tsc`, `eslint`, `build`. **Böngészőben nem futott** (lásd Kézi teendők 21.).

- **Áttekintés kész (2026-10-14):** `OverviewView` / `OverviewBlocks` az `overview` tabon. Csapat-kártyák (Mérleg, Kiemelés, Forma, NetRtg), következő meccs Scouting-belépővel, utolsó 5 meccs, legjobb 5 játékos (pontátlag, min. 10 meccs), a két konferencia top 5-je. Döntések (felhasználó): mind a négy blokk. Új lekérdezés nincs (a Tabella, Csapatstatisztika, Mérkőzések és Játékosok hookjai). Ellenőrizve: `tsc`, `eslint`, `build`. **Böngészőben nem futott** (lásd Kézi teendők 22.).

- **Meccs utáni riport – anomáliák javítva (2026-10-24):** benchmark nélkül nincs „Liga medián” oszlop; referencia nélkül (`comparable: false`) nincs szezon-delta az Erősségek / Problémák / Fókusz sorokban; az adatminőségi megjegyzés a `describePostgameBaselineNote()`-ból jön (web = MD); a párharc-faktorok „enyhe” sávot kaptak (eFG 2, TO 2, OREB 1,5, FT 3 pp, csak hézagot tölt, fókuszt nem vezet); referencia nélkül a TO-hoz rögzített NBA-tartalék él (12,8%, 2025/26 mediánja, jelölt becslés); új „Hatékonysági deficit” játékos-címke (kezdő, USG ≥ 25%, TS% ≤ 50). Poszt-finomítás (G → PG / SG) külön lépésben hátravan. Lásd `BACKLOG.md`, T33–T34.
- **Navigáció tisztítása (2026-10-24):** az üres „Elemzések” és „Meccs Log” fül törölve a sidebarból (döntés: felhasználó); a pregame a Scouting tabon, a postgame a Meccs-részletekben marad. Az `Import` admin fül maradt.

- **Vercel deploy (2026-10-26):** `vercel.json` (T27), a `katsa00781s-projects/nbastats` projekt a GitHub repóhoz kötve (a `master` push production deployt indít), env: csak a két `NEXT_PUBLIC_SUPABASE_*` (production + preview). Éles: https://nbastats-psi.vercel.app (build Ready, HTTP 200, env a bundle-ben ellenőrizve). Lásd `BACKLOG.md`, T35.

- **Meccs utáni riport – dobástérkép és zónák kész (2026-11-12):** a terv (ASEStats-szintű postgame + hosszú távú játékostrend) 1. egysége. `lib/shot-data.ts` + `hooks/useShotData.ts` (a meccs és a csapat szezonbeli dobásai), a motor dobástérkép-része a tárolt NBA-zónákra (`lib/postgame-report.ts`, `lib/player-postgame.ts`), `PostgameShotChart` / `PostgameZoneHeatmapChart` / `PostgameShotMapBlocks` a riportban a Kulcsmutatók után, MD-szakasz. Séma-változás nincs. Ellenőrizve: valós DB (Lakers 92 meccs: dobásszám = FGA, összevetés mindenhol, nincs `NaN`; előtte / utána diff), képernyőkép (ideiglenes fixture-oldal), `tsc`, `eslint`, `next build --webpack`. **Bejelentkezve, böngészőben nem futott** (lásd Kézi teendők 25.). Lásd `BACKLOG.md`, T36.

- **Játékos-trend – forma meccsenként kész (2026-11-12):** a terv 2a egységének első része. A Játékos-elemzés öt haladó blokk-kártyája kattintható; alattuk a blokk trendpanelje: mutató-választó (pl. Dobás: TS%, eFG%, 3P%, Közeli / Közép FG%, FT%, 3PA), gördülő átlag 5 / 10 meccs, összegző sor (utolsó ablak, szakaszátlag, eltérés irány szerint színezve), Recharts-grafikon (meccs-érték, gördülő átlag, szakaszátlag). `lib/player-trend.ts` (tiszta), `components/PlayerTrendPanel.tsx`, a közös `SegmentedControl` kiemelve; a meccsnapló lekérdezése a DREB-et és a közeli / középtávoli dobásokat is hozza. Séma-változás, új csomag, új token nincs. Ellenőrizve: valós DB (Lakers 2025/26, 34 játékos-szakasz sor: meccsszám és PTS-átlag = view, Dončić TS% 61.6 = a kártya, 1496 sorozat, nincs `NaN`), képernyőkép (ideiglenes fixture-oldal, 1280 és 500 px, törölve), `tsc`, `eslint`, `npm run build`. **Bejelentkezve, böngészőben nem futott** (lásd Kézi teendők 26.). A 2a hátralévő része (forma-jelvény, stabilitás, szerepkör-változás) a stabilitás-küszöb döntésére vár.

## Kézi teendők (felhasználó)

1. ~~A 001 futtatása és az `nba` séma kitétele a Data API-ra~~: kész (2026-09-30). Az Exposed schemas a Project Settings → Data API oldalon van.
2. ~~Első éles import + ismétlés~~: kész (2026-03-01, 11/11 meccs, idempotens).
3. A `.env.local` 8. sorának javítása: az `ANTHROPIC_API_KEY` értéke után hiányzik a sortörés, a végére ragadt `NEXT_PUBLIC_SUPABASE_URL=` maradékot törölni kell. A Supabase-változók maradhatnak (`ugkettlebell`).
4. ~~Migráció 002 + menetrend-import~~: kész (2026-09-30).
5. Admin felhasználó: az Auth közös az ASEStatsszel, így a meglévő ASEStats admin (`user_metadata.role = "admin"`) itt is admin.
6. **Ütemezett import élesítése** (`HOWTO-auto-import.md`, 1. pont):
   - ~~két repo secret a GitHubon: `NEXT_PUBLIC_SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`~~: kész (2026-10-12);
   - ~~push a `master` ágra (a workflow csak az `origin`-on él, T7)~~: kész (2026-10-10);
   - push a tabella-import lépéssel (`1d7aa80`): kész (2026-10-12);
   - első próba kézzel, `dry_run` bepipálva (Actions → *Adatimport (ESPN)* → Run workflow).
7. ~~Migráció 003 futtatása~~: kész (2026-10-10; a view él, 2: 661, 3: 240, 5: 92).
14. **Migráció 004 futtatása:** `migrations/004-standings.sql` a Supabase SQL Editorban (`ugkettlebell`); utána `nba.standings` üres táblaként létezik.

8. **A szezon- és csapatválasztó kipróbálása böngészőben:** `npm run dev`, bejelentkezés → a topbar alatt 2025/2026 és Los Angeles Lakers (csillaggal) az alapértelmezés, a csapatlistában 30 csapat, a konzol hibamentes.

9. **A Mérkőzések nézet kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Liga → Mérkőzések*. Várt: 2025/2026 + Lakers mellett Alapszakasz / Rájátszás fül, mérleg 53–29 (hazai 28–13, idegenben 25–16), 82 sor csapatlogókkal; 2026/2027-re váltva 5 kiírt meccs és „Összes megjelenítése”; a konzol hibamentes.

10. **A Játékosok nézet kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Analitika → Játékosok*. Várt: 2025/2026 + Lakers mellett Alapszakasz / Rájátszás fül, 20 játékos headshottal, legfelül Luka Doncic (33.5 PTS); Rájátszás: 14 játékos, legfelül LeBron James (23.2 PTS); 2026/2027-re váltva üres állapot („még nincs lejátszott mérkőzése”); a konzol hibamentes.

11. **A Meccs-részletek kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Liga → Mérkőzések* → Rájátszás fül → a 2026. 05. 11-i sor végén „Box score”. Várt: fejléc Lakers 110–115 Thunder (V), csapatstatisztika (LAL mezőny 38/75, 50.7%), a Lakers táblájában 10 játékos, legfelül Austin Reaves (43 perc, 27 pont, „K” jelvény), alatta 4 név a „Nem lépett pályára” sorban; „Vissza a mérkőzésekhez” → a Rájátszás fül marad; csapatot váltva a lista jön vissza; a konzol hibamentes. Chicago Bulls → 2026. 02. 01.: sárga figyelmeztetés a tábla fölött (PTS 82/91).

12. **A Játékos-részletek kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Analitika → Játékosok* → a „Luka Doncic” névre kattintva. Várt: fejléc (#77, Los Angeles Lakers), kártyák 64 / 33.5 / 7.7 / 8.3, 64 sor, legfelül 2026. 04. 02. Idegenben, Oklahoma City Thunder, V, 96–139, 26 perc, 12 pont; a tábla alatt „suspended by league 1×”. „Vissza a játékosokhoz” → LeBron James: Alapszakasz (60 sor) / Rájátszás fül (10 sor, 23.2 pont, legfelül 2026. 05. 11. 110–115); vissza → a lista is a Rájátszás fülön áll; csapatot váltva megnyitott játékossal a lista jön vissza; a konzol hibamentes.

13. **A Csapatstatisztika kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Analitika → Csapatstatisztika*. Várt: 2025/2026 + Lakers mellett Alapszakasz / Rájátszás fül; kártyák: Pont / meccs 116.3 (11. / 30), ORtg 115.4 (8. / 30), DRtg 113.7 (19. / 30), NetRtg +1.7 (14. / 30); a táblában FG% 50.2% (1. / 30), TS% 60.9% (2. / 30), Tempó 100.7 (22. / 30, szín nélkül); a Rájátszás fülön a helyezés „x. / 16”; csapatváltás nem tölt újra (nincs skeleton); a konzol hibamentes.

15. **A Tabella kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Liga → Tabella*. Várt: 2025/2026 + Lakers mellett négy kártya (Mérleg 53–29, Kiemelés 4. / GB 11, Utolsó 10 7-3, Sorozat GY3); a Nyugati konferencia nyílik meg, 15 sor, legfelül Oklahoma City Thunder (`*`, 64–18), a Lakers sora kiemelve (#4, `y`, .646); a jelvényekre húzva magyar magyarázat; a Keleti fülön Detroit Pistons (`z`, 60–22) az első; csapatot váltva a másik konferencia nyílik, nincs skeleton; 2026/2027-re váltva üres állapot; a konzol hibamentes.

16. **A Szituációk kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Analitika → Szituációk*. Várt: 2025/2026 + Lakers mellett Alapszakasz / Rájátszás fül; kártyák: Hazai 28–13, Vendég 25–16, Szoros 11–4, Gálameccs 16–16; a fejlett mutatók táblában ORtg 115.4 (hazai 116.1, vendég 114.7); a forma táblában legfelül 2026. 04. 12. (131–107); Rájátszás: 10 meccs, ORtg 105.8; képernyőképen is átnézni (T32); a konzol hibamentes.

17. **A Játékos-elemzés kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Analitika → Játékosok* → „Luka Doncic”. Várt: a négy átlag-kártya alatt „Játékos-elemzés”; jelvények „Pontszerző csatár”, „Kiegészítő játéképítő”, SG, „Megbízhatóság: Magas”; skill-sávok (Pontszerzés 100, Dobás 54, Játéképítés 85, Lepattanózás 100, Védekezés 78, Hatékonyság 88); öt blokk (Dobás TS% 61.6%, Játéképítés AST/36 8.3, Pontszerzés PTS/36 33.6 stb.); Rájátszás fül: tájékoztató üzenet (nincs elég alkalmas játékos a poszton); kis mintájú játékosnál „Kis minta” üzenet; képernyőképen is átnézni (T32); a konzol hibamentes.

18. **A Csapat-elemzés kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Analitika → Csapatstatisztika*. Várt: 2025/2026 + Lakers mellett az alap- és fejlett mutatók alatt „Csapat-elemzés”; jelvények „Kiegyensúlyozott támadás”, „Kevés faultos védekezés”, „Perimétervédelem”, „Gyors, belső fókuszú”; liga-profil (Tempó 100.7 / 27, FT rate 0.244 / 95, ORtg 115.4 / 85, Net rating +1.7 / 61); Védekezési profil (sebezhető gyűrűvédekezés, stabil perimétervédekezés, erős védelmi lepattanózás); Roster: PG 14.3% … C 16.1%, „3&D Wing · 5”, „Secondary Playmaker · 6”; Rájátszás fül: figyelmeztetés a vékony rosterről („Csak 2 alkalmas játékos”); csapatváltáskor frissül; képernyőképen is átnézni (T32); a konzol hibamentes.

19. **A Scouting kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Analitika → Scouting*. Várt: 2025/2026 + Lakers mellett az Ellenfél mező Oklahoma City Thunder (az utolsó lejátszott meccs ellenfele); négy kártya (Nyerési esély 35.5% / ellenfél 64.5%, Várható győztes OKC, Bizonyosság Közepes, X-faktor swing); összefoglaló (profilok, veszélyek, fókuszpontok), csapatmutató-tábla (Tempó ~100.7 / 101.7), 5 poszt-párharc (PG +9.1, PF −6.0), kulcsjátékosok névvel (Shai Gilgeous-Alexander, Luka Doncic), a rotáció legjobbjai, forgatókönyvek; ellenfelet váltva frissül (Boston: 46.9%, Alacsony); Rájátszás fül (OKC ellen 8% / 92%); csapatváltáskor az ellenfél visszaáll az alapértelmezésre; képernyőképen is átnézni (T32); a konzol hibamentes.

20. **A Meccs utáni riport kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Liga → Mérkőzések* → Rájátszás fül → 2026. 05. 11. „Box score”. Várt: a fejléc alatt „Meccs utáni riport”; kártyák (Eredmény 110–115 Vereség, ORtg 112.0 / DRtg 117.1 / NetRtg −5.1, szezonátlag-referenciával), összefoglaló („Fő ok: a hátrányt elsősorban a védekezés alakította”), kulcsmutató-tábla, döntő tényezők (Labdabiztonsági hátrány TO rate 17.9% vs 11.6%), játékos-tábla (legfelül Jaxson Hayes „Stabil alappillér (padról)”, Ayton „Rotációs hozzájárulás”, Kennard „Limitált hatás”); alatta a Csapatstatisztika és a box score; Alapszakasz 2026. 01. 18. (Toronto): Ayton „Elsődleges motor”; képernyőképen is átnézni (T32); a konzol hibamentes.

21. **A Markdown exportok kipróbálása böngészőben:** `npm run dev`, bejelentkezés. *Liga → Mérkőzések* → Rájátszás → 2026. 05. 11. „Box score”: „Box score MD” (a lap tetején) és a „Meccs utáni riport” fejlécében „Riport MD”; *Analitika → Csapatstatisztika*: „Csapat MD”; *Analitika → Játékosok* → Luka Doncic: „Játékos MD”. Várt: toast („…a vágólapra másolva”), a gomb rövid ideig pipa; beillesztve Markdown, rendezett táblákkal (a riport első sora „# Postgame elemzés: Los Angeles Lakers vs Oklahoma City Thunder”, kulcsmutató-tábla ▲/▼ jelekkel); a konzol hibamentes.

22. **Az Áttekintés kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Analitika → Áttekintés* (ez az első oldal). Várt: 2025/2026 + Lakers mellett négy kártya (Mérleg 53–29, Kiemelés 4. / GB 11, Forma 7-3 / GY3, NetRtg +1.7 14. / 30); „Következő mérkőzés”: nincs kiírt meccs (lezárt szezon); „Utolsó mérkőzések”: 5 sor; „Legjobb játékosok”: legfelül Luka Doncic; Liga-pillanatkép: Keleti és Nyugati top 5, a Lakers sora kiemelve; 2026/2027-re váltva a következő meccs és a Scouting gomb látszik, a kártyák nélkül; képernyőképen is átnézni (T32); a konzol hibamentes.

23. **Az éles deploy kipróbálása:** https://nbastats-psi.vercel.app; a bejelentkezés működik (2026-10-26, a közös Auth-fiókkal). Hátravan: az Áttekintés betölt, a konzol hibamentes; utána a 8–22. pont próbái élesben is elvégezhetők.
25. **A dobástérkép kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Liga → Mérkőzések* → Alapszakasz → 2025. 11. 05. (San Antonio) „Box score”. Várt: a Kulcsmutatók alatt „Dobástérkép és zónák (meccs vs szezon)”; kártyák Gyűrű 22.9% (FG% 63.2% · −1.9 pp), Középtáv 33.7%, Dobáshely-mix index 31.3 (szezon 51.6, lefelé nyíl); a pályán 83 dobás (37 zöld pont, 46 piros kereszt); a zónatáblában Gyűrű 12/19, Δ FG% −12.6; a Problémák között „Gyűrű körüli befejezés gyenge (12/19 …)”, a fókuszban „Befejezés a gyűrűnél”; Hőtérkép / Mindkettő réteg, FG% mód, játékos-választó (pl. Ayton) és SA oldal (szezonoszlopok nélkül) működik; a „Riport MD”-ben „## Dobástérkép és zónák”; képernyőképen is átnézni (T32); a konzol hibamentes. (A `next dev` CLAUDE.md-blokkja `agentRules: false`-szal kikapcsolva, T36; ha a helyi build a `next/font/google`-on bukik el, a `.next` mappát kell törölni.)
26. **A játékos-trend kipróbálása böngészőben:** `npm run dev`, bejelentkezés → *Analitika → Játékosok* → „Luka Doncic” → Játékos-elemzés. Várt: a blokk-kártyák jobb felső sarkában „Trend” jelzés; a Dobás kártyára kattintva alatta „Dobás – forma meccsenként”: TS% · utolsó 5 meccs 61.8%, szakaszátlag 61.6%, eltérés +0.2 pp (zöld); 64 pont a grafikonon, narancs gördülő vonal az 5. meccstől; Játéképítés → AST: 7.0 / 8.3 / −1.3 (piros); a 10 meccs kapcsoló, a mutatóváltás és a tooltip (dátum, ellenfél, érték) működik; újrakattintás / ✕ bezárja; más játékosra (pl. LeBron James) és szakaszváltáskor a panel zárva indul; ahol a Játékos-elemzés tájékoztató üzenetet ad (kis minta, kis poszt-pool), ott nincs kártya és trend sem; képernyőképen is átnézni (T32); a konzol hibamentes.
24. **A `.env.local` vége:** a `vercel link` hozzáfűzte a `# Created by Vercel CLI` + `VERCEL_OIDC_TOKEN` blokkot; törölni kell (az app nem használja).

## Következő lépések (roadmap)

1. **Ingest teljesítése:**
   - ~~előbb a T4/T5/T6 teendők~~: kész (2026-09-30);
   - ~~`ingest-games.ts --season` visszatöltés~~: kész, 2025/26 betöltve;
   - ~~`ingest-schedule.ts` a jövőbeli meccsekhez~~: kész, a 2026/27 menetrendje (1200 meccs) bent van;
   - ~~`ingest-standings.ts` a konferencia- és divízióadatokkal~~: kész (2026-09-30);
   - ~~GitHub Actions cron naponta 10:00 CET-kor~~: megírva (2026-10-01), élesítés a felhasználónál (secretek + push).
2. **Adat-hookok és alapnézetek:** Mérkőzések, Játékosok, Játékos-részletek, Csapatstatisztika, Tabella. Ide tartozik a `player_season_stats_by_season` view is (migráció 003).
   - ~~közös törzsadat-hookok (`useSeasons`, `useTeams`, `useFollowedTeam`)~~: kész (2026-10-10);
   - ~~migráció 003 (`player_season_stats_by_season` view)~~: megírva (2026-10-10), futtatás a felhasználónál;
   - ~~szezon- és csapatválasztó az AppShellben (alapértelmezés: 2025/26 + követett csapat)~~: kész (2026-10-10), éles böngészős próba a felhasználónál;
   - ~~`useGameData` + Mérkőzések nézet (a választó első fogyasztója)~~: kész (2026-10-10), éles böngészős próba a felhasználónál;
   - ~~`usePlayerData` + Játékosok nézet (a `player_season_stats_by_season` view első fogyasztója)~~: kész (2026-10-10), éles böngészős próba a felhasználónál;
   - ~~Meccs-részletek (box score) a Mérkőzések nézetben~~: kész (2026-10-10), éles böngészős próba a felhasználónál;
   - ~~Játékos-részletek (meccsenkénti napló a `player_game_stats`-ból; a Játékosok tábla nevéből nyílik)~~: kész (2026-10-10), éles böngészős próba a felhasználónál;
   - ~~Csapatstatisztika nézet (a `team_game_stats`-ból, liga-rangsorral)~~: kész (2026-10-12), éles böngészős próba a felhasználónál;
   - ~~külön refaktor lépés~~: kész (2026-10-12);
   - ~~tabella-tábla migrációja (004)~~: megírva (2026-10-12), futtatás a felhasználónál;
   - ~~`ingest-standings.ts` bővítése + napi futás~~: kész (2026-10-12), a workflow-hoz push kell;
   - ~~Tabella nézet (`useStandings` + `StandingsView`)~~: kész (2026-10-12), éles böngészős próba a felhasználónál.
3. **Elemző motorok portolása** (B-lista, lásd `context/megvalosithatosag.md`): adapterek az NBA sémáról a motorok bemeneti típusaira (`lib/adapters/`), a percküszöbök 48 percre skálázása.
   - ~~`situational-analysis` + Szituációk nézet~~: kész (2026-10-12), éles böngészős próba a felhasználónál;
   - ~~`player-analysis` + Játékos-elemzés szekció~~: kész (2026-10-12), éles böngészős próba a felhasználónál;
   - ~~`team-analysis` + Csapat-elemzés szekció a Csapatstatisztikában~~: kész (2026-10-12), éles böngészős próba a felhasználónál;
   - ~~`pregame-scouting` + Scouting nézet~~: kész (2026-10-14), éles böngészős próba a felhasználónál;
   - ~~`postgame-report` + `player-postgame` + Meccs utáni riport a Meccs-részletekben~~: kész (2026-10-14), éles böngészős próba a felhasználónál;
   - mind a hat elemző motor portolva.
4. **AI riportok** (a felhasználó döntése, 2026-10-14: nem kell; csak a Markdown export készült el): pregame, postgame, játékos és csapat. Kell hozzá a riport táblák migrációja (004) és a követett csapatra paraméterezett promptok.
5. ~~**NBA dobástérkép-geometria** és zóna heatmap~~: kész a Meccs utáni riportban (2026-11-12); a Scouting dobásprofilja még hátravan.
5a. **Terv (2026-11-12): ASEStats-szintű postgame + hosszú távú játékostrend**, egységenként (részletek: `BACKLOG.md`):
   - ~~1. dobástérkép és zónák a Meccs utáni riportban~~: kész (2026-11-12);
   - 2. játékos-trend: (2a) szezonon belüli forma – ~~a blokk-kártyák meccsenkénti trendje (gördülő átlag 5 / 10)~~: kész (2026-11-12); a forma-jelvény, a stabilitás és a szerepkör-változás hátravan, a stabilitás-küszöb döntés kell; (2b) szezonok közti összevetés;
   - 3. play-by-play kivonat (import-kori, döntés 2026-11-12): (3a) migráció 005 + import + visszatöltés a nyers JSON-ból; (3b) negyedek, momentum, pontforrások, clutch; (3c) ötösök, rotáció;
   - 4. postgame játékos-kiegészítések (Usage vs TS% buborék, utolsó N meccs trend).
6. **Opcionális:** play-by-play (win probability, run-ok, clutch). ~~Ehhez Supabase tier-döntés kell~~ → a terv 3. egysége tömör kivonatot tárol (kb. 20–30 MB két szezonra, mérés a 3a-ban), nem a teljes play-by-play-t.

## Eldöntött kérdések (2026-09-29)

- Visszatöltés: ~~az utolsó 3 szezon~~ → **a 2025/26-os szezon** (2026-09-30); a 2026/27 napi importtal épül, ~~mindkettő marad~~ (a 2025/26 törölve, 2026-12-26), alapszakasz + play-in + rájátszás, előszezon nélkül.
- Követett csapat: Los Angeles Lakers.
- Nyers JSON: gzip `bytea` (free tier marad).
- Adatbázis: ~~önálló Supabase projekt~~ → **`nba` séma az ASEStats `ugkettlebell` projektjében** (2026-09-30). A migrációkat a felhasználó futtatja.

## Eldöntött kérdések (2026-10-10)

- Alapértelmezett szezon a választóban: ~~2025/26~~ → **2026/27** (2026-12-26). Az alapértelmezett csapat a követett csapat.
- Migráció 003 megírható; a felhasználó futtatja.
- Tabella: **kell külön tabella-tábla** (kiemelés, GB, sorozat, clinch).

- Sorrend: **Meccs-részletek** a Játékos-részletek előtt.
- Részletnézet megnyitása: **a nézet saját állapota** (ASEStats-minta) – a lista helyén, „Vissza” gombbal; nincs URL routing és nincs AppShell-szintű állapot.

## Nyitott kérdések

- **Szituációk – megvalósítási döntések, felülbírálhatók:**
  - a szoros (≤ 5 pont) és a gála (≥ 15 pont) küszöb az ASEStatsből jön változatlanul; az NBA-ban a pontszám-skála nagyobb (kb. 115 vs. 80 pont), a 15 pont itt kevésbé „gála" (a 82 meccsből 32 ilyen a Lakersnél). Ha a küszöb eltér, az szakmai definíció-döntés;
  - negyedenkénti bontás nincs: a `games` táblában nincs linescore (migráció + import-bővítés kellene, külön döntés); ezek a mutatók (negyedek mérlege, félidei vezetés, az 1. negyed megnyerése) kimaradtak;
  - hosszabbítás-bucket helyett a „Hosszabbítás" szituáció (a meccs `periods` > 4);
  - a fejlett mutatók az összesített box score-ból jönnek (T12), nem meccsenkénti értékek átlagából; ugyanaz az ORtg, mint a Csapatstatisztikán;
  - a hazai / vendég bontás csak az ORtg-nél és az eFG%-nál van;
  - a lekérdezés csapat × szezon kulcsú (csapatváltáskor újra kérdez, kb. 180–220 sor), nem gyorsítótárazott;
  - a forma tábla a szakasz összes meccsét mutatja, nincs forma-grafikon.

- **Játékos-elemzés – megvalósítási döntések, felülbírálhatók:**
  - a benchmark szakaszonként épül a liga összes játékosából (poszt szerint); a szezon közben igazolt játékos a poolban egy összegzett játékos, az elemzett sor viszont a kiválasztott csapaté (a lista átlagaival azonos meccsek);
  - az ESPN csak G / F / C jelölést ad (a 591 játékosból 279 / 221 / 88), ezért a G → PG vagy SG, az F → SF vagy PF a statisztikai illesztésből jön. Korábbi pool-eloszlás: alapszakaszban SG 153, SF 76, C 49, PF 40, PG 25 alkalmas játékos (a nagy pontszerző irányítók SG-be estek). **Finomítva (2026-10-24):** a PG-illesztés AST-súlya 4 (volt 2), 6 AST/36 alatt büntetéssel; új eloszlás: SG 107, SF 76, PG 71, C 49, PF 40 (rájátszás: SG 19, PG 9, C 9, SF 8, PF 3 – a PG-pool 10 alatt van, ott nincs PG-benchmark);
  - a rájátszásban csak az SG pool éri el a 10 játékost (8 meccs / 18 perc mellett), a play-inben egy sem: ott tájékoztató üzenet jön. Alternatíva: a rájátszás játékosát az alapszakasz benchmarkjához mérni (külön döntés);
  - a perc-küszöb 18 (az ASEStats 15 perce ×1,2); a 8 meccs változatlan; a minimális pool 10 játékos (saját érték);
  - a használati arány a `usageProxyPer36` (FGA + 0,44·FTA + TOV per 36), nem USG% (T18): a szerepkör-szabályok küszöbei ehhez hangoltak;
  - a szerepkör-nevek az ASEStats magyar címkéi (pl. az SG „Scoring Wing” = „Pontszerző csatár”); a szöveges megállapítások az ASEStats sablonjai, NBA-kalibráció nélkül;
  - a „büntetődobás stabilitás javítása” fejlesztendő-pont az FT% ≤ P50 esetén jelenik meg (a szabály szerint a játékosok kb. felénél);
  - a dobásbontás (közeli ≤ 8 láb / közép) a dobás-eseményekből jön, a `fga` a motorban a három bontás összege: a box score-tól játékossoronként ritkán néhány dobással eltérhet (migráció 003 megjegyzése);
  - a lekérdezés a szezon összes játékosára szól (kb. 1000 sor, 1 lap), szezononként egyszer, gyorsítótár nélkül;
  - forma-trend és hasonló játékosok nincs.

- **Csapat-elemzés – megvalósítási döntések, felülbírálhatók:**
  - a benchmark a szakasz legalább 10 meccset játszott csapataiból épül (min. 8 csapat); kisebb mintájú csapatnál és a play-inben tájékoztató üzenet jön. A rájátszásban 2025/26-ban pont 8 csapat éri el a küszöböt;
  - NBA-kalibráció (valós adaton mérve): három roster-jelzés és a védelmi lepattanó percentilis-alapú lett (lásd a BACKLOG fejlesztési történetét: `scorerDependency` ≥ 80., `weakReboundingPresence` ≤ 20. percentilis, `dreb_rate` ≥ 60 / ≤ 40); az FT-szabály küszöbe 0,23 (FTM / FGA). **Változatlan ASEStats-küszöbök, NBA-kalibráció nélkül:** a „kiegyensúlyozott belső-külső” szabály (|2P-arány − 3P-arány| ≤ 0,08; az NBA-ban 4/30 csapatnál teljesül), a poszt-percek kockázati küszöbei (PG 11/16, SG 9/14, SF 10/15, PF 8/13, C 8/12 %), a stílus-felismerés percentilis-küszöbei (60/70/75) és `MIN_CREATORS = 2`. Ha ezek zavarók, az szakmai döntés;
  - a roster poszt-, szerepkör- és használat-adata a Játékos-elemzésé: csak az alkalmas (8 meccs / 18 perc) és benchmarkkal rendelkező játékosnak van szerepköre és használata (a perce mindenkinél számít). 2025/26 alapszakaszban csapatonként 7–22 alkalmas játékos van, a rájátszásban 2–5, ezért ott a roster-alapú rész vékony (a nézet 6 alatt figyelmeztet). Alternatíva: a rájátszás rosterét az alapszakasz játékos-benchmarkjához mérni (külön döntés);
  - a használat-koncentráció a top-2 játékos per-36 `usageProxy` részesedése az alkalmasak összegéből (nem USG%, T18);
  - nincs magasság-alapú elem (az ESPN-adat nem tartalmazza), nincs forma / clutch / dobástérkép / lineup / impact profil;
  - a csapat `val` értéke a csapat összesített box score-jából számolt `simpleValuation()` (a csapatszintű eladott labdákkal), nem a játékosok összege;
  - a posztfeloldás a Játékos-elemzés ESPN G / F / C → statisztikai illesztése (lásd fent), ezért a PG-perc kicsi (a Lakersnél 14%), és ez a „PG szűk rotáció” kockázatot gyakran kiváltja;
  - a számítás a böngészőben fut (kb. 50 ms), gyorsítótár nélkül; a nézet a liga játékosainak (kb. 1000 sor) és a csapat játékosainak lekérdezését is indítja (a Játékosok / Játékos-részletek nézetekkel azonos hookok, de nézetenként külön lekérdezéssel).
- **Scouting – megvalósítási döntések, felülbírálhatók:**
  - a saját csapat a globális csapatválasztóé (alapból a követett csapat), az ellenfél a nézet saját állapota; alapértelmezés: a csapat következő le nem játszott meccsének ellenfele, lezárt szezonban (2025/26) az utolsó lejátszotté. Az ellenfél-választás nem perzisztens;
  - a riport szakaszonként készül, csak ott, ahol mindkét csapatnak van meccse; küszöb: mindkét csapat ≥ 10 meccs és legalább 8 csapat a poolban (azonos a Csapat-elemzéssel). A rájátszásban 2025/26-ban pont 8 csapat éri el, a play-inben egy sem;
  - **poszt-vödör:** az ESPN G / F / C jelölése helyett a Játékos-elemző motor statisztikailag illesztett egy posztja (különben PG = SG és SF = PF azonos sorokat kapna, dupla súllyal). A PG-pool kicsi, ezért egyes csapatoknál a PG-hely a „combo guard” tartalék-szabályból töltődik;
  - a rotáció: ≥ 5 meccs és ≥ 10 perc/meccs (saját érték; az ASEStats nem szűrt, a motor pedig a kulcsjátékosokat a teljes lista z-pontjaiból választja);
  - **a nyerési esély nem kalibrált:** logisztikus függvény a percentilis-alapú rating-különbségen (osztó 18, ASEStats-érték), plusz a poszt-párharc korrekciója (±15 pont). Lakers–Thunder alapszakaszban 35.5%, rájátszásban 8% (az alsó határ, 8 csapatos pool). Visszamérés (a lezárt 1231 alapszakasz-meccsen a becsült és a tényleges kimenetel) külön egység;
  - a kulcsjátékos-küszöbök (AST ≥ 2.5 és AST/TO ≥ 1.4 a játékszervezőknél, 3PA ≥ 1.5 és 3P% ≥ 34 a tripla-veszélynél) az ASEStats FIBA-értékei, NBA-kalibráció nélkül: a Lakersnél Doncic és Reaves mind a négy kulcsjátékos-listán szerepel. A szöveges megállapítások az ASEStats sablonjai;
  - a „PER-proxy” és „WS-proxy” az ASEStats egyszerű becslései (nem a valódi PER / win share);
  - dobásprofil-ütközés (`shotProfileContext`) és sérülés-kontextus nincs (a motorban megvan, az adapter nem tölti; sérülésadat az adatbázisban nincs);
  - nincs magasság-alapú elem; a „Következő mérkőzés” sor csak a dátumot és a pályaválasztást írja ki; az ellenfél-lista a 29 másik csapat, a konferencia nem számít.
- **Meccs utáni riport – megvalósítási döntések, felülbírálhatók:**
  - a riport a Meccs-részletekben, a kiválasztott csapat nézőpontjából készül (a másik csapaté nem); csak lezárt meccsre, csapatsorral;
  - a szezonreferencia a szakasz összesítője a vizsgált meccs nélkül; kis mintánál (< 3 meccs) a liga medián. A liga-benchmark a szakasz ≥ 10 meccset játszott csapataiból áll (min. 8 csapat): a rájátszásban 8 csapat éri el, a play-inben egy sem (ott csak szezonátlag);
  - **Impact score kalibráció:** az osztályküszöbök NBA-adaton újrakalibrálva (alappillér 47, rotáció 25; ASEStats: 52 / 38). A MVP-szabályok változatlanok (meccs legjobbja ≥ 60 és legalább 22 / 18 perc); a Lakers-szezonon a meccsek 29%-ában (24/82) nincs MVP, mert a meccs legjobb pontszáma < 60 és senki sem éri el a 68-at. Ha zavaró, a küszöb külön szakmai döntés;
  - **változatlan ASEStats-küszöbök, NBA-kalibráció nélkül:** a per-meccs VAL-küszöbök a játékos-hatásban (pozitív: VAL ≥ 10; negatív: VAL ≤ 5; kiugró: VAL ≥ 18; gyenge meccs: VAL ≤ 3), a VAL/36-os küszöbök (18, 16, 11, 45-ös normalizálás), a USG% sávok (15% / 25%), a meccs-párharc küszöbei (eFG 5 pp, TO 4 pp, OREB 10 pp, FT 7 pp) és a védekezési sávok (DRtg ±4, eFG ±2,5 pp, TO ±3 pp). A percküszöbök 48 percre skálázva (×1,2);
  - a poszt a Játékos-elemzés statisztikai illesztéséből jön (a 2026-10-24-i finomítás óta a PG-pool 71 fő; Dončić, Reaves PG); a szerepkörök (`roles`) nincsenek feltöltve (a motor a játékos-riportban nem használja);
  - X-faktor visszacsatolás nincs (a Scouting riportja nincs mentve); a „Reflexió” szakasz ezért üres;
  - **dobástérkép (2026-11-12):** a zóna a tárolt besorolás (gyűrű ≤ 4 láb, „festék” 4–8 láb – nem a festék-téglalap –, középtáv, saroktripla az alapvonaltól 14 lábig, íven túli tripla). A szezonreferencia a szakasz többi lezárt meccse, csak értelmezhető szezonátlag mellett (kis mintánál / liga-referenciánál nincs zóna-összevetés, mert a ligának nincs zóna-benchmarkja). Az ellenfél oldalán csak a meccs zónái látszanak (az ellenfél szezonbeli dobásai nincsenek betöltve). **Változatlan ASEStats-küszöbök, NBA-kalibráció nélkül:** festékfókusz / festék-visszaesés ±6 pp, gyűrű-befejezés −10 pp legalább 10 kísérletnél (cél legfeljebb +12 pp), gyűrűnyomás +6 pp arány és +4 pp FG%, saroktripla +3 / +3, középtáv +6 pp és index −4, tripla-volumen +6 / −5, index ±5; a dobáshely-mix index súlyai (gyűrű 1,25, festék 0,8, saroktripla 1,2, íven túli 0,65, középtáv −0,9); játékosnál 4 dobástól: belső ≥ 45% és ≥ 58% FG, saroktripla ≥ 2 és ≥ 38%, középtáv ≥ 45% és ≤ 38%, tripla ≥ 50% és ≤ 30%. A Lakers-szezonon a meccsek kb. 30%-ában hoz új sort. Ha zavaró, a kalibráció szakmai döntés;
  - a dobástérkép-lefedettség: ±3 dobás eltérés a box score FGA-jától az ESPN-adat sajátja (jelzés nélkül, a lefedettség-sorban látszik), fölötte adatminőségi jelzés, 10% fölött nincsenek zóna-szabályok (a 2025/26-os Lakers és Bulls meccseken eltérés nincs);
  - a szezonbeli dobások csapatváltáskor és minden megnyitáskor újra lekérdeződnek (kb. 7600 sor, 8 lap, kb. 1–4 mp), gyorsítótár nincs; a riport ezek nélkül nem jelenik meg;
  - nincs lineup, clutch, pontforrás, negyedek (nincs linescore) – a terv 3. egysége;
  - a szöveges megállapítások az ASEStats sablonjai (néhol angol szakszó: „short roll”, „skip-pass”, „wedge set”);
  - az MVP / kiugró / gyenge listák két külön szabályból jönnek (a meccs-szintű kiemelés és az osztály), ezért egy játékos szerepelhet „Pozitív hatás”-ként és alacsony osztállyal is (alacsony használat + jó VAL/36, de kis impact-pontszám); az egyeztetés (`reconcilePlayerImpact`) csak a vezető osztályokat szűri;
  - a szezon- és játékos-összesítő minden megnyitáskor újra lekérdeződik (nincs gyorsítótár).
- **A választás megőrzése:** most frissítés után az alapértelmezés jön vissza (az ASEStats is így működik). Ha kell, hogy a böngésző megjegyezze (localStorage), az külön döntés.
- **Döntés (2026-10-12): a 2027-es tabella nem íródik, amíg nincs lezárt meccs** (`writeStandings()` 0-t ad, `ℹ` tájékoztatás); a Tabella nézet addig üres állapotot mutat. Csapatszűrő a ligás Tabellán: kiemelés (mind a 30 csapat látszik). Eredeti megfigyelés – **ESPN-tabella a még le nem játszott szezonra:** a 2027-es lekérdezés már 2–0 / 0–2 mérleget ad, miközben nálunk nincs lejátszott 2026/27-es meccs (valószínűleg az ESPN előszezont is számol vagy előbbre tart). A Tabella nézetnél eldöntendő, mit mutat ilyenkor; az `nba.standings` 2027-es sorát addig nem érdemes írni, amíg a `games`-szel nem egyezik.
- **Ligaszintű nézetek és a csapatszűrő:** a csapat most mindig ki van választva. A Tabellán kiemelésre szolgál (kész, 2026-10-12). A ligás Játékosok nézetnél még el kell dönteni, hogy a szűrő ott rejtve van, kiemelésre szolgál, vagy kap „összes csapat” opciót.
- **Mérkőzések nézet – megvalósítási döntések, felülbírálhatók:**
  - a „Következő mérkőzések” alapból az első 5 meccset mutatja; az elhalasztott és a törölt meccs is itt szerepel (státusz-jelvénnyel), nem tűnik el;
  - a kezdés a böngésző helyi idejében látszik, a dátum az amerikai keleti parti nap (`game_date`);
  - a hosszabbítás jele „HU” / „2HU” (hosszabbítás után);
  - a kártyák: Mérleg, Hazai, Idegenbeli, Pontkülönbség / meccs (győzelmi arány nincs, az a Tabellára kerül);
  - a sorok nem kattinthatók: a meccs-részletek (box score) külön egység;
  - az NBA Cup döntője (semleges helyszín) az ESPN szerinti pályaválasztónál „Hazai” meccsként számít.
- **Játékosok nézet – megvalósítási döntések, felülbírálhatók:**
  - a nézet a kiválasztott csapat játékosait mutatja (nem ligás ranglista); a szezon közben igazolt játékosnál csak az adott csapatnál játszott meccsek számítanak. A ligaszintű játékoslista a fenti „ligaszintű nézetek” kérdés eldöntése után külön egység;
  - 19 oszlop (M, K, MIN, PTS, REB, AST, STL, BLK, TOV, FG%, 3P%, FT%, TS%, eFG%, VAL, +/-), mind meccsenkénti átlag, a +/- is. A tábla kb. 1380 px széles: 1440 px-es ablakban az utolsó négy oszlop (TS%, eFG%, VAL, +/-) vízszintes görgetéssel érhető el;
  - alaprendezés: PTS csökkenő (az ASEStatsben VAL; itt a VAL oszlop keskenyebb ablakban nem látszik görgetés nélkül);
  - nincs percküszöb: a 2 meccset játszó játékos is szerepel, és a százalékoknál elöl is végezhet (kis minta, T15);
  - az ASEStats „Pont hat.” / „Véd. idx” saját mutatói (T13) és a „Forma” sparkline nem került át; a névkereső sem (egy csapatnak 15–33 sora van);
  - a név nem kattintható: a játékos-részletek külön egység;
  - a poszt-jelvény színe az ESPN G / F / C rövidítésének első illeszkedő posztját követi (G → PG, F → SF színe);
  - a mezszám, a poszt és a kép a játékos-törzsadat aktuális értéke, nem a csapatnál töltött időszaké.
- **Meccs-részletek – megvalósítási döntések, felülbírálhatók:**
  - a nézet a kiválasztott csapat nézőpontjából mutat mindent (a csapat áll elöl a fejlécben, a csapatstatisztikában és a box score-ok sorrendjében), nem a hagyományos vendég–hazai sorrendben;
  - csak lejátszott meccs nyitható meg; a megnyitó a sor végi „Box score” gomb, nem a teljes sor;
  - a csapatösszeg a csapatsorból jön (külön „Csapatstatisztika” tábla), a box score táblának nincs összesítő sora;
  - a box score 17 oszlopa: MIN, PTS, FG, 3P, FT (bedobott/kísérlet), OREB, REB, AST, STL, BLK, TOV, PF, +/-, VAL; DREB, százalék és TS% / eFG% nincs benne;
  - a nulla perces, de pályára lépett játékos (szezononként kb. 130 sor) a táblában marad, a DNP külön sorban áll a tábla alatt;
  - a DNP indoka az ESPN angol szabad szövege kisbetűvel (228-féle); csak a „COACH'S DECISION” van lefordítva („edzői döntés”);
  - negyedenkénti eredmény nincs: a `games` táblában nincs linescore (séma-bővítés + import-változtatás kellene – külön döntés);
  - dobástérkép nincs a nézetben (roadmap 5.);
  - a játékosnév nem kattintható (a játékos-részletek külön egység);
  - a box score nem gyorsítótárazott: minden megnyitás 2 lekérdezés (kb. 30 sor).
- **Játékos-részletek – megvalósítási döntések, felülbírálhatók:**
  - a napló csak a kiválasztott csapat színeiben játszott meccseket mutatja (ahogy a lista átlagai is); a szezon közben igazolt játékos másik csapatnál játszott meccsei nem látszanak, pedig a lekérdezés azokat is visszaadja;
  - a részletnézet a lista szakaszát mutatja, és a fülváltás a listára is visszahat (közös szakasz-választás); fül csak akkor van, ha a játékos több szakaszban is pályára lépett;
  - négy kártya: Mérkőzés, Pont / Lepattanó / Gólpassz meccsenként – a lista soraiból, nem a naplóból újraszámolva; perc, százalékok, VAL, +/- csak a listán;
  - a napló 19 oszlopa: Dátum, Helyszín, Ellenfél, Kimenetel, Eredmény, K, MIN, PTS, FG, 3P, FT, REB, AST, STL, BLK, TOV, PF, +/-, VAL; OREB nincs (a box score-ban van). 1440 px-es ablakban az utolsó hat–hét oszlop (az ellenfelek nevének hosszától függően AST-től vagy STL-től) vízszintes görgetéssel érhető el;
  - alaprendezés: a legfrissebb meccs elöl; nincs összesítő sor és nincs forma-grafikon;
  - a DNP meccsek nincsenek a táblában: a tábla alatt indokonként összevonva állnak (pl. „edzői döntés 12×”). Ez nem a kihagyott meccsek teljes köre – az ESPN csak a meccs keretébe nevezett játékost sorolja fel (LeBron James: 60 lejátszott meccs, 0 DNP-sor a 82-ből);
  - a meccs-sor nem kattintható: a Meccs-részletek más tabon él, az átnavigáláshoz AppShell-szintű állapot kellene (külön döntés);
  - a napló nem gyorsítótárazott: minden megnyitás 1 lekérdezés (legfeljebb kb. 110 sor).
- **Csapatstatisztika – megvalósítási döntések, felülbírálhatók:**
  - a kiválasztott csapat mutatói a szakaszában; a rangsor a szakaszban játszott csapatok között készül (rájátszás: 16, play-in: 8 csapat), holtversenynél azonos helyezéssel; az 1. a legjobb (a kapott pontnál, eladott labdánál, személyi hibánál, DRtg-nél, TO%-nál a kevesebb);
  - a liga átlag a csapatok mutatóinak súlyozatlan átlaga;
  - mutatók: 17 alap (pont, kapott pont, FG% / 3P% / FT% / TS% / eFG%, lepattanó, támadó lepattanó, gólpassz, szerzett labda, blokk, eladott labda, személyi hiba, festékpont, gyorsindítás-pont, pont eladott labdából) és 7 fejlett (tempó, ORtg, DRtg, NetRtg, TO%, OREB%, FT-mutató);
  - a tempó és mindkét rating közös birtoklásszámot használ ((saját + ellenfél) / 2, T14); birtoklás = FGA + 0,44·FTA + TOV − OREB; a tempó 48 percre vetített (48 perc meccsenként + 5 perc hosszabbításonként); TO% Oliver-féle (T14); FT-mutató = FTM / FGA (T17);
  - a festékpont, a gyorsindítás-pont és az eladott labdából szerzett pont az ESPN-nél nem minden meccsen van: az átlag csak azokból a meccsekből számolódik, ahol van érték;
  - az eladott labda a csapatszintű eladott labdákat is tartalmazza (a csapatsorból), ezért kicsit több, mint a játékosok összege;
  - az a meccs, amelyiknek az ellenfél-sora hiányzik, kimarad, és a nézet figyelmeztet (a valós adatban nincs ilyen);
  - a lekérdezés csak a szezon kulcsára épül (a második kulcs a szezon azonosítója): csapatváltáskor nincs új lekérdezés, szezonváltáskor van (3 lap, kb. 2650 sor); gyorsítótár nincs;
  - nincs szezon-trend, forma és ellenfél-oldali bontás (pl. kapott 3P%): külön egység.
- **Tabella – megvalósítási döntések, felülbírálhatók:**
  - két konferencia-fül (Keleti / Nyugati), a kiválasztott csapat konferenciája nyílik meg; a fül választása a csapathoz kötött (csapatváltáskor visszaáll); az összes 30 csapatos ligás sorrend nincs;
  - csak alapszakasz van (az `nba.standings` csak az alapszakasz tabelláját tárolja, 004), ezért nincs szakasz-választó;
  - a sorrend alapból a hivatalos kiemelés (`conference_seed`), minden oszlop rendezhető; a play-in sáv (7–10.) és a kiesők nincsenek külön jelölve, csak a clincher-jelvény;
  - a clincher-jelvények magyarázata az ESPN saját leírása (`*`, `z`, `y`, `x`, `xp`, `pb`, `e`), a tábla alatt csak a benne előforduló kódoké;
  - a PF / PA / különbség a tárolt összpontból számolt meccsenkénti átlag (az ESPN összpontja 1 ponttal eltérhet a `team_game_stats`-tól, lásd a tabella-import megfigyelését);
  - a Hazai / Idegen / Div. / Konf. / L10 oszlop az ESPN szövege (pl. „28-13”), rendezéskor győzelmi aránnyá alakítva;
  - a tabella naponta frissül (10:00 CET import), nem a `games`-ből élőben számolódik: a nézet nem jelzi a pillanatkép idejét (`updated_at` van, de nem jelenik meg);
  - nincs GY% szerinti ligasorrend és nincs pont-/forma-grafikon.
- **Meccs-lekérdezés gyorsítótára:** a `useTeamGames` nem tárol; csapat- vagy szezonváltáskor (és a tabra visszalépve) újra lekérdez (kb. 100 sor). Ha zavaró, kulcsolt közös tároló kell – az adatréteg-döntés.
- **Tabella-tábla sémája:** a döntés megvan (kell külön tábla, 2026-10-10), de az oszlopokat (kiemelés, GB, sorozat, clinch, hazai/idegen mérleg, utolsó 10) a migráció megírása előtt egyeztetni kell.
- **Tárhely-figyelés a napi futásban:** a projektméretet (`pg_database_size`) a service role csak SQL-függvényen át tudja lekérdezni (PostgREST RPC). Ehhez új migráció kell (pl. `nba.project_size_bytes()`), ami séma-változtatás → döntés kell. Alternatíva: marad a kézi ellenőrzés a Supabase dashboardon.
