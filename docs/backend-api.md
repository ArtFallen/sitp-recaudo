# Backend REST - SITP Recaudo

API de demostracion local en Java y Spring Boot, sin autenticacion HTTP. No exponer a Internet ni usar datos personales reales. MySQL aplica la logica de cobro. El CRUD de usuarios usa Spring Data JPA/Hibernate; las vistas, funciones y procedimientos se consumen mediante JdbcTemplate con parametros. Los CALL se ejecutan sin transaccion Java externa porque los procedimientos controlan sus propias transacciones. Las cuentas/roles de MySQL no equivalen a autorizacion de usuarios HTTP.

## Ejecucion

Desde backend/, con Docker MySQL activo: `DB_PASSWORD` debe contener la clave de sitp_app; ejecutar `./mvnw spring-boot:run` (Windows: `./mvnw.cmd spring-boot:run`). El puerto es 8080, solo loopback. No se modifican pom.xml ni BackendApplication.java. Ejecutar primero los scripts SQL 01 a 12 segun su orden de instalacion. Para verificar desde la raiz en otra terminal: `powershell -ExecutionPolicy Bypass -File scripts/test-api.ps1`. El test crea una tarjeta ficticia y conserva sus movimientos.

## Rutas HTTP (18)

| Metodo | Ruta | Implementacion |
|---|---|---|
| GET | /api/usuarios | JPA, paginado |
| GET | /api/usuarios/{id} | JPA |
| POST | /api/usuarios | JPA |
| PUT | /api/usuarios/{id} | JPA |
| DELETE | /api/usuarios/{id} | JPA, FK protege titulares con tarjetas |
| GET | /api/tarjetas | vw_saldo_tarjeta |
| GET | /api/tarjetas/{id}/saldo | vw_saldo_tarjeta |
| GET | /api/tarjetas/{id}/movimientos | vw_movimientos_tarjeta |
| POST | /api/tarjetas | sp_registrar_tarjeta |
| POST | /api/recargas | sp_registrar_recarga |
| POST | /api/validaciones | sp_registrar_validacion |
| GET | /api/analitica/demanda?dia=2026-11-28&limite=10 | vw_demanda_diaria_parada |
| POST | /api/tarifas/tipo-cobro | fn_tipo_cobro |
| POST | /api/tarifas/valor-cobro | fn_valor_cobro |
| GET | /api/tipos-tarjeta | Catalogo |
| GET | /api/puntos-recarga | Catalogo |
| GET | /api/paradas | Catalogo |
| GET | /api/rutas | Catalogo |

## Ejemplos JSON

POST /api/usuarios: `{"tipoDocumento":"CC","numeroDocumento":"DEMO-API-001","nombres":"Demo","apellidos":"Prueba","correo":"demo-api@example.invalid"}`

POST /api/tarjetas: `{"numero":"API-DEMO-001","tipoTarjetaId":1}` (usar ID de tipo basica; para personalizada incluir usuarioId).

POST /api/recargas: `{"tarjetaId":13,"puntoRecargaId":1,"monto":4000}`.

POST /api/validaciones: `{"tarjetaId":13,"paradaId":1,"rutaId":1}` (rutaId puede ser null). Usar IDs devueltos por los catalogos y el POST de tarjeta.

POST /api/tarifas/tipo-cobro: `{"fechaAnterior":"2026-11-28T07:00:00","tipoAnterior":"PLENO","fecha":"2026-11-28T07:10:00","ventanaMin":60}`.

POST /api/tarifas/valor-cobro: `{"pleno":3200,"transbordo":0,"tipo":"TRANSBORDO"}`.

HTTP 201 creacion, 204 eliminacion, 400 entrada invalida, 404 recurso no encontrado, 409 integridad, 422 rechazo de negocio, 500 error de datos no clasificado.

## Limitaciones

Catalogos y saldos simulados, datos historicos agregados, sin login HTTP, sin paginacion completa de catalogos ni movimientos (limites de 100), sin publicacion de hashes. No es un sistema de recaudo de produccion. El proyecto debe compilarse y probarse en el entorno local.
