-- SITP Recaudo | Prueba integrada. Crea UNA tarjeta TEST por ejecucion exitosa.
-- Las llamadas exitosas permanecen como evidencia; las operaciones rechazadas no persisten.
USE sitp_recaudo;
DROP PROCEDURE IF EXISTS sp_test_negocio_temporal;
DELIMITER $$
CREATE PROCEDURE sp_test_negocio_temporal()
BEGIN
    DECLARE v_numero VARCHAR(64);
    DECLARE v_tarjeta BIGINT UNSIGNED;
    DECLARE v_tipo BIGINT UNSIGNED;
    DECLARE v_punto BIGINT UNSIGNED;
    DECLARE v_parada BIGINT UNSIGNED;
    DECLARE v_ruta BIGINT UNSIGNED;
    DECLARE v_rechazada BOOLEAN DEFAULT FALSE;
    DECLARE v_error VARCHAR(128);
    SET v_numero = CONCAT('TEST-', UUID());
    SET v_tipo = (SELECT id FROM tipo_tarjeta WHERE codigo = 'DEMO-BASICA');
    SET v_punto = (SELECT id FROM punto_recarga WHERE codigo = 'DEMO-PR01');
    SET v_parada = (SELECT id FROM parada WHERE codigo = 'DEMO-P01');
    SET v_ruta = (SELECT id FROM ruta WHERE codigo = 'DEMO-R01');
    IF v_tipo IS NULL OR v_punto IS NULL OR v_parada IS NULL OR v_ruta IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Faltan datos DEMO para la prueba';
    END IF;
    CALL sp_registrar_tarjeta(v_numero, v_tipo, NULL);
    SET v_tarjeta = (SELECT id FROM tarjeta WHERE numero = v_numero);
    CALL sp_registrar_recarga(v_tarjeta, v_punto, 4000);
    CALL sp_registrar_validacion(v_tarjeta, v_parada, v_ruta);
    CALL sp_registrar_validacion(v_tarjeta, v_parada, v_ruta);
    -- Tercer viaje: vuelve a pleno, 800 no alcanzan para 3200.
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_error = MESSAGE_TEXT;
            SET v_rechazada = (v_error = 'Saldo insuficiente');
        END;
        CALL sp_registrar_validacion(v_tarjeta, v_parada, v_ruta);
    END;
    IF NOT v_rechazada THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'FAIL: no se rechazo por saldo insuficiente';
    END IF;
    SET v_rechazada = FALSE;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLSTATE '45000'
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_error = MESSAGE_TEXT;
            SET v_rechazada = (v_error = 'Monto de recarga invalido');
        END;
        CALL sp_registrar_recarga(v_tarjeta, v_punto, -100);
    END;
    IF NOT v_rechazada OR (SELECT saldo FROM tarjeta WHERE id = v_tarjeta) <> 800
       OR (SELECT COUNT(*) FROM recarga WHERE tarjeta_id = v_tarjeta) <> 1
       OR (SELECT COUNT(*) FROM validacion WHERE tarjeta_id = v_tarjeta) <> 2
       OR (SELECT COUNT(*) FROM validacion WHERE tarjeta_id = v_tarjeta AND tipo_cobro = 'TRANSBORDO' AND valor_cobrado = 0) <> 1 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'FAIL: saldo, movimientos o rollback incorrectos';
    END IF;
    SELECT 'PASS' AS resultado, v_numero AS tarjeta, 800.00 AS saldo_esperado,
           (SELECT saldo FROM tarjeta WHERE id = v_tarjeta) AS saldo_real,
           'Recarga, pleno, transbordo, saldo insuficiente y monto invalido' AS pruebas;
END$$
DELIMITER ;
CALL sp_test_negocio_temporal();
DROP PROCEDURE IF EXISTS sp_test_negocio_temporal;
SELECT ROUTINE_NAME, ROUTINE_TYPE FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = DATABASE() ORDER BY ROUTINE_TYPE, ROUTINE_NAME;
SHOW TRIGGERS;
