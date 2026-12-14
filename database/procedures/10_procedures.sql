-- SITP Recaudo | API transaccional de MySQL.
-- Invocar CALL sin una transaccion externa activa: cada procedimiento es dueno de su transaccion.
-- Fecha de las operaciones DEMO: hora local de Bogota (UTC-05:00).
USE sitp_recaudo;
DROP PROCEDURE IF EXISTS sp_registrar_tarjeta;
DROP PROCEDURE IF EXISTS sp_registrar_recarga;
DROP PROCEDURE IF EXISTS sp_registrar_validacion;
DELIMITER $$
-- PROCEDIMIENTO sp_registrar_tarjeta: crea una tarjeta nueva, activa y con saldo 0.
-- Recibe: numero, id del tipo de tarjeta e id del usuario (NULL si es basica).
-- Devuelve: la tarjeta creada.
-- Ejemplo: CALL sp_registrar_tarjeta('TARJETA-01', 1, NULL);
CREATE PROCEDURE sp_registrar_tarjeta(IN p_numero VARCHAR(64), IN p_tipo_id BIGINT UNSIGNED,
                                     IN p_usuario_id BIGINT UNSIGNED)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_requiere BOOLEAN DEFAULT NULL;
    DECLARE v_id BIGINT UNSIGNED;
    -- Si ocurre cualquier error, deshace todo (ROLLBACK) y devuelve el mensaje (RESIGNAL).
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    -- El numero no puede estar vacio.
    IF p_numero IS NULL OR CHAR_LENGTH(TRIM(p_numero)) = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Numero de tarjeta obligatorio';
    END IF;
    -- El tipo de tarjeta debe existir.
    SET v_requiere = (SELECT requiere_usuario FROM tipo_tarjeta WHERE id = p_tipo_id);
    IF v_requiere IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tipo de tarjeta inexistente';
    END IF;
    -- Una tarjeta personalizada necesita titular.
    IF v_requiere = TRUE AND p_usuario_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tarjeta personalizada requiere usuario';
    END IF;
    -- Guarda la tarjeta.
    INSERT INTO tarjeta(numero, tipo_tarjeta_id, usuario_id, saldo, estado, creada_en)
    VALUES (TRIM(p_numero), p_tipo_id, p_usuario_id, 0, 'ACTIVA', UTC_TIMESTAMP() - INTERVAL 5 HOUR);
    SET v_id = LAST_INSERT_ID();
    -- Confirma los cambios y muestra la tarjeta creada.
    COMMIT;
    SELECT id, numero, tipo_tarjeta_id, usuario_id, saldo, estado FROM tarjeta WHERE id = v_id;
END$$
-- PROCEDIMIENTO sp_registrar_recarga: registra una recarga.
-- Recibe: id de la tarjeta, id del punto de recarga y monto.
-- Devuelve: la recarga guardada. El saldo lo sube el trigger trg_recarga_bi.
-- Ejemplo: CALL sp_registrar_recarga(1, 1, 5000);
CREATE PROCEDURE sp_registrar_recarga(IN p_tarjeta_id BIGINT UNSIGNED,
                                      IN p_punto_id BIGINT UNSIGNED, IN p_monto DECIMAL(12,2))
SQL SECURITY DEFINER
BEGIN
    DECLARE v_id BIGINT UNSIGNED;
    -- Si ocurre cualquier error, deshace todo (ROLLBACK) y devuelve el mensaje (RESIGNAL).
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
    START TRANSACTION;
    -- Al insertar se activa trg_recarga_bi, que valida los datos y actualiza el saldo.
    INSERT INTO recarga(tarjeta_id, punto_recarga_id, monto, fecha)
    VALUES (p_tarjeta_id, p_punto_id, p_monto, UTC_TIMESTAMP() - INTERVAL 5 HOUR);
    SET v_id = LAST_INSERT_ID();
    -- Confirma la recarga y el saldo nuevo al mismo tiempo.
    COMMIT;
    SELECT id, tarjeta_id, punto_recarga_id, monto, fecha FROM recarga WHERE id = v_id;
END$$
-- PROCEDIMIENTO sp_registrar_validacion: registra un viaje y cobra el pasaje.
-- Recibe: id de la tarjeta, id de la parada e id de la ruta (puede ser NULL).
-- Devuelve: el viaje con el tipo de cobro, el valor y los saldos.
-- Ejemplo: CALL sp_registrar_validacion(1, 1, 1);
CREATE PROCEDURE sp_registrar_validacion(IN p_tarjeta_id BIGINT UNSIGNED,
                                         IN p_parada_id BIGINT UNSIGNED, IN p_ruta_id BIGINT UNSIGNED)
SQL SECURITY DEFINER
BEGIN
    DECLARE v_id BIGINT UNSIGNED;
    -- Si ocurre cualquier error (por ejemplo, saldo insuficiente), deshace todo
    -- (ROLLBACK) y devuelve el mensaje (RESIGNAL).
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
    -- Confirma el viaje y el descuento al mismo tiempo.
    COMMIT;
    SELECT id, tarjeta_id, parada_id, ruta_id, tarifa_id, fecha,
           tipo_cobro, valor_cobrado, saldo_previo, saldo_posterior
    FROM validacion WHERE id = v_id;
END$$
DELIMITER ;
