-- SITP Recaudo | Funciones puras para el modelo de tarifa DEMO.
USE sitp_recaudo;
DROP FUNCTION IF EXISTS fn_tipo_cobro;
DROP FUNCTION IF EXISTS fn_valor_cobro;
DELIMITER $$
-- FUNCION fn_tipo_cobro: decide si un viaje se cobra PLENO o TRANSBORDO.
-- Recibe: fecha y tipo del viaje anterior, fecha del viaje nuevo y minutos de la ventana.
-- Devuelve: el texto PLENO o TRANSBORDO. No modifica datos.
-- La usa trg_validacion_bi.
CREATE FUNCTION fn_tipo_cobro(
    p_fecha_anterior DATETIME, p_tipo_anterior VARCHAR(12),
    p_fecha DATETIME, p_ventana_min INT
) RETURNS VARCHAR(12)
DETERMINISTIC NO SQL
BEGIN
    -- Regla simulada: un transbordo por cobro pleno, dentro de la ventana.
    IF p_fecha_anterior IS NOT NULL AND p_tipo_anterior = 'PLENO'
       AND p_ventana_min > 0 AND p_fecha >= p_fecha_anterior
       AND p_fecha <= DATE_ADD(p_fecha_anterior, INTERVAL p_ventana_min MINUTE) THEN
        RETURN 'TRANSBORDO';
    END IF;
    -- Primer viaje, fuera de la ventana o despues de otro transbordo: se cobra pleno.
    RETURN 'PLENO';
END$$
-- FUNCION fn_valor_cobro: dice cuanto dinero hay que descontar.
-- Recibe: valor pleno, valor de transbordo y tipo de cobro.
-- Devuelve: el valor que corresponde a ese tipo. No modifica datos.
-- La usa trg_validacion_bi.
CREATE FUNCTION fn_valor_cobro(
    p_pleno DECIMAL(12,2), p_transbordo DECIMAL(12,2), p_tipo VARCHAR(12)
) RETURNS DECIMAL(12,2)
DETERMINISTIC NO SQL
BEGIN
    -- Rechaza datos vacios, negativos, un transbordo mas caro que el pleno o un tipo que no existe.
    IF p_pleno IS NULL OR p_transbordo IS NULL OR p_tipo IS NULL
       OR p_pleno < 0 OR p_transbordo < 0 OR p_transbordo > p_pleno
       OR p_tipo NOT IN ('PLENO','TRANSBORDO') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tarifa o tipo de cobro invalido';
    END IF;
    -- Si es transbordo devuelve ese valor; si no, el pasaje pleno.
    RETURN IF(p_tipo = 'TRANSBORDO', p_transbordo, p_pleno);
END$$
DELIMITER ;
