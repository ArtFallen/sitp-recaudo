-- SITP Recaudo | Resumen analitico por dia calendario y hora.
-- Ejecutar como root, despues de 12_roles.sql y scripts/mejoras_analitica.sql.
USE sitp_recaudo;

-- Solo publica conteos y sumas: no expone hashes de tarjetas.
-- Distingue un monto ausente (NULL) de un cobro de cero.
-- VISTA vw_resumen_analitico: resumen por dia y hora para el analista.
CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_resumen_analitico AS
SELECT DATE(fecha) AS dia, HOUR(fecha) AS hora,
       COUNT(*) AS validaciones,
       COUNT(DISTINCT tarjeta_hash) AS tarjetas_distintas,
       COUNT(DISTINCT parada_origen) AS estaciones,
       SUM(valor_cobrado IS NULL) AS montos_nulos,
       COALESCE(SUM(valor_cobrado = 0), 0) AS cobros_en_cero,
       SUM(valor_cobrado) AS recaudo_cop
FROM validacion_historica
GROUP BY DATE(fecha), HOUR(fecha);

-- El analista lee los agregados; sigue sin acceso a validacion_historica.
GRANT SELECT ON sitp_recaudo.vw_resumen_analitico TO 'rol_analista'@'%';
GRANT SELECT ON sitp_recaudo.vw_recaudo_por_troncal TO 'rol_analista'@'%';
