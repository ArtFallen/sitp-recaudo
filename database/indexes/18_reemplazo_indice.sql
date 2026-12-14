-- SITP Recaudo | Retira el indice que reemplaza idx_hist_cobertura.
-- Ejecutar una vez, despues de 17_benchmark_cobertura.sql.
-- idx_hist_cobertura (parada_origen, fecha, valor_cobrado) empieza por las mismas
-- columnas que idx_hist_parada_fecha, atiende las mismas busquedas y evita leer la tabla.
-- Quedan tres indices secundarios: fecha, tarjeta/fecha y cobertura.
USE sitp_recaudo;
DROP INDEX idx_hist_parada_fecha ON validacion_historica;
ANALYZE TABLE validacion_historica;
SHOW INDEX FROM validacion_historica;
