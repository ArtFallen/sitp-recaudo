-- SITP Recaudo | Importacion de validaciones troncales
-- Fuente: validacionTroncal20261128.zip / 20261128.csv
-- Ejecutar con un administrador MySQL que tenga FILE.
-- El archivo debe estar en el directorio secure_file_priv.
-- No modifica las tarjetas, recargas o validaciones simuladas.
-- La restriccion unica de archivo y fila impide duplicar la carga.

USE sitp_recaudo;
SET @fila_origen := 0;

LOAD DATA INFILE '/var/lib/mysql-files/20261128.csv'
INTO TABLE validacion_historica
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
    @acceso, @grupo_dia, @dispositivo, @emisor,
    @estacion, @fase, @fecha_clearing, @fecha_transaccion,
    @hora_pico, @vehiculo, @linea, @perfil,
    @numero_tarjeta, @operador, @ruta, @saldo_posterior,
    @saldo_previo, @sistema, @tipo_tarifa, @tipo_tarjeta,
    @tipo_vehiculo, @valor
)
SET
    archivo_origen = '20261128.csv',
    fila_origen = (@fila_origen := @fila_origen + 1),
    tarjeta_hash = NULLIF(@numero_tarjeta, ''),
    fecha = @fecha_transaccion,
    parada_origen = NULLIF(@estacion, ''),
    parada_id = NULL,
    ruta_origen = NULLIF(@ruta, ''),
    tipo_tarifa_origen = NULLIF(@tipo_tarifa, ''),
    saldo_previo = NULLIF(@saldo_previo, ''),
    saldo_posterior = NULLIF(@saldo_posterior, ''),
    valor_cobrado = NULLIF(@valor, '');

SHOW WARNINGS LIMIT 10;

-- Comprobar cantidad, trazabilidad y periodo real del archivo.
SELECT COUNT(*) AS registros,
       MIN(fila_origen) AS primera_fila,
       MAX(fila_origen) AS ultima_fila,
       COUNT(DISTINCT tarjeta_hash) AS tarjetas_distintas,
       MIN(fecha) AS primera_validacion,
       MAX(fecha) AS ultima_validacion
FROM validacion_historica
WHERE archivo_origen = '20261128.csv';

-- Comprobar que las operaciones simuladas se mantienen intactas.
SELECT 'tarjeta' AS tabla, COUNT(*) AS registros FROM tarjeta
UNION ALL SELECT 'recarga', COUNT(*) FROM recarga
UNION ALL SELECT 'validacion', COUNT(*) FROM validacion;
