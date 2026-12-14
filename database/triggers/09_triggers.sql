-- SITP Recaudo | Triggers. Instalar despues del seed y las funciones.
USE sitp_recaudo;
DROP TRIGGER IF EXISTS trg_recarga_bi;
DROP TRIGGER IF EXISTS trg_validacion_bi;
DELIMITER $$
-- TRIGGER trg_recarga_bi: se ejecuta solo, ANTES de insertar una recarga.
-- Revisa que la recarga sea valida y le suma el monto al saldo de la tarjeta.
-- Si algo no cumple, lanza un error y la recarga no se guarda.
CREATE TRIGGER trg_recarga_bi BEFORE INSERT ON recarga
FOR EACH ROW
BEGIN
    DECLARE v_estado VARCHAR(12) DEFAULT NULL;
    DECLARE v_saldo DECIMAL(14,2);
    -- La misma fila de tarjeta serializa recargas y validaciones.
    SELECT estado, saldo INTO v_estado, v_saldo
    FROM tarjeta WHERE id = NEW.tarjeta_id FOR UPDATE;
    -- La tarjeta debe existir y estar activa.
    IF v_estado IS NULL OR v_estado <> 'ACTIVA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tarjeta inexistente o no activa';
    END IF;
    -- El monto debe ser mayor que cero.
    IF NEW.monto IS NULL OR NEW.monto <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Monto de recarga invalido';
    END IF;
    -- El punto de recarga debe existir y estar activo.
    IF NOT EXISTS (SELECT 1 FROM punto_recarga WHERE id = NEW.punto_recarga_id AND activo = TRUE) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Punto de recarga inexistente o inactivo';
    END IF;
    -- Todo esta bien: se suma el monto al saldo.
    UPDATE tarjeta SET saldo = v_saldo + NEW.monto WHERE id = NEW.tarjeta_id;
END$$
-- TRIGGER trg_validacion_bi: se ejecuta solo, ANTES de insertar un viaje.
-- Revisa la tarjeta, la parada y la ruta, busca la tarifa, calcula el cobro
-- y descuenta el saldo. Si algo no cumple, lanza un error y el viaje no se guarda.
CREATE TRIGGER trg_validacion_bi BEFORE INSERT ON validacion
FOR EACH ROW
BEGIN
    DECLARE v_estado VARCHAR(12) DEFAULT NULL;
    DECLARE v_tipo_id BIGINT UNSIGNED;
    DECLARE v_saldo DECIMAL(14,2);
    DECLARE v_parada_tipo VARCHAR(12) DEFAULT NULL;
    DECLARE v_componente VARCHAR(12) DEFAULT NULL;
    DECLARE v_tarifa_id BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_pleno DECIMAL(12,2);
    DECLARE v_transbordo DECIMAL(12,2);
    DECLARE v_ventana INT;
    DECLARE v_anterior_id BIGINT UNSIGNED DEFAULT NULL;
    DECLARE v_anterior_fecha DATETIME DEFAULT NULL;
    DECLARE v_anterior_tipo VARCHAR(12) DEFAULT NULL;
    DECLARE v_tipo VARCHAR(12);
    DECLARE v_cobro DECIMAL(12,2);

    -- 1. Lee la tarjeta y bloquea su fila para que otra operacion no use el mismo saldo a la vez.
    SELECT estado, tipo_tarjeta_id, saldo INTO v_estado, v_tipo_id, v_saldo
    FROM tarjeta WHERE id = NEW.tarjeta_id FOR UPDATE;
    -- La tarjeta debe existir y estar activa.
    IF v_estado IS NULL OR v_estado <> 'ACTIVA' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tarjeta inexistente o no activa';
    END IF;
    -- 2. La parada debe existir y estar activa.
    SET v_parada_tipo = (SELECT tipo FROM parada WHERE id = NEW.parada_id AND activa = TRUE);
    IF v_parada_tipo IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Parada inexistente o inactiva';
    END IF;
    -- 3. Si se indico una ruta, debe estar activa y pasar por esa parada.
    -- Si no se indico, el componente se deduce del tipo de parada.
    IF NEW.ruta_id IS NOT NULL THEN
        SET v_componente = (SELECT componente FROM ruta WHERE id = NEW.ruta_id AND activa = TRUE);
        IF v_componente IS NULL OR NOT EXISTS (
            SELECT 1 FROM ruta_parada WHERE ruta_id = NEW.ruta_id AND parada_id = NEW.parada_id
        ) THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Ruta inactiva o no pasa por la parada';
        END IF;
    ELSE
        SET v_componente = CASE v_parada_tipo WHEN 'PARADERO' THEN 'ZONAL'
                             WHEN 'CABLE' THEN 'CABLE' ELSE 'TRONCAL' END;
    END IF;
    -- Intervalos de vigencia [desde, hasta). Si hay traslape, gana el inicio mas reciente.
    -- 4. Busca la tarifa vigente para ese tipo de tarjeta y componente.
    SET v_tarifa_id = (SELECT id FROM tarifa
        WHERE tipo_tarjeta_id = v_tipo_id AND componente = v_componente
          AND vigente_desde <= NEW.fecha AND (vigente_hasta IS NULL OR NEW.fecha < vigente_hasta)
        ORDER BY vigente_desde DESC LIMIT 1);
    IF v_tarifa_id IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'No existe tarifa vigente';
    END IF;
    SELECT valor_pleno, valor_transbordo, ventana_transbordo_min
      INTO v_pleno, v_transbordo, v_ventana FROM tarifa WHERE id = v_tarifa_id;

    -- 5. Busca el ultimo viaje de la tarjeta, para saber si puede ser transbordo.
    SET v_anterior_id = (SELECT id FROM validacion WHERE tarjeta_id = NEW.tarjeta_id
                         ORDER BY fecha DESC, id DESC LIMIT 1);
    IF v_anterior_id IS NOT NULL THEN
        SELECT fecha, tipo_cobro INTO v_anterior_fecha, v_anterior_tipo
        FROM validacion WHERE id = v_anterior_id;
        IF NEW.fecha < v_anterior_fecha THEN
            SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Validacion anterior a la ultima registrada';
        END IF;
    END IF;
    -- 6. Las dos funciones deciden el tipo de cobro y el valor.
    SET v_tipo = fn_tipo_cobro(v_anterior_fecha, v_anterior_tipo, NEW.fecha, v_ventana);
    SET v_cobro = fn_valor_cobro(v_pleno, v_transbordo, v_tipo);
    -- 7. Si el saldo no alcanza, se rechaza el viaje.
    IF v_saldo < v_cobro THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Saldo insuficiente';
    END IF;
    -- 8. Completa la fila del viaje con la tarifa, el cobro y los saldos calculados.
    SET NEW.tarifa_id = v_tarifa_id;
    SET NEW.tipo_cobro = v_tipo;
    SET NEW.valor_cobrado = v_cobro;
    SET NEW.saldo_previo = v_saldo;
    SET NEW.saldo_posterior = v_saldo - v_cobro;
    -- 9. Descuenta el valor del saldo de la tarjeta.
    UPDATE tarjeta SET saldo = NEW.saldo_posterior WHERE id = NEW.tarjeta_id;
END$$
DELIMITER ;
