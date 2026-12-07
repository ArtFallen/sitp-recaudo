-- SITP Recaudo | 3 indices secundarios para la tabla historica
-- Ejecutar una sola vez, DESPUES de guardar el benchmark sin indices.
USE sitp_recaudo;

-- Busquedas por rango temporal, sin aplicar DATE() al campo filtrado.
CREATE INDEX idx_hist_fecha ON validacion_historica (fecha);

-- Igualdad de parada y rango temporal; orden por fecha dentro de parada.
CREATE INDEX idx_hist_parada_fecha ON validacion_historica (parada_origen, fecha);

-- Igualdad de tarjeta anonimizada y rango temporal.
CREATE INDEX idx_hist_tarjeta_fecha ON validacion_historica (tarjeta_hash, fecha);

ANALYZE TABLE validacion_historica;
SHOW INDEX FROM validacion_historica;
