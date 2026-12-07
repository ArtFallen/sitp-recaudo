# Álgebra relacional de las consultas

Las expresiones corresponden a `database/queries/04_queries.sql`. Se utiliza álgebra relacional extendida con semántica de multiconjuntos (SQL conserva duplicados si no se especifica DISTINCT). `π` denota proyección; `σ`, selección; `⋈`, reunión interna; `⟕`, reunión externa izquierda; `γ`, agrupación y agregación; `τ`, ordenamiento; `λ₁₀`, límite de diez filas; `ρ`, renombramiento. DATE y HOUR son funciones escalares de MySQL. Las columnas calculadas y renombradas se expresan mediante `→`. COUNT(*) cuenta filas; COUNT(atributo) y SUM ignoran valores NULL (SUM devuelve NULL si no hay valores no nulos). El ordenamiento se aplica al final, incluso cuando su clave no forma parte de la salida: se entiende como ordenamiento antes de descartar las claves auxiliares.

## Q1. Tarjetas y titulares

T = ρ_t(tarjeta), TT = ρ_tt(tipo_tarjeta), U = ρ_u(usuario).

J₁ = (T ⋈_{t.tipo_tarjeta_id = tt.id} TT) ⟕_{t.usuario_id = u.id} U

Q₁ = π_{t.numero, tt.nombre→tipo, u.nombres, u.apellidos, t.saldo, t.estado}(τ_{t.numero ↑}(J₁))

La reunión externa conserva las tarjetas anónimas, aun si no tienen titular.

## Q2. Historial de recargas

R = ρ_r(recarga), T = ρ_t(tarjeta), P = ρ_p(punto_recarga).

J₂ = (R ⋈_{r.tarjeta_id = t.id} T) ⋈_{r.punto_recarga_id = p.id} P

Q₂ = π_{r.id, t.numero, p.nombre→punto, r.monto, r.fecha}(τ_{r.fecha ↑, r.id ↑}(J₂))

## Q3. Itinerarios de rutas

RP = ρ_rp(ruta_parada), R = ρ_r(ruta), P = ρ_p(parada).

J₃ = (RP ⋈_{rp.ruta_id = r.id} R) ⋈_{rp.parada_id = p.id} P

Q₃ = π_{r.codigo→ruta, rp.sentido, rp.orden, p.codigo→parada_codigo, p.nombre→parada}(τ_{r.codigo ↑, rp.sentido ↑, rp.orden ↑}(J₃))

La tabla intermedia materializa la relación muchos a muchos y conserva sentido y orden.

## Q4. Validaciones simuladas y tarifas

V = ρ_v(validacion), T = ρ_t(tarjeta), P = ρ_p(parada), TA = ρ_ta(tarifa).

J₄ = ((V ⋈_{v.tarjeta_id = t.id} T) ⋈_{v.parada_id = p.id} P) ⋈_{v.tarifa_id = ta.id} TA

Q₄ = π_{v.id, t.numero, p.nombre→parada, v.fecha, v.tipo_cobro, ta.valor_pleno, ta.valor_transbordo, v.valor_cobrado, v.saldo_posterior}(τ_{v.fecha ↑, v.id ↑}(J₄))

## Q5. Demanda histórica por hora

H = validacion_historica.

Q₅ = τ_{dia ↑, hora ↑}(γ_{DATE(fecha)→dia, HOUR(fecha)→hora; COUNT(*)→validaciones}(H))

Se agrupa por día calendario y hora, para no mezclar días distintos.

## Q6. Diez paradas de mayor demanda

Q₆ = λ₁₀(τ_{validaciones ↓, parada_origen ↑}(γ_{parada_origen; COUNT(*)→validaciones}(σ_{parada_origen IS NOT NULL}(H))))

## Q7. Recaudo histórico por tipo de tarifa

Q₇ = τ_{recaudo_cop ↓}(γ_{tipo_tarifa_origen; COUNT(*)→validaciones, COUNT(valor_cobrado)→montos_disponibles, SUM(valor_cobrado)→recaudo_cop}(H))

Los montos corresponden al valor registrado en el archivo, no necesariamente a recaudo neto contable.

## Q8. Demanda y recaudo de una franja horaria

Q₈ = γ_{∅; COUNT(*)→validaciones, COUNT(valor_cobrado)→montos_disponibles, SUM(valor_cobrado)→recaudo_cop}(σ_{fecha ≥ '2026-11-28 07:00:00' ∧ fecha < '2026-11-28 08:00:00'}(H))

La agregación sin atributos de agrupación produce una fila de resumen. Se utiliza un intervalo semiabierto para evitar duplicar eventos en el límite de la siguiente hora.
