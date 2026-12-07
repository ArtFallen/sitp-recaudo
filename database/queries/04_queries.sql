-- SITP Recaudo | 8 consultas de negocio
USE sitp_recaudo;

-- Q1. Tarjetas y titulares (incluye tarjetas anonimas).
SELECT t.numero, tt.nombre AS tipo, u.nombres, u.apellidos, t.saldo, t.estado
FROM tarjeta t JOIN tipo_tarjeta tt ON tt.id = t.tipo_tarjeta_id
LEFT JOIN usuario u ON u.id = t.usuario_id
ORDER BY t.numero;

-- Q2. Recargas con tarjeta y punto de recarga.
SELECT r.id, t.numero, p.nombre AS punto, r.monto, r.fecha
FROM recarga r JOIN tarjeta t ON t.id = r.tarjeta_id
JOIN punto_recarga p ON p.id = r.punto_recarga_id
ORDER BY r.fecha, r.id;

-- Q3. Itinerarios de rutas (relacion N:M).
SELECT r.codigo AS ruta, rp.sentido, rp.orden, p.codigo AS parada_codigo, p.nombre AS parada
FROM ruta_parada rp JOIN ruta r ON r.id = rp.ruta_id
JOIN parada p ON p.id = rp.parada_id
ORDER BY r.codigo, rp.sentido, rp.orden;

-- Q4. Validaciones simuladas con tarifa aplicada y lugar.
SELECT v.id, t.numero, p.nombre AS parada, v.fecha, v.tipo_cobro,
       ta.valor_pleno, ta.valor_transbordo, v.valor_cobrado, v.saldo_posterior
FROM validacion v JOIN tarjeta t ON t.id = v.tarjeta_id
JOIN parada p ON p.id = v.parada_id
JOIN tarifa ta ON ta.id = v.tarifa_id
ORDER BY v.fecha, v.id;

-- Q5. Demanda historica por hora (se conserva la fecha calendario).
SELECT DATE(fecha) AS dia, HOUR(fecha) AS hora, COUNT(*) AS validaciones
FROM validacion_historica
GROUP BY DATE(fecha), HOUR(fecha)
ORDER BY dia, hora;

-- Q6. Diez paradas de origen con mayor demanda registrada.
SELECT parada_origen, COUNT(*) AS validaciones
FROM validacion_historica
WHERE parada_origen IS NOT NULL
GROUP BY parada_origen
ORDER BY validaciones DESC, parada_origen
LIMIT 10;

-- Q7. Recaudo historico registrado por tipo de tarifa.
-- SUM ignora NULL: se reporta el numero de montos disponibles.
SELECT tipo_tarifa_origen, COUNT(*) AS validaciones,
       COUNT(valor_cobrado) AS montos_disponibles, SUM(valor_cobrado) AS recaudo_cop
FROM validacion_historica
GROUP BY tipo_tarifa_origen
ORDER BY recaudo_cop DESC;

-- Q8. Recaudo y demanda de una franja horaria real.
SELECT COUNT(*) AS validaciones, COUNT(valor_cobrado) AS montos_disponibles,
       SUM(valor_cobrado) AS recaudo_cop
FROM validacion_historica
WHERE fecha >= '2026-11-28 07:00:00' AND fecha < '2026-11-28 08:00:00';
