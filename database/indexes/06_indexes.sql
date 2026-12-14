-- SITP Recaudo | 3 indices secundarios para la tabla historica
-- Ejecutar una sola vez, DESPUES de guardar el benchmark sin indices.
USE sitp_recaudo;

-- Busquedas por rango temporal, sin aplicar DATE() al campo filtrado.
-- INDICE idx_hist_fecha: acelera las busquedas por rango de fecha y hora.
CREATE INDEX idx_hist_fecha ON validacion_historica (fecha);

-- Igualdad de parada y rango temporal; orden por fecha dentro de parada.
-- INDICE idx_hist_parada_fecha: busca por estacion y fecha.
-- Despues lo reemplaza idx_hist_cobertura (ver 18_reemplazo_indice.sql).
CREATE INDEX idx_hist_parada_fecha ON validacion_historica (parada_origen, fecha);

-- Igualdad de tarjeta anonimizada y rango temporal.
-- INDICE idx_hist_tarjeta_fecha: encuentra rapido los viajes de una tarjeta.
CREATE INDEX idx_hist_tarjeta_fecha ON validacion_historica (tarjeta_hash, fecha);

ANALYZE TABLE validacion_historica;
SHOW INDEX FROM validacion_historica;
