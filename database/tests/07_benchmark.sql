-- SITP Recaudo | ejecutar antes y despues de 06_indexes.sql
-- EXPLAIN ANALYZE ejecuta las consultas, mostrando tiempos reales y filas.
-- No modifica registros. Los tiempos dependen de cache y hardware.
USE sitp_recaudo;

-- Elegir valores reales de forma reproducible.
SET @parada_prueba = (SELECT parada_origen FROM validacion_historica
                     WHERE parada_origen IS NOT NULL ORDER BY id LIMIT 1);
SET @tarjeta_prueba = (SELECT tarjeta_hash FROM validacion_historica
                      WHERE tarjeta_hash IS NOT NULL ORDER BY id LIMIT 1);

SELECT 'B1: rango temporal' AS prueba;
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(valor_cobrado)
FROM validacion_historica
WHERE fecha >= '2026-11-28 07:00:00' AND fecha < '2026-11-28 07:10:00';

SELECT 'B2: parada y rango temporal' AS prueba;
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(valor_cobrado)
FROM validacion_historica
WHERE parada_origen = @parada_prueba
  AND fecha >= '2026-11-28 00:00:00' AND fecha < '2026-11-30 00:00:00';

SELECT 'B3: tarjeta y rango temporal' AS prueba;
EXPLAIN ANALYZE
SELECT COUNT(*), SUM(valor_cobrado)
FROM validacion_historica
WHERE tarjeta_hash = @tarjeta_prueba
  AND fecha >= '2026-11-28 00:00:00' AND fecha < '2026-11-30 00:00:00';
