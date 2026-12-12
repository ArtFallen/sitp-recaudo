USE sitp_recaudo;

DELIMITER $$
CREATE PROCEDURE verificar_mejoras()
BEGIN
    DECLARE v_archivo VARCHAR(255) DEFAULT CONCAT('test-', UUID());
    DECLARE v_troncal VARCHAR(150) DEFAULT CONCAT('test-', UUID());
    DECLARE v_troncal_id BIGINT UNSIGNED;
    DECLARE v_parada_id BIGINT UNSIGNED;
    DECLARE v_sin_conciliar BIGINT DEFAULT 0;
    DECLARE v_montos BIGINT DEFAULT 0;
    DECLARE v_recaudo DECIMAL(20,2) DEFAULT 0;

    SELECT COALESCE(SUM(total_validaciones), 0), COALESCE(SUM(montos_disponibles), 0),
           COALESCE(SUM(recaudo_total_cop), 0)
    INTO v_sin_conciliar, v_montos, v_recaudo
    FROM vw_recaudo_por_troncal WHERE troncal = 'Sin conciliar';
    INSERT INTO troncal (codigo, nombre) VALUES (LEFT(v_troncal, 30), v_troncal);
    SET v_troncal_id = LAST_INSERT_ID();
    INSERT INTO parada (codigo, nombre, tipo, troncal_id)
        VALUES (v_troncal, 'Parada de prueba', 'ESTACION', v_troncal_id);
    SET v_parada_id = LAST_INSERT_ID();
    INSERT INTO validacion_historica
        (archivo_origen, fila_origen, fecha, parada_id, parada_origen, valor_cobrado)
    VALUES
        (v_archivo, 1, '2026-11-28 07:00:00', v_parada_id, 'nombre distinto', 3200),
        (v_archivo, 2, '2026-11-28 07:01:00', NULL, 'sin conciliar', NULL),
        (v_archivo, 3, '2026-11-28 07:02:00', NULL, 'sin conciliar', 1000);
    IF NOT EXISTS (
        SELECT 1 FROM vw_recaudo_por_troncal
        WHERE troncal = v_troncal AND total_validaciones = 1
          AND montos_disponibles = 1 AND recaudo_total_cop = 3200
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Fallo la parada conciliada por ID';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM vw_recaudo_por_troncal
        WHERE troncal = 'Sin conciliar' AND total_validaciones = v_sin_conciliar + 2
          AND montos_disponibles = v_montos + 1 AND recaudo_total_cop = v_recaudo + 1000
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Fallo el grupo sin conciliar';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM vw_resumen_recargas_usuario
        WHERE numero_tarjeta = 'DEMO-C01' AND cantidad_recargas = 1
          AND total_recargado = 20000 AND saldo_actual = 16800
    ) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Fallo el resumen de recargas';
    END IF;
END$$
DELIMITER ;
START TRANSACTION;
CALL verificar_mejoras();
ROLLBACK;
DROP PROCEDURE verificar_mejoras;
SELECT 'PASS: vistas de analitica' AS resultado;
