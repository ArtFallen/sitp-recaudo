-- SITP Recaudo | API transaccional de MySQL.
-- Invocar CALL sin una transaccion externa activa: cada procedimiento es dueno de su transaccion.
-- Fecha de las operaciones DEMO: hora local de Bogota (UTC-05:00).
USE sitp_recaudo;
DROP PROCEDURE IF EXISTS sp_registrar_tarjeta;
DROP PROCEDURE IF EXISTS sp_registrar_recarga;
DROP PROCEDURE IF EXISTS sp_registrar_validacion;
DELIMITER $$
CREATE PROCEDURE sp_registrar_tarjeta(IN p_numero VARCHAR(64), IN p_tipo_id BIGINT UNSIGNED,
                                     IN p_usuario_id BIGINT UNSIGNED)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_requiere BOOLEAN DEFAULT NULL;
    DECLARE v_id BIGINT UNSIGNED;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    IF p_numero IS NULL OR CHAR_LENGTH(TRIM(p_numero)) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Numero de tarjeta obligatorio';
    END IF;
    SET v_requiere = (SELECT requiere_usuario FROM tipo_tarjeta WHERE id = p_tipo_id);
    IF v_requiere IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de tarjeta inexistente';
    END IF;
    IF v_requiere = TRUE AND p_usuario_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tarjeta personalizada requiere usuario';
    END IF;
    INSERT INTO tarjeta(numero, tipo_tarjeta_id, usuario_id, saldo, estado, creada_en)
    VALUES (TRIM(p_numero), p_tipo_id, p_usuario_id, 0, 'ACTIVA', UTC_TIMESTAMP() - INTERVAL 5 HOUR);
    SET v_id = LAST_INSERT_ID();
    COMMIT;
    SELECT id, numero, tipo_tarjeta_id, usuario_id, saldo, estado FROM tarjeta WHERE id = v_id;
END$$
CREATE PROCEDURE sp_registrar_recarga(IN p_tarjeta_id BIGINT UNSIGNED,
                                      IN p_punto_id BIGINT UNSIGNED, IN p_monto DECIMAL(12,2))
SQL SECURITY DEFINER
BEGIN
    DECLARE v_id BIGINT UNSIGNED;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    START TRANSACTION;
    INSERT INTO recarga(tarjeta_id, punto_recarga_id, monto, fecha)
    VALUES (p_tarjeta_id, p_punto_id, p_monto, UTC_TIMESTAMP() - INTERVAL 5 HOUR);
    SET v_id = LAST_INSERT_ID();
    COMMIT;
    SELECT id, tarjeta_id, punto_recarga_id, monto, fecha FROM recarga WHERE id = v_id;
END$$
CREATE PROCEDURE sp_registrar_validacion(IN p_tarjeta_id BIGINT UNSIGNED,
                                         IN p_parada_id BIGINT UNSIGNED, IN p_ruta_id BIGINT UNSIGNED)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_id BIGINT UNSIGNED;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    START TRANSACTION;
    -- Los campos contables provisionales son sustituidos por trg_validacion_bi
    -- antes de comprobar las claves foraneas y restricciones de la fila.
    INSERT INTO validacion(tarjeta_id, parada_id, ruta_id, tarifa_id, fecha,
                           tipo_cobro, valor_cobrado, saldo_previo, saldo_posterior)
    VALUES (p_tarjeta_id, p_parada_id, p_ruta_id, 0, UTC_TIMESTAMP() - INTERVAL 5 HOUR,
            'PLENO', 0, 0, 0);
    SET v_id = LAST_INSERT_ID();
    COMMIT;
    SELECT id, tarjeta_id, parada_id, ruta_id, tarifa_id, fecha,
           tipo_cobro, valor_cobrado, saldo_previo, saldo_posterior
    FROM validacion WHERE id = v_id;
END$$
DELIMITER ;
