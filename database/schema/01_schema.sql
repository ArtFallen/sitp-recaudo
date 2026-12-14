-- SITP Recaudo | Esquema relacional v1
-- MySQL 8.4. Ejecutar sobre sitp_recaudo con un usuario de desarrollo.
-- No elimina tablas ni registros existentes.
SET NAMES utf8mb4;
USE sitp_recaudo;

-- 1. Transporte
-- Tabla TRONCAL: corredores de TransMilenio (catalogo).
CREATE TABLE IF NOT EXISTS troncal (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(30) NOT NULL UNIQUE,
    nombre VARCHAR(150) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Tabla PARADA: estaciones, portales, paraderos y cable. Puede pertenecer a una troncal.
CREATE TABLE IF NOT EXISTS parada (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(60) NOT NULL UNIQUE,
    nombre VARCHAR(200) NOT NULL,
    tipo ENUM('ESTACION','PARADERO','PORTAL','CABLE') NOT NULL,
    troncal_id BIGINT UNSIGNED NULL,
    latitud DECIMAL(9,6) NULL,
    longitud DECIMAL(9,6) NULL,
    activa BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_parada_troncal FOREIGN KEY (troncal_id) REFERENCES troncal(id),
    CONSTRAINT ck_parada_latitud CHECK (latitud BETWEEN -90 AND 90),
    CONSTRAINT ck_parada_longitud CHECK (longitud BETWEEN -180 AND 180)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Tabla RUTA: servicios que se pueden tomar y si son troncales, zonales, duales o de cable.
CREATE TABLE IF NOT EXISTS ruta (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(60) NOT NULL UNIQUE,
    nombre VARCHAR(200) NOT NULL,
    componente ENUM('TRONCAL','ZONAL','DUAL','CABLE') NOT NULL,
    activa BOOLEAN NOT NULL DEFAULT TRUE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Tabla RUTA_PARADA: relacion de muchos a muchos (N:M) entre ruta y parada.
-- La clave combina ruta, sentido y orden, asi que tambien guarda el recorrido.
CREATE TABLE IF NOT EXISTS ruta_parada (
    ruta_id BIGINT UNSIGNED NOT NULL,
    sentido VARCHAR(40) NOT NULL DEFAULT 'IDA',
    orden INT UNSIGNED NOT NULL,
    parada_id BIGINT UNSIGNED NOT NULL,
    PRIMARY KEY (ruta_id, sentido, orden),
    CONSTRAINT fk_ruta_parada_ruta FOREIGN KEY (ruta_id) REFERENCES ruta(id),
    CONSTRAINT fk_ruta_parada_parada FOREIGN KEY (parada_id) REFERENCES parada(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2. Recaudo simulado
-- Tabla USUARIO: titulares de las tarjetas personalizadas. No se repite el documento.
CREATE TABLE IF NOT EXISTS usuario (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tipo_documento VARCHAR(12) NOT NULL,
    numero_documento VARCHAR(30) NOT NULL,
    nombres VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    correo VARCHAR(254) NULL UNIQUE,
    creado_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_usuario_documento UNIQUE (tipo_documento, numero_documento)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Tabla TIPO_TARJETA: basica o personalizada. requiere_usuario dice si necesita titular.
CREATE TABLE IF NOT EXISTS tipo_tarjeta (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(30) NOT NULL UNIQUE,
    nombre VARCHAR(100) NOT NULL,
    requiere_usuario BOOLEAN NOT NULL DEFAULT FALSE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Tabla TARJETA: numero, titular, saldo y estado. El CHECK no deja que el saldo sea negativo.
CREATE TABLE IF NOT EXISTS tarjeta (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    numero VARCHAR(64) NOT NULL UNIQUE,
    tipo_tarjeta_id BIGINT UNSIGNED NOT NULL,
    usuario_id BIGINT UNSIGNED NULL,
    saldo DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    estado ENUM('ACTIVA','BLOQUEADA','INACTIVA') NOT NULL DEFAULT 'ACTIVA',
    creada_en DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_tarjeta_tipo FOREIGN KEY (tipo_tarjeta_id) REFERENCES tipo_tarjeta(id),
    CONSTRAINT fk_tarjeta_usuario FOREIGN KEY (usuario_id) REFERENCES usuario(id),
    CONSTRAINT ck_tarjeta_saldo CHECK (saldo >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Tabla PUNTO_RECARGA: lugares donde se puede recargar.
CREATE TABLE IF NOT EXISTS punto_recarga (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    codigo VARCHAR(60) NOT NULL UNIQUE,
    nombre VARCHAR(150) NOT NULL,
    direccion VARCHAR(200) NULL,
    parada_id BIGINT UNSIGNED NULL,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_punto_recarga_parada FOREIGN KEY (parada_id) REFERENCES parada(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Tabla TARIFA: valor pleno, valor de transbordo, minutos de la ventana y fechas de vigencia.
CREATE TABLE IF NOT EXISTS tarifa (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tipo_tarjeta_id BIGINT UNSIGNED NOT NULL,
    componente ENUM('TRONCAL','ZONAL','DUAL','CABLE') NOT NULL,
    valor_pleno DECIMAL(12,2) NOT NULL,
    valor_transbordo DECIMAL(12,2) NOT NULL,
    ventana_transbordo_min SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    vigente_desde DATETIME NOT NULL,
    vigente_hasta DATETIME NULL,
    CONSTRAINT fk_tarifa_tipo FOREIGN KEY (tipo_tarjeta_id) REFERENCES tipo_tarjeta(id),
    CONSTRAINT uq_tarifa_inicio UNIQUE (tipo_tarjeta_id, componente, vigente_desde),
    CONSTRAINT ck_tarifa_plena CHECK (valor_pleno >= 0),
    CONSTRAINT ck_tarifa_transbordo CHECK (valor_transbordo BETWEEN 0 AND valor_pleno),
    CONSTRAINT ck_tarifa_vigencia CHECK (vigente_hasta IS NULL OR vigente_hasta > vigente_desde)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Tabla RECARGA: una fila por cada recarga. El saldo lo sube el trigger trg_recarga_bi.
CREATE TABLE IF NOT EXISTS recarga (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tarjeta_id BIGINT UNSIGNED NOT NULL,
    punto_recarga_id BIGINT UNSIGNED NOT NULL,
    monto DECIMAL(12,2) NOT NULL,
    fecha DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_recarga_tarjeta FOREIGN KEY (tarjeta_id) REFERENCES tarjeta(id),
    CONSTRAINT fk_recarga_punto FOREIGN KEY (punto_recarga_id) REFERENCES punto_recarga(id),
    CONSTRAINT ck_recarga_monto CHECK (monto > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Tabla VALIDACION: una fila por cada viaje simulado, con lo que se cobro
-- y el saldo antes y despues. Esos valores los calcula el trigger trg_validacion_bi.
CREATE TABLE IF NOT EXISTS validacion (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    tarjeta_id BIGINT UNSIGNED NOT NULL,
    parada_id BIGINT UNSIGNED NOT NULL,
    ruta_id BIGINT UNSIGNED NULL,
    tarifa_id BIGINT UNSIGNED NOT NULL,
    fecha DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipo_cobro ENUM('PLENO','TRANSBORDO') NOT NULL,
    valor_cobrado DECIMAL(12,2) NOT NULL,
    saldo_previo DECIMAL(14,2) NOT NULL,
    saldo_posterior DECIMAL(14,2) NOT NULL,
    CONSTRAINT fk_validacion_tarjeta FOREIGN KEY (tarjeta_id) REFERENCES tarjeta(id),
    CONSTRAINT fk_validacion_parada FOREIGN KEY (parada_id) REFERENCES parada(id),
    CONSTRAINT fk_validacion_ruta FOREIGN KEY (ruta_id) REFERENCES ruta(id),
    CONSTRAINT fk_validacion_tarifa FOREIGN KEY (tarifa_id) REFERENCES tarifa(id),
    CONSTRAINT ck_validacion_valor CHECK (valor_cobrado >= 0),
    CONSTRAINT ck_validacion_saldos CHECK (
        saldo_previo >= 0 AND saldo_posterior >= 0
        AND saldo_posterior = saldo_previo - valor_cobrado
    )
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 3. Validaciones historicas: sin FK a tarjetas simuladas ni efecto en sus saldos.
-- Campos de origen conservados para reconciliar con el catalogo de transporte.
-- Tabla VALIDACION_HISTORICA: validaciones reales importadas del archivo de TransMilenio.
CREATE TABLE IF NOT EXISTS validacion_historica (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    archivo_origen VARCHAR(255) NOT NULL,
    fila_origen BIGINT UNSIGNED NOT NULL,
    tarjeta_hash CHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL,
    fecha DATETIME NOT NULL,
    parada_origen VARCHAR(255) NULL,
    parada_id BIGINT UNSIGNED NULL,
    ruta_origen VARCHAR(100) NULL,
    tipo_tarifa_origen VARCHAR(100) NULL,
    saldo_previo DECIMAL(14,2) NULL,
    saldo_posterior DECIMAL(14,2) NULL,
    valor_cobrado DECIMAL(12,2) NULL,
    CONSTRAINT uq_historica_origen UNIQUE (archivo_origen, fila_origen),
    CONSTRAINT fk_historica_parada FOREIGN KEY (parada_id) REFERENCES parada(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
