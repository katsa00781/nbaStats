-- 005 – Heti naplótakarítás (pg_cron) a közös `ugkettlebell` projektben
-- Állapot: 2026-12-26-án ÉLESÍTVE (felhasználói kérésre); újrafuttatható, a
-- cron.schedule() azonos névnél a meglévő feladatot frissíti.
--
-- A percenkénti `live-scan-every-minute` cron (ASEStats) naplói 262 MB-ot
-- foglaltak az 500 MB-os közös keretből. Csak a két naplótáblát érinti, a
-- `public` és az `nba` séma adatait nem. Időpontok UTC-ben, minden kedden.
-- Két feladat kell: a VACUUM nem futhat más utasítással egy tranzakcióban.

-- 04:10 – a 7 napnál régebbi cron-futásnapló törlése
select cron.schedule(
  'weekly-log-cleanup-delete',
  '10 4 * * 2',
  $$delete from cron.job_run_details where start_time < now() - interval '7 days'$$
);

-- 04:20 – a felszabadult hely visszaadása (a HTTP-naplóból élő sor nem törlődik)
select cron.schedule(
  'weekly-log-cleanup-vacuum',
  '20 4 * * 2',
  $$vacuum (full, analyze) net._http_response, cron.job_run_details$$
);

-- Leállítás: select cron.unschedule('weekly-log-cleanup-delete');
--            select cron.unschedule('weekly-log-cleanup-vacuum');
