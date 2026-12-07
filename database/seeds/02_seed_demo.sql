-- SITP Recaudo | Datos de prueba v1 (todos simulados)
-- Ejecutar una sola vez, antes de crear triggers de recaudo.
-- No carga ni inventa validaciones historicas reales.
-- Las tarifas de este archivo son ficticias, no tarifas oficiales.
SET NAMES utf8mb4;
USE sitp_recaudo;

DROP PROCEDURE IF EXISTS sp_seed_demo_temporal;
DELIMITER $$
CREATE PROCEDURE sp_seed_demo_temporal()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    IF EXISTS (SELECT 1 FROM troncal WHERE codigo = 'DEMO-T01') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Datos demo ya cargados';
    END IF;
    IF EXISTS (SELECT 1 FROM information_schema.TRIGGERS
               WHERE TRIGGER_SCHEMA = DATABASE()
                 AND EVENT_OBJECT_TABLE IN ('tarjeta', 'recarga', 'validacion')) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ejecutar seed antes de triggers de recaudo';
    END IF;

    INSERT INTO troncal (codigo, nombre) VALUES
        ('DEMO-T01', 'Troncal de prueba 01'),
        ('DEMO-T02', 'Troncal de prueba 02'),
        ('DEMO-T03', 'Troncal de prueba 03'),
        ('DEMO-T04', 'Troncal de prueba 04'),
        ('DEMO-T05', 'Troncal de prueba 05'),
        ('DEMO-T06', 'Troncal de prueba 06'),
        ('DEMO-T07', 'Troncal de prueba 07'),
        ('DEMO-T08', 'Troncal de prueba 08'),
        ('DEMO-T09', 'Troncal de prueba 09'),
        ('DEMO-T10', 'Troncal de prueba 10');

    INSERT INTO parada (codigo, nombre, tipo, troncal_id) VALUES
        ('DEMO-P01', 'Estacion de prueba 01', 'ESTACION', (SELECT id FROM troncal WHERE codigo = 'DEMO-T01')),
        ('DEMO-P02', 'Estacion de prueba 02', 'ESTACION', (SELECT id FROM troncal WHERE codigo = 'DEMO-T02')),
        ('DEMO-P03', 'Estacion de prueba 03', 'ESTACION', (SELECT id FROM troncal WHERE codigo = 'DEMO-T03')),
        ('DEMO-P04', 'Estacion de prueba 04', 'ESTACION', (SELECT id FROM troncal WHERE codigo = 'DEMO-T04')),
        ('DEMO-P05', 'Estacion de prueba 05', 'ESTACION', (SELECT id FROM troncal WHERE codigo = 'DEMO-T05')),
        ('DEMO-P06', 'Estacion de prueba 06', 'ESTACION', (SELECT id FROM troncal WHERE codigo = 'DEMO-T06')),
        ('DEMO-P07', 'Estacion de prueba 07', 'ESTACION', (SELECT id FROM troncal WHERE codigo = 'DEMO-T07')),
        ('DEMO-P08', 'Estacion de prueba 08', 'ESTACION', (SELECT id FROM troncal WHERE codigo = 'DEMO-T08')),
        ('DEMO-P09', 'Estacion de prueba 09', 'ESTACION', (SELECT id FROM troncal WHERE codigo = 'DEMO-T09')),
        ('DEMO-P10', 'Estacion de prueba 10', 'ESTACION', (SELECT id FROM troncal WHERE codigo = 'DEMO-T10'));

    INSERT INTO ruta (codigo, nombre, componente) VALUES
        ('DEMO-R01', 'Ruta de prueba 01', 'TRONCAL'),
        ('DEMO-R02', 'Ruta de prueba 02', 'TRONCAL'),
        ('DEMO-R03', 'Ruta de prueba 03', 'TRONCAL'),
        ('DEMO-R04', 'Ruta de prueba 04', 'TRONCAL'),
        ('DEMO-R05', 'Ruta de prueba 05', 'TRONCAL'),
        ('DEMO-R06', 'Ruta de prueba 06', 'TRONCAL'),
        ('DEMO-R07', 'Ruta de prueba 07', 'TRONCAL'),
        ('DEMO-R08', 'Ruta de prueba 08', 'TRONCAL'),
        ('DEMO-R09', 'Ruta de prueba 09', 'TRONCAL'),
        ('DEMO-R10', 'Ruta de prueba 10', 'TRONCAL');

    INSERT INTO ruta_parada (ruta_id, sentido, orden, parada_id) VALUES
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R01'), 'IDA', 1, (SELECT id FROM parada WHERE codigo = 'DEMO-P01')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R01'), 'IDA', 2, (SELECT id FROM parada WHERE codigo = 'DEMO-P02')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R02'), 'IDA', 1, (SELECT id FROM parada WHERE codigo = 'DEMO-P02')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R02'), 'IDA', 2, (SELECT id FROM parada WHERE codigo = 'DEMO-P03')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R03'), 'IDA', 1, (SELECT id FROM parada WHERE codigo = 'DEMO-P03')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R03'), 'IDA', 2, (SELECT id FROM parada WHERE codigo = 'DEMO-P04')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R04'), 'IDA', 1, (SELECT id FROM parada WHERE codigo = 'DEMO-P04')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R04'), 'IDA', 2, (SELECT id FROM parada WHERE codigo = 'DEMO-P05')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R05'), 'IDA', 1, (SELECT id FROM parada WHERE codigo = 'DEMO-P05')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R05'), 'IDA', 2, (SELECT id FROM parada WHERE codigo = 'DEMO-P06')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R06'), 'IDA', 1, (SELECT id FROM parada WHERE codigo = 'DEMO-P06')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R06'), 'IDA', 2, (SELECT id FROM parada WHERE codigo = 'DEMO-P07')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R07'), 'IDA', 1, (SELECT id FROM parada WHERE codigo = 'DEMO-P07')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R07'), 'IDA', 2, (SELECT id FROM parada WHERE codigo = 'DEMO-P08')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R08'), 'IDA', 1, (SELECT id FROM parada WHERE codigo = 'DEMO-P08')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R08'), 'IDA', 2, (SELECT id FROM parada WHERE codigo = 'DEMO-P09')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R09'), 'IDA', 1, (SELECT id FROM parada WHERE codigo = 'DEMO-P09')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R09'), 'IDA', 2, (SELECT id FROM parada WHERE codigo = 'DEMO-P10')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R10'), 'IDA', 1, (SELECT id FROM parada WHERE codigo = 'DEMO-P10')),
        ((SELECT id FROM ruta WHERE codigo = 'DEMO-R10'), 'IDA', 2, (SELECT id FROM parada WHERE codigo = 'DEMO-P01'));

    INSERT INTO usuario (tipo_documento, numero_documento, nombres, apellidos, correo) VALUES
        ('CC', 'DEMO-U01', 'Usuario 01', 'Prueba', 'demo01@example.invalid'),
        ('CC', 'DEMO-U02', 'Usuario 02', 'Prueba', 'demo02@example.invalid'),
        ('CC', 'DEMO-U03', 'Usuario 03', 'Prueba', 'demo03@example.invalid'),
        ('CC', 'DEMO-U04', 'Usuario 04', 'Prueba', 'demo04@example.invalid'),
        ('CC', 'DEMO-U05', 'Usuario 05', 'Prueba', 'demo05@example.invalid'),
        ('CC', 'DEMO-U06', 'Usuario 06', 'Prueba', 'demo06@example.invalid'),
        ('CC', 'DEMO-U07', 'Usuario 07', 'Prueba', 'demo07@example.invalid'),
        ('CC', 'DEMO-U08', 'Usuario 08', 'Prueba', 'demo08@example.invalid'),
        ('CC', 'DEMO-U09', 'Usuario 09', 'Prueba', 'demo09@example.invalid'),
        ('CC', 'DEMO-U10', 'Usuario 10', 'Prueba', 'demo10@example.invalid');

    INSERT INTO tipo_tarjeta (codigo, nombre, requiere_usuario) VALUES
        ('DEMO-BASICA', 'Basica de prueba', FALSE),
        ('DEMO-PERSONALIZADA', 'Personalizada de prueba', TRUE);

    INSERT INTO tarjeta (numero, tipo_tarjeta_id, usuario_id, saldo, estado, creada_en) VALUES
        ('DEMO-C01', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), (SELECT id FROM usuario WHERE numero_documento = 'DEMO-U01'), 16800.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C02', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), (SELECT id FROM usuario WHERE numero_documento = 'DEMO-U02'), 16800.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C03', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), (SELECT id FROM usuario WHERE numero_documento = 'DEMO-U03'), 16800.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C04', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), (SELECT id FROM usuario WHERE numero_documento = 'DEMO-U04'), 16800.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C05', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), (SELECT id FROM usuario WHERE numero_documento = 'DEMO-U05'), 16800.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C06', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), (SELECT id FROM usuario WHERE numero_documento = 'DEMO-U06'), 16800.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C07', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), (SELECT id FROM usuario WHERE numero_documento = 'DEMO-U07'), 16800.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C08', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), (SELECT id FROM usuario WHERE numero_documento = 'DEMO-U08'), 16800.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C09', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), (SELECT id FROM usuario WHERE numero_documento = 'DEMO-U09'), 16800.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C10', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), (SELECT id FROM usuario WHERE numero_documento = 'DEMO-U10'), 16800.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C11', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-BASICA'), NULL, 20000.00, 'ACTIVA', '2026-11-27 08:00:00'),
        ('DEMO-C12', (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-BASICA'), NULL, 20000.00, 'ACTIVA', '2026-11-27 08:00:00');

    INSERT INTO punto_recarga (codigo, nombre, parada_id) VALUES
        ('DEMO-PR01', 'Punto de recarga de prueba 01', (SELECT id FROM parada WHERE codigo = 'DEMO-P01')),
        ('DEMO-PR02', 'Punto de recarga de prueba 02', (SELECT id FROM parada WHERE codigo = 'DEMO-P02')),
        ('DEMO-PR03', 'Punto de recarga de prueba 03', (SELECT id FROM parada WHERE codigo = 'DEMO-P03')),
        ('DEMO-PR04', 'Punto de recarga de prueba 04', (SELECT id FROM parada WHERE codigo = 'DEMO-P04')),
        ('DEMO-PR05', 'Punto de recarga de prueba 05', (SELECT id FROM parada WHERE codigo = 'DEMO-P05')),
        ('DEMO-PR06', 'Punto de recarga de prueba 06', (SELECT id FROM parada WHERE codigo = 'DEMO-P06')),
        ('DEMO-PR07', 'Punto de recarga de prueba 07', (SELECT id FROM parada WHERE codigo = 'DEMO-P07')),
        ('DEMO-PR08', 'Punto de recarga de prueba 08', (SELECT id FROM parada WHERE codigo = 'DEMO-P08')),
        ('DEMO-PR09', 'Punto de recarga de prueba 09', (SELECT id FROM parada WHERE codigo = 'DEMO-P09')),
        ('DEMO-PR10', 'Punto de recarga de prueba 10', (SELECT id FROM parada WHERE codigo = 'DEMO-P10'));

    INSERT INTO tarifa (tipo_tarjeta_id, componente, valor_pleno, valor_transbordo, ventana_transbordo_min, vigente_desde, vigente_hasta) VALUES
        ((SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-BASICA'), 'TRONCAL', 3200.00, 0.00, 110, '2026-01-01 00:00:00', NULL),
        ((SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-BASICA'), 'ZONAL', 3200.00, 0.00, 110, '2026-01-01 00:00:00', NULL),
        ((SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-BASICA'), 'DUAL', 3200.00, 0.00, 110, '2026-01-01 00:00:00', NULL),
        ((SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-BASICA'), 'CABLE', 3200.00, 0.00, 110, '2026-01-01 00:00:00', NULL),
        ((SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), 'TRONCAL', 3200.00, 0.00, 110, '2026-01-01 00:00:00', NULL),
        ((SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), 'ZONAL', 3200.00, 0.00, 110, '2026-01-01 00:00:00', NULL),
        ((SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), 'DUAL', 3200.00, 0.00, 110, '2026-01-01 00:00:00', NULL),
        ((SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), 'CABLE', 3200.00, 0.00, 110, '2026-01-01 00:00:00', NULL),
        ((SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-BASICA'), 'TRONCAL', 3000.00, 0.00, 110, '2025-01-01 00:00:00', '2026-01-01 00:00:00'),
        ((SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA'), 'TRONCAL', 3000.00, 0.00, 110, '2025-01-01 00:00:00', '2026-01-01 00:00:00');

    INSERT INTO recarga (tarjeta_id, punto_recarga_id, monto, fecha) VALUES
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C01'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR01'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C02'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR02'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C03'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR03'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C04'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR04'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C05'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR05'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C06'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR06'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C07'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR07'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C08'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR08'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C09'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR09'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C10'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR10'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C11'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR01'), 20000.00, '2026-11-28 07:00:00'),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C12'), (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR02'), 20000.00, '2026-11-28 07:00:00');

    INSERT INTO validacion (tarjeta_id, parada_id, ruta_id, tarifa_id, fecha, tipo_cobro, valor_cobrado, saldo_previo, saldo_posterior) VALUES
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C01'), (SELECT id FROM parada WHERE codigo = 'DEMO-P01'), (SELECT id FROM ruta WHERE codigo = 'DEMO-R01'), (SELECT id FROM tarifa WHERE tipo_tarjeta_id = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA') AND componente = 'TRONCAL' AND vigente_desde = '2026-01-01 00:00:00'), '2026-11-28 08:00:00', 'PLENO', 3200.00, 20000.00, 16800.00),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C02'), (SELECT id FROM parada WHERE codigo = 'DEMO-P02'), (SELECT id FROM ruta WHERE codigo = 'DEMO-R02'), (SELECT id FROM tarifa WHERE tipo_tarjeta_id = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA') AND componente = 'TRONCAL' AND vigente_desde = '2026-01-01 00:00:00'), '2026-11-28 08:00:00', 'PLENO', 3200.00, 20000.00, 16800.00),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C03'), (SELECT id FROM parada WHERE codigo = 'DEMO-P03'), (SELECT id FROM ruta WHERE codigo = 'DEMO-R03'), (SELECT id FROM tarifa WHERE tipo_tarjeta_id = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA') AND componente = 'TRONCAL' AND vigente_desde = '2026-01-01 00:00:00'), '2026-11-28 08:00:00', 'PLENO', 3200.00, 20000.00, 16800.00),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C04'), (SELECT id FROM parada WHERE codigo = 'DEMO-P04'), (SELECT id FROM ruta WHERE codigo = 'DEMO-R04'), (SELECT id FROM tarifa WHERE tipo_tarjeta_id = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA') AND componente = 'TRONCAL' AND vigente_desde = '2026-01-01 00:00:00'), '2026-11-28 08:00:00', 'PLENO', 3200.00, 20000.00, 16800.00),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C05'), (SELECT id FROM parada WHERE codigo = 'DEMO-P05'), (SELECT id FROM ruta WHERE codigo = 'DEMO-R05'), (SELECT id FROM tarifa WHERE tipo_tarjeta_id = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA') AND componente = 'TRONCAL' AND vigente_desde = '2026-01-01 00:00:00'), '2026-11-28 08:00:00', 'PLENO', 3200.00, 20000.00, 16800.00),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C06'), (SELECT id FROM parada WHERE codigo = 'DEMO-P06'), (SELECT id FROM ruta WHERE codigo = 'DEMO-R06'), (SELECT id FROM tarifa WHERE tipo_tarjeta_id = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA') AND componente = 'TRONCAL' AND vigente_desde = '2026-01-01 00:00:00'), '2026-11-28 08:00:00', 'PLENO', 3200.00, 20000.00, 16800.00),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C07'), (SELECT id FROM parada WHERE codigo = 'DEMO-P07'), (SELECT id FROM ruta WHERE codigo = 'DEMO-R07'), (SELECT id FROM tarifa WHERE tipo_tarjeta_id = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA') AND componente = 'TRONCAL' AND vigente_desde = '2026-01-01 00:00:00'), '2026-11-28 08:00:00', 'PLENO', 3200.00, 20000.00, 16800.00),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C08'), (SELECT id FROM parada WHERE codigo = 'DEMO-P08'), (SELECT id FROM ruta WHERE codigo = 'DEMO-R08'), (SELECT id FROM tarifa WHERE tipo_tarjeta_id = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA') AND componente = 'TRONCAL' AND vigente_desde = '2026-01-01 00:00:00'), '2026-11-28 08:00:00', 'PLENO', 3200.00, 20000.00, 16800.00),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C09'), (SELECT id FROM parada WHERE codigo = 'DEMO-P09'), (SELECT id FROM ruta WHERE codigo = 'DEMO-R09'), (SELECT id FROM tarifa WHERE tipo_tarjeta_id = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA') AND componente = 'TRONCAL' AND vigente_desde = '2026-01-01 00:00:00'), '2026-11-28 08:00:00', 'PLENO', 3200.00, 20000.00, 16800.00),
        ((SELECT id FROM tarjeta WHERE numero = 'DEMO-C10'), (SELECT id FROM parada WHERE codigo = 'DEMO-P10'), (SELECT id FROM ruta WHERE codigo = 'DEMO-R10'), (SELECT id FROM tarifa WHERE tipo_tarjeta_id = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-PERSONALIZADA') AND componente = 'TRONCAL' AND vigente_desde = '2026-01-01 00:00:00'), '2026-11-28 08:00:00', 'PLENO', 3200.00, 20000.00, 16800.00);

    COMMIT;
END$$
DELIMITER ;
CALL sp_seed_demo_temporal();
DROP PROCEDURE IF EXISTS sp_seed_demo_temporal;

-- Conteos (se supone que la base estaba vacia antes del seed).
SELECT 'troncal' AS tabla, COUNT(*) AS registros FROM troncal
UNION ALL
SELECT 'parada' AS tabla, COUNT(*) AS registros FROM parada
UNION ALL
SELECT 'ruta' AS tabla, COUNT(*) AS registros FROM ruta
UNION ALL
SELECT 'ruta_parada' AS tabla, COUNT(*) AS registros FROM ruta_parada
UNION ALL
SELECT 'usuario' AS tabla, COUNT(*) AS registros FROM usuario
UNION ALL
SELECT 'tipo_tarjeta' AS tabla, COUNT(*) AS registros FROM tipo_tarjeta
UNION ALL
SELECT 'tarjeta' AS tabla, COUNT(*) AS registros FROM tarjeta
UNION ALL
SELECT 'punto_recarga' AS tabla, COUNT(*) AS registros FROM punto_recarga
UNION ALL
SELECT 'tarifa' AS tabla, COUNT(*) AS registros FROM tarifa
UNION ALL
SELECT 'recarga' AS tabla, COUNT(*) AS registros FROM recarga
UNION ALL
SELECT 'validacion' AS tabla, COUNT(*) AS registros FROM validacion
UNION ALL
SELECT 'validacion_historica' AS tabla, COUNT(*) AS registros FROM validacion_historica;

-- Verificar que el saldo materializado coincide con recargas menos cobros.
-- Resultado esperado: cero filas.
SELECT t.numero, t.saldo,
       COALESCE(r.total, 0) - COALESCE(v.total, 0) AS saldo_calculado
FROM tarjeta t
LEFT JOIN (SELECT tarjeta_id, SUM(monto) AS total FROM recarga GROUP BY tarjeta_id) r
    ON r.tarjeta_id = t.id
LEFT JOIN (SELECT tarjeta_id, SUM(valor_cobrado) AS total FROM validacion GROUP BY tarjeta_id) v
    ON v.tarjeta_id = t.id
WHERE t.numero LIKE 'DEMO-C%'
  AND t.saldo <> COALESCE(r.total, 0) - COALESCE(v.total, 0);
