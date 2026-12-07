-- SITP Recaudo | Funciones puras para el modelo de tarifa DEMO.
USE sitp_recaudo;
DROP FUNCTION IF EXISTS fn_tipo_cobro;
DROP FUNCTION IF EXISTS fn_valor_cobro;
DELIMITER $$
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
    RETURN 'PLENO';
END$$
CREATE FUNCTION fn_valor_cobro(
    p_pleno DECIMAL(12,2), p_transbordo DECIMAL(12,2), p_tipo VARCHAR(12)
) RETURNS DECIMAL(12,2)
DETERMINISTIC NO SQL
BEGIN
    IF p_pleno IS NULL OR p_transbordo IS NULL OR p_tipo IS NULL
       OR p_pleno < 0 OR p_transbordo < 0 OR p_transbordo > p_pleno
       OR p_tipo NOT IN ('PLENO','TRANSBORDO') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tarifa o tipo de cobro invalido';
    END IF;
    RETURN IF(p_tipo = 'TRANSBORDO', p_transbordo, p_pleno);
END$$
DELIMITER ;
