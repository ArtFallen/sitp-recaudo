-- Consultas adicionales sobre datos historicos y recargas simuladas.
USE sitp_recaudo;

-- Solo se utiliza la relacion conciliada por parada_id. Los registros sin
-- parada o sin troncal se muestran juntos, sin atribuirlos a una troncal.
CREATE OR REPLACE VIEW vw_recaudo_por_troncal AS
SELECT COALESCE(t.nombre, 'Sin conciliar') AS troncal,
       COUNT(*) AS total_validaciones,
       COUNT(v.valor_cobrado) AS montos_disponibles,
       SUM(v.valor_cobrado) AS recaudo_total_cop
FROM validacion_historica v
LEFT JOIN parada p ON p.id = v.parada_id
LEFT JOIN troncal t ON t.id = p.troncal_id
GROUP BY t.id, t.nombre;

CREATE OR REPLACE VIEW vw_resumen_recargas_usuario AS
SELECT u.nombres, u.apellidos, tar.numero AS numero_tarjeta,
       COUNT(r.id) AS cantidad_recargas,
       COALESCE(SUM(r.monto), 0) AS total_recargado,
       tar.saldo AS saldo_actual
FROM usuario u
JOIN tarjeta tar ON tar.usuario_id = u.id
LEFT JOIN recarga r ON r.tarjeta_id = tar.id
GROUP BY u.id, tar.id;

-- Medir el beneficio con datos representativos antes de mantener este indice.
CREATE INDEX idx_hist_cobertura
    ON validacion_historica (parada_origen, fecha, valor_cobrado);
