-- SITP Recaudo | 4 consultas analiticas sobre el historico. Solo lectura.
-- Usan CTE (WITH) para agrupar primero y funciones de ventana (OVER) despues.
USE sitp_recaudo;

-- Q9. Participacion de cada estacion en el recaudo total.
-- SUM(...) OVER () suma todas las estaciones sin perder el detalle de cada una.
WITH por_estacion AS (
    SELECT parada_origen AS estacion, COUNT(*) AS validaciones,
           SUM(valor_cobrado) AS recaudo_cop
    FROM validacion_historica
    WHERE parada_origen IS NOT NULL
    GROUP BY parada_origen
)
SELECT estacion, validaciones, recaudo_cop,
       ROUND(100 * recaudo_cop / SUM(recaudo_cop) OVER (), 2) AS porcentaje_recaudo
FROM por_estacion
ORDER BY recaudo_cop DESC, estacion;

-- Q10. Demanda acumulada por hora. El acumulado reinicia en cada dia calendario.
WITH por_hora AS (
    SELECT DATE(fecha) AS dia, HOUR(fecha) AS hora, COUNT(*) AS validaciones
    FROM validacion_historica
    GROUP BY DATE(fecha), HOUR(fecha)
)
SELECT dia, hora, validaciones,
       SUM(validaciones) OVER (PARTITION BY dia ORDER BY hora) AS acumulado_dia
FROM por_hora
ORDER BY dia, hora;

-- Q11. Variacion respecto a la hora anterior.
-- LAG toma la fila previa con datos; es NULL en la primera hora de cada dia.
WITH por_hora AS (
    SELECT DATE(fecha) AS dia, HOUR(fecha) AS hora, COUNT(*) AS validaciones
    FROM validacion_historica
    GROUP BY DATE(fecha), HOUR(fecha)
), comparada AS (
    SELECT dia, hora, validaciones,
           LAG(validaciones) OVER (PARTITION BY dia ORDER BY hora) AS hora_anterior
    FROM por_hora
)
SELECT dia, hora, validaciones, hora_anterior,
       CAST(validaciones AS SIGNED) - CAST(hora_anterior AS SIGNED) AS diferencia,
       ROUND(100 * (validaciones / hora_anterior - 1), 2) AS variacion_pct
FROM comparada
ORDER BY dia, hora;

-- Q12. Frecuencia de uso: cuantas tarjetas viajaron 1 vez, 2 veces, etc.
-- El identificador anonimo solo se usa para agrupar; nunca aparece en el resultado.
WITH usos_por_tarjeta AS (
    SELECT COUNT(*) AS usos
    FROM validacion_historica
    WHERE tarjeta_hash IS NOT NULL
    GROUP BY tarjeta_hash
), distribucion AS (
    SELECT CASE WHEN usos >= 5 THEN '5 o mas' ELSE CAST(usos AS CHAR) END AS usos_en_el_archivo,
           COUNT(*) AS tarjetas
    FROM usos_por_tarjeta
    GROUP BY usos_en_el_archivo
)
SELECT usos_en_el_archivo, tarjetas,
       ROUND(100 * tarjetas / SUM(tarjetas) OVER (), 2) AS porcentaje_tarjetas
FROM distribucion
ORDER BY usos_en_el_archivo;
