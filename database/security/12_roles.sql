-- SITP Recaudo | Roles y permisos MySQL 8.4
-- Ejecutar como root. Los usuarios nuevos reciben claves aleatorias.
-- Guardar esas claves localmente; no publicar la salida de CREATE USER.
USE sitp_recaudo;
SET NAMES utf8mb4;

-- Las vistas se crearon originalmente como sitp_app. El administrador
-- pasa a ser su definidor para que los lectores no necesiten acceso a las bases.
CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_saldo_tarjeta AS
SELECT t.id AS tarjeta_id, t.numero, tt.codigo AS tipo_tarjeta,
       t.usuario_id, t.saldo, t.estado
FROM tarjeta t JOIN tipo_tarjeta tt ON tt.id = t.tipo_tarjeta_id;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_movimientos_tarjeta AS
SELECT r.id AS movimiento_id, r.tarjeta_id, r.fecha,
       'RECARGA' AS tipo_movimiento, r.monto AS monto_neto
FROM recarga r
UNION ALL
SELECT v.id, v.tarjeta_id, v.fecha, 'VALIDACION', -v.valor_cobrado
FROM validacion v;

CREATE OR REPLACE SQL SECURITY DEFINER VIEW vw_demanda_diaria_parada AS
SELECT DATE(fecha) AS dia, parada_origen, COUNT(*) AS validaciones,
       COUNT(valor_cobrado) AS montos_disponibles, SUM(valor_cobrado) AS recaudo_cop
FROM validacion_historica GROUP BY DATE(fecha), parada_origen;

-- ROLES: gestor (usuarios), operador (tarjetas y recargas) y analista (demanda).
-- Cada uno recibe solo los permisos que necesita.
CREATE ROLE IF NOT EXISTS 'rol_gestor'@'%', 'rol_operador'@'%', 'rol_analista'@'%';

-- Gestor: CRUD de titulares; lectura de catalogos de transporte.
GRANT SELECT, INSERT, UPDATE, DELETE ON sitp_recaudo.usuario TO 'rol_gestor'@'%';
GRANT SELECT ON sitp_recaudo.troncal TO 'rol_gestor'@'%';
GRANT SELECT ON sitp_recaudo.parada TO 'rol_gestor'@'%';
GRANT SELECT ON sitp_recaudo.ruta TO 'rol_gestor'@'%';
GRANT SELECT ON sitp_recaudo.ruta_parada TO 'rol_gestor'@'%';
GRANT SELECT ON sitp_recaudo.tipo_tarjeta TO 'rol_gestor'@'%';

-- Operador: lectura operativa y operaciones exclusivamente mediante CALL.
GRANT SELECT ON sitp_recaudo.tarjeta TO 'rol_operador'@'%';
GRANT SELECT ON sitp_recaudo.tipo_tarjeta TO 'rol_operador'@'%';
GRANT SELECT ON sitp_recaudo.punto_recarga TO 'rol_operador'@'%';
GRANT SELECT ON sitp_recaudo.tarifa TO 'rol_operador'@'%';
GRANT SELECT ON sitp_recaudo.parada TO 'rol_operador'@'%';
GRANT SELECT ON sitp_recaudo.ruta TO 'rol_operador'@'%';
GRANT SELECT ON sitp_recaudo.ruta_parada TO 'rol_operador'@'%';
GRANT SELECT ON sitp_recaudo.recarga TO 'rol_operador'@'%';
GRANT SELECT ON sitp_recaudo.validacion TO 'rol_operador'@'%';
GRANT SELECT ON sitp_recaudo.vw_saldo_tarjeta TO 'rol_operador'@'%';
GRANT SELECT ON sitp_recaudo.vw_movimientos_tarjeta TO 'rol_operador'@'%';
GRANT EXECUTE ON PROCEDURE sitp_recaudo.sp_registrar_tarjeta TO 'rol_operador'@'%';
GRANT EXECUTE ON PROCEDURE sitp_recaudo.sp_registrar_recarga TO 'rol_operador'@'%';
GRANT EXECUTE ON PROCEDURE sitp_recaudo.sp_registrar_validacion TO 'rol_operador'@'%';
GRANT EXECUTE ON FUNCTION sitp_recaudo.fn_tipo_cobro TO 'rol_operador'@'%';
GRANT EXECUTE ON FUNCTION sitp_recaudo.fn_valor_cobro TO 'rol_operador'@'%';

-- Analista: vista agregada, sin acceso a identificadores historicos de tarjetas.
GRANT SELECT ON sitp_recaudo.vw_demanda_diaria_parada TO 'rol_analista'@'%';
GRANT SELECT ON sitp_recaudo.troncal TO 'rol_analista'@'%';
GRANT SELECT ON sitp_recaudo.parada TO 'rol_analista'@'%';
GRANT SELECT ON sitp_recaudo.ruta TO 'rol_analista'@'%';
GRANT SELECT ON sitp_recaudo.ruta_parada TO 'rol_analista'@'%';

-- Cuentas independientes para demostrar la separacion de funciones.
CREATE USER IF NOT EXISTS 'sitp_gestor'@'%' IDENTIFIED BY RANDOM PASSWORD;
CREATE USER IF NOT EXISTS 'sitp_operador'@'%' IDENTIFIED BY RANDOM PASSWORD;
CREATE USER IF NOT EXISTS 'sitp_analista'@'%' IDENTIFIED BY RANDOM PASSWORD;
-- Asigna a cada usuario su rol.
GRANT 'rol_gestor'@'%' TO 'sitp_gestor'@'%';
GRANT 'rol_operador'@'%' TO 'sitp_operador'@'%';
GRANT 'rol_analista'@'%' TO 'sitp_analista'@'%';
-- Activa el rol apenas el usuario inicia sesion.
SET DEFAULT ROLE 'rol_gestor'@'%' TO 'sitp_gestor'@'%';
SET DEFAULT ROLE 'rol_operador'@'%' TO 'sitp_operador'@'%';
SET DEFAULT ROLE 'rol_analista'@'%' TO 'sitp_analista'@'%';

-- La API integra los tres modulos; no necesita DDL ni escritura directa de saldos.
GRANT 'rol_gestor'@'%', 'rol_operador'@'%', 'rol_analista'@'%' TO 'sitp_app'@'%';
SET DEFAULT ROLE 'rol_gestor'@'%', 'rol_operador'@'%', 'rol_analista'@'%' TO 'sitp_app'@'%';
REVOKE ALL PRIVILEGES, GRANT OPTION FROM 'sitp_app'@'%';

-- Verificacion sin contrasenas.
SELECT USER, HOST, DEFAULT_ROLE_USER, DEFAULT_ROLE_HOST
FROM mysql.default_roles WHERE USER IN ('sitp_gestor','sitp_operador','sitp_analista','sitp_app')
ORDER BY USER, DEFAULT_ROLE_USER;
SHOW GRANTS FOR 'sitp_app'@'%';
SHOW GRANTS FOR 'sitp_operador'@'%' USING 'rol_operador'@'%';
SHOW GRANTS FOR 'sitp_analista'@'%' USING 'rol_analista'@'%';
SHOW GRANTS FOR 'sitp_gestor'@'%' USING 'rol_gestor'@'%';
