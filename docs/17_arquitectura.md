# Vistas arquitectónicas del sistema SITP Recaudo

## 1. Vista de descomposición

El sistema se divide en un backend REST y una base de datos relacional. El backend contiene los paquetes `usuario`, `recaudo` y `common`, además de `BackendApplication`. `usuario` administra el CRUD mediante Spring Data JPA. `recaudo` organiza las operaciones de tarjetas, recargas, validaciones, tarifas, catálogos y análisis; el controlador delega en un servicio y este en un repositorio JDBC. `common` centraliza el tratamiento de errores. MySQL conserva las reglas del negocio, las restricciones de integridad y la gestión de las transacciones de recaudo. Los scripts SQL están organizados por tipo de objeto; los datos históricos no forman parte del saldo operativo.

```mermaid
flowchart TD
    S[SITP Recaudo] --> B[Backend Spring Boot]
    S --> D[Base de datos MySQL]
    S --> T[Scripts de instalación y pruebas]
    B --> A[BackendApplication]
    B --> U[usuario: entidad, DTO, controlador y repositorio JPA]
    B --> R[recaudo: DTOs, controlador, servicio y repositorio JDBC]
    B --> E[common: ApiErrorHandler]
    D --> C[Catálogo de transporte]
    D --> O[Operación de recaudo]
    D --> H[Analítica histórica]
    D --> L[Procedimientos, funciones, triggers, vistas e índices]
    D --> P[Roles y permisos]
```

![Vista de descomposición](arquitectura/01_descomposicion.png)

## 2. Vista de componentes y conectores

El cliente (PowerShell o cualquier cliente HTTP local) envía solicitudes HTTP/JSON a Spring Boot en `127.0.0.1:8080`. El controlador de usuarios usa directamente `UsuarioRepository`, implementado por Spring Data JPA/Hibernate. El controlador de recaudo usa `RecaudoService`, que delega las consultas y llamadas SQL a `RecaudoRepository` mediante `JdbcTemplate`. Ambas rutas utilizan el DataSource HikariCP y MySQL Connector/J. La conexión TCP se establece hacia `127.0.0.1:3307`, publicado por Docker hacia el puerto 3306 de MySQL. La cuenta de servicio `sitp_app` utiliza los roles asignados. No existe autenticación HTTP en la versión actual y la API escucha solo en loopback.

```mermaid
flowchart LR
    C[Cliente HTTP local] -->|HTTP y JSON| W[Spring MVC / Tomcat :8080]
    W --> U[UsuarioController]
    W --> R[RecaudoController]
    U --> J[UsuarioRepository / JPA / Hibernate]
    R --> S[RecaudoService]
    S --> Q[RecaudoRepository / JdbcTemplate]
    J --> H[HikariCP / Connector-J]
    Q --> H
    H -->|JDBC TCP :3307 a :3306| M[(MySQL 8.4 en Docker)]
    M --- D[Tablas, vistas, procedimientos, funciones y triggers]
    W -. excepciones .-> E[ApiErrorHandler]
```

![Vista de componentes y conectores](arquitectura/02_componentes_conectores.png)

## 3. Vista de modelado

El diagrama de clases representa las dependencias reales de los paquetes Java. `UsuarioRepository` extiende `JpaRepository<Usuario, Long>` y `Usuario` se mapea a la tabla `usuario`. `UsuarioInput` es el DTO de entrada. `RecaudoInput` agrupa cinco records de entrada (`Tarjeta`, `Recarga`, `Validacion`, `TipoCobro`, `ValorCobro`). No son entidades JPA. Los resultados de recaudo se retornan como mapas de columnas SQL. `RecaudoService` no calcula el saldo ni las tarifas: invoca las operaciones SQL a través del repositorio.

```mermaid
classDiagram
    class UsuarioController
    class UsuarioRepository {
      <<interface>>
    }
    class JpaRepository {
      <<interface>>
    }
    class Usuario {
      Long id
      String tipoDocumento
      String numeroDocumento
      String nombres
      String apellidos
      String correo
      actualizar(UsuarioInput)
    }
    class UsuarioInput {
      <<record>>
    }
    class RecaudoController
    class RecaudoService
    class RecaudoRepository {
      listar(sql, args)
      uno(sql, args)
      llamar(sql, args)
    }
    class RecaudoInput
    class JdbcTemplate
    class ApiErrorHandler
    UsuarioController --> UsuarioRepository
    UsuarioController ..> UsuarioInput
    UsuarioRepository --|> JpaRepository
    UsuarioRepository ..> Usuario
    Usuario ..> UsuarioInput
    RecaudoController --> RecaudoService
    RecaudoController ..> RecaudoInput
    RecaudoService --> RecaudoRepository
    RecaudoService ..> RecaudoInput
    RecaudoRepository --> JdbcTemplate
```

![Vista de modelado](arquitectura/03_modelado.png)

### Comportamiento de una validación (diagrama de secuencia complementario)

```mermaid
sequenceDiagram
    participant C as Cliente
    participant A as RecaudoController
    participant S as RecaudoService
    participant R as RecaudoRepository
    participant P as sp_registrar_validacion
    participant T as trg_validacion_bi
    participant M as Tablas MySQL
    C->>A: POST /api/validaciones (JSON)
    A->>S: validacion(input)
    S->>R: llamar(CALL, argumentos)
    R->>P: CALL sp_registrar_validacion
    P->>P: START TRANSACTION (READ COMMITTED)
    P->>T: INSERT validacion
    T->>M: SELECT tarjeta FOR UPDATE
    T->>M: Consultar tarifa vigente e historial
    T->>T: fn_tipo_cobro y fn_valor_cobro
    alt Operación válida
        T->>M: Actualizar saldo y completar fila
        T-->>P: INSERT exitoso
        P->>P: COMMIT
        P-->>R: Registro creado
        R-->>S: Resultado
        S-->>A: Resultado
        A-->>C: HTTP 201
    else Operación inválida
        T-->>P: SIGNAL SQLSTATE 45000
        P->>P: ROLLBACK y RESIGNAL
        P-->>R: Excepción SQL
        R-->>S: Excepción
        S-->>A: Excepción
        A-->>C: Respuesta de error HTTP (ApiErrorHandler)
    end
```

## Alcance y decisiones

- La persistencia es híbrida: JPA para el CRUD de usuarios y JDBC para consumir SQL explícito. No hay una capa de servicio separada para el CRUD de usuarios en esta versión.
- Las operaciones financieras se controlan en MySQL. Los procedimientos de recarga y validación usan READ COMMITTED y un manejador de excepciones que ejecuta ROLLBACK y RESIGNAL; el registro de tarjeta también incluye rollback. Los triggers bloquean la fila de tarjeta durante el procesamiento. La prueba concurrente independiente sigue pendiente.
- El histórico proviene del CSV importado y se consulta por separado de las tarjetas operativas. La relación opcional con el catálogo de paradas aún no se ha reconciliado.
- Los diagramas describen el prototipo local probado, no una infraestructura de producción ni una integración oficial con TuLlave.
