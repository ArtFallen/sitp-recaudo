-- SITP Recaudo | 3 vistas de negocio
USE sitp_recaudo;

-- VISTA vw_saldo_tarjeta: muestra el tipo, el saldo y el estado de cada tarjeta.
CREATE OR REPLACE VIEW vw_saldo_tarjeta AS
SELECT t.id AS tarjeta_id, t.numero, tt.codigo AS tipo_tarjeta,
       t.usuario_id, t.saldo, t.estado
FROM tarjeta t JOIN tipo_tarjeta tt ON tt.id = t.tipo_tarjeta_id;

-- VISTA vw_movimientos_tarjeta: extracto de la tarjeta.
-- Junta las recargas (valor positivo) y los viajes (valor negativo).
CREATE OR REPLACE VIEW vw_movimientos_tarjeta AS
SELECT r.id AS movimiento_id, r.tarjeta_id, r.fecha,
       'RECARGA' AS tipo_movimiento, r.monto AS monto_neto
FROM recarga r
UNION ALL
SELECT v.id, v.tarjeta_id, v.fecha, 'VALIDACION', -v.valor_cobrado
FROM validacion v;

-- Datos de origen, sin atribuirlos a estaciones ficticias.
-- VISTA vw_demanda_diaria_parada: validaciones y recaudo por dia y estacion.
CREATE OR REPLACE VIEW vw_demanda_diaria_parada AS
SELECT DATE(fecha) AS dia, parada_origen, COUNT(*) AS validaciones,
       COUNT(valor_cobrado) AS montos_disponibles, SUM(valor_cobrado) AS recaudo_cop
FROM validacion_historica
GROUP BY DATE(fecha), parada_origen;

SELECT TABLE_NAME FROM information_schema.VIEWS
WHERE TABLE_SCHEMA = DATABASE() ORDER BY TABLE_NAME;
SELECT * FROM vw_saldo_tarjeta ORDER BY tarjeta_id LIMIT 5;
SELECT * FROM vw_movimientos_tarjeta ORDER BY fecha, tipo_movimiento, movimiento_id LIMIT 5;
SELECT * FROM vw_demanda_diaria_parada ORDER BY validaciones DESC, dia, parada_origen LIMIT 5;
