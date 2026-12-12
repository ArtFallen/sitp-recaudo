-- SITP Recaudo | Manifiesto de contenido. Solo lectura.
-- Se ejecuta al respaldar y al restaurar; ambas salidas deben ser identicas.
-- Las tablas se descubren en information_schema: incluye las que se agreguen despues.
-- No imprime datos personales ni hashes de tarjetas.
USE sitp_recaudo;
SET SESSION group_concat_max_len = 1000000;

-- 1. Objetos de la base.
SELECT 'OBJETO' AS seccion, tipo, nombre FROM (
    SELECT TABLE_TYPE AS tipo, TABLE_NAME AS nombre
    FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE()
    UNION ALL
    SELECT ROUTINE_TYPE, ROUTINE_NAME
    FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = DATABASE()
    UNION ALL
    SELECT 'TRIGGER', TRIGGER_NAME
    FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = DATABASE()
    UNION ALL
    SELECT CONSTRAINT_TYPE, CONCAT(TABLE_NAME, '.', CONSTRAINT_NAME)
    FROM information_schema.TABLE_CONSTRAINTS WHERE TABLE_SCHEMA = DATABASE()
    UNION ALL
    SELECT DISTINCT 'INDEX', CONCAT(TABLE_NAME, '.', INDEX_NAME)
    FROM information_schema.STATISTICS WHERE TABLE_SCHEMA = DATABASE()
) objetos
ORDER BY tipo, nombre;

-- 2. Numero exacto de filas por tabla.
SELECT GROUP_CONCAT(
         CONCAT('SELECT ''FILAS'' AS seccion, ''', TABLE_NAME,
                ''' AS tabla, COUNT(*) AS filas FROM `', TABLE_NAME, '`')
         ORDER BY TABLE_NAME SEPARATOR ' UNION ALL ')
INTO @sql_filas
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE';
PREPARE consulta FROM @sql_filas;
EXECUTE consulta;
DEALLOCATE PREPARE consulta;

-- 3. Suma de verificacion del contenido: detecta cambios aunque coincidan los conteos.
SELECT CONCAT('CHECKSUM TABLE ',
         GROUP_CONCAT(CONCAT('`', TABLE_NAME, '`') ORDER BY TABLE_NAME SEPARATOR ', '))
INTO @sql_checksum
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_TYPE = 'BASE TABLE';
PREPARE consulta FROM @sql_checksum;
EXECUTE consulta;
DEALLOCATE PREPARE consulta;

-- 4. Totales financieros del simulador.
SELECT 'TOTAL' AS seccion,
       (SELECT COALESCE(SUM(saldo), 0) FROM tarjeta) AS saldo_tarjetas,
       (SELECT COALESCE(SUM(monto), 0) FROM recarga) AS total_recargado,
       (SELECT COALESCE(SUM(valor_cobrado), 0) FROM validacion) AS total_cobrado;
