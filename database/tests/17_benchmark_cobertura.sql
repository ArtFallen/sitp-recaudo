-- SITP Recaudo | Benchmark B2: igualdad de parada y rango temporal.
-- Compara tres accesos sin borrar indices. Ejecutar despues de mejoras_analitica.sql y antes de 18_reemplazo_indice.sql.
-- Solo lectura. Repetir varias veces y usar la mediana: la cache altera los tiempos.
USE sitp_recaudo;
SET @parada_prueba = (SELECT parada_origen FROM validacion_historica
                     WHERE parada_origen IS NOT NULL ORDER BY id LIMIT 1);

SELECT 'B2a: sin indices por parada ni fecha' AS prueba;
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(valor_cobrado)
FROM validacion_historica IGNORE INDEX (idx_hist_parada_fecha, idx_hist_cobertura, idx_hist_fecha)
WHERE parada_origen = @parada_prueba
  AND fecha >= '2026-11-28 00:00:00' AND fecha < '2026-11-30 00:00:00';

SELECT 'B2b: idx_hist_parada_fecha' AS prueba;
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(valor_cobrado)
FROM validacion_historica FORCE INDEX (idx_hist_parada_fecha)
WHERE parada_origen = @parada_prueba
  AND fecha >= '2026-11-28 00:00:00' AND fecha < '2026-11-30 00:00:00';

SELECT 'B2c: idx_hist_cobertura' AS prueba;
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(valor_cobrado)
FROM validacion_historica FORCE INDEX (idx_hist_cobertura)
WHERE parada_origen = @parada_prueba
  AND fecha >= '2026-11-28 00:00:00' AND fecha < '2026-11-30 00:00:00';

SELECT 'B2d: eleccion libre del optimizador' AS prueba;
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(valor_cobrado)
FROM validacion_historica
WHERE parada_origen = @parada_prueba
  AND fecha >= '2026-11-28 00:00:00' AND fecha < '2026-11-30 00:00:00';
