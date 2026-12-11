USE sitp_recaudo;

-- ==========================================
-- MÓDULO A: Vistas SQL para Reportes
-- ==========================================
CREATE OR REPLACE VIEW vw_recaudo_por_troncal AS
SELECT t.nombre AS troncal, COUNT(v.id) AS total_validaciones, SUM(v.valor_cobrado) AS recaudo_total_cop
FROM validacion_historica v
JOIN parada p ON v.parada_origen = p.nombre
JOIN troncal t ON p.troncal_id = t.id
WHERE v.valor_cobrado IS NOT NULL
GROUP BY t.nombre
ORDER BY recaudo_total_cop DESC;

CREATE OR REPLACE VIEW vw_resumen_recargas_usuario AS
SELECT u.nombres, u.apellidos, tar.numero AS numero_tarjeta, COUNT(r.id) AS cantidad_recargas, SUM(r.monto) AS total_recargado, tar.saldo AS saldo_actual
FROM usuario u
JOIN tarjeta tar ON u.id = tar.usuario_id
LEFT JOIN recarga r ON tar.id = r.tarjeta_id
GROUP BY u.id, tar.id
ORDER BY total_recargado DESC;

-- ==========================================
-- MÓDULO B: Optimización de Índices
-- ==========================================
CREATE INDEX idx_hist_cobertura ON validacion_historica (parada_origen, fecha, valor_cobrado);

-- ==========================================
-- MÓDULO C: Limpieza de Datos
-- ==========================================
-- (Script de ejemplo para limpiar caracteres extraños en los nombres de paradas)
-- UPDATE validacion_historica SET parada_origen = REPLACE(parada_origen, 'Ã©', 'é') WHERE parada_origen LIKE '%Ã©%';

-- ==========================================
-- MÓDULO D: Seguridad y Roles
-- ==========================================
CREATE USER IF NOT EXISTS 'sitp_operador'@'%' IDENTIFIED BY 'password123';
GRANT SELECT ON sitp_recaudo.usuario TO 'sitp_operador'@'%';
FLUSH PRIVILEGES;
