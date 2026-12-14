# Analítica del histórico e índice de cobertura

Los resultados corresponden a las 1.313.467 validaciones troncales de `20261128.csv`. El archivo se descarga de la [página oficial de TransMilenio](https://validaciones.datosabiertos.transmilenio.gov.co/ValidacionTroncal.html).

## Orden de ejecución

Como root, con la base instalada según el README y el histórico importado:

1. `scripts/mejoras_analitica.sql`: vistas e índice de cobertura.
2. `database/queries/15_queries_analitica.sql`: consultas Q9 a Q12.
3. `database/views/16_view_resumen_analitico.sql`: vista de resumen y permisos del analista. Requiere los roles del script 12.
4. `database/tests/17_benchmark_cobertura.sql`: comparación del índice.
5. `database/indexes/18_reemplazo_indice.sql`: retira el índice reemplazado. Se ejecuta una sola vez.

## Consultas

| Consulta | Qué responde | Técnica | Resultado |
|---|---|---|---|
| Q9 | Qué parte del recaudo aporta cada estación | `SUM() OVER ()` | Portal Norte aporta 4,33 %; Portal Américas, 4,09 % |
| Q10 | Cuántos pasajes van acumulados en cada hora | `SUM() OVER (PARTITION BY dia ORDER BY hora)` | A las 12:59 del 28 ya iban 707.906 |
| Q11 | Cuánto sube o baja la demanda frente a la hora anterior | `LAG()` | De 19:00 a 20:00 baja 43,81 % |
| Q12 | Cuántas veces se usó cada tarjeta | CTE y `SUM() OVER ()` | 48,90 % viajó una vez; 40,12 %, dos veces |

Portal Américas tiene más validaciones que Portal Norte (52.311 contra 51.761), pero menos recaudo, porque no todas las validaciones cobran lo mismo: 168.415 fueron de $0.

El archivo incluye una hora del 29 de noviembre. Por eso se agrupa por día y hora: el acumulado y la variación empiezan de nuevo en cada fecha.

## Vista `vw_resumen_analitico`

Resume validaciones, tarjetas distintas, estaciones, montos nulos, cobros en cero y recaudo por día y hora. No muestra identificadores de tarjetas. El analista puede consultarla, igual que `vw_recaudo_por_troncal`, pero sigue sin acceso a `validacion_historica`. Las tarjetas distintas de varias horas no se deben sumar, porque una misma tarjeta puede aparecer en más de una.

## Índice de cobertura

Consulta medida (B2): pasajes y recaudo de una estación en un rango de fechas, 40.367 filas.

| Acceso | Mediana de 6 corridas | Rango |
|---|---:|---:|
| Sin índice por parada ni fecha | 1.407 ms | 1.090 a 1.840 ms |
| `idx_hist_parada_fecha` | 2.384 ms | 1.485 a 2.505 ms |
| `idx_hist_cobertura` | 55 ms | 36 a 60 ms |

El índice anterior encontraba las filas, pero no tenía `valor_cobrado`, así que MySQL debía buscar cada una en la tabla. Eso resultó más lento que recorrerla completa. El de cobertura ya incluye ese dato y el plan lo confirma con `Covering index range scan`. Sin forzarlo, MySQL también lo elige.

Se reemplaza `idx_hist_parada_fecha` porque el nuevo empieza por las mismas dos columnas y sirve para las mismas búsquedas. El índice nuevo ocupa 76 MB y el retirado ocupaba 64 MB. La base conserva tres índices secundarios creados por el proyecto: fecha, tarjeta y fecha, y cobertura.

Mediciones del 13 de diciembre de 2026 con MySQL 8.4 en Docker y 128 MB de buffer pool. Dependen del equipo y de la caché.
