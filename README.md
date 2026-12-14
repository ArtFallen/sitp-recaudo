# SITP Recaudo

**Un recorrido por el recaudo de transporte, desde la tarjeta hasta el análisis de datos.** (・ω・)

Prototipo académico de un sistema de recaudo para TransMilenio y el SITP de Bogotá. Desarrollado para el curso de Bases de Datos, Universidad Nacional de Colombia, semestre 2026-II.

El sistema simula la emisión de tarjetas, recargas, validaciones y transbordos, y permite analizar un conjunto real de validaciones troncales. La lógica de negocio se ejecuta en MySQL; el backend Java consume los objetos SQL mediante una API REST.

> **Antes de empezar:** este es un prototipo local sin autenticación HTTP. No debe exponerse a Internet ni utilizarse con datos personales reales. Las tarifas y los datos operativos son simulados.

## Contenido

- [El proyecto de un vistazo](#el-proyecto-de-un-vistazo)
- [Alcance y resultados](#alcance-y-resultados)
- [Arquitectura](#arquitectura)
- [Estructura del repositorio](#estructura-del-repositorio)
- [Instalación desde cero](#instalación-desde-cero-windows--powershell)
- [Analítica adicional](#analítica-adicional)
- [API REST](#api-rest)
- [Pruebas e integración continua](#pruebas-e-integración-continua)
- [Respaldo y recuperación](#respaldo-y-recuperación)
- [Resultados experimentales](#resultados-experimentales)
- [Seguridad y limitaciones](#seguridad-y-limitaciones)
- [Documentación](#documentación)
- [Detener los servicios](#detener-los-servicios)

## El proyecto de un vistazo

El objetivo es explorar cómo una base de datos relacional puede sostener tanto las operaciones de recaudo como consultas analíticas. El backend ofrece una interfaz HTTP para interactuar con esa base de datos, mientras que los scripts SQL definen el esquema, las reglas y las consultas.

| Si quieres... | Empieza por... |
|---|---|
| Entender cómo se reparten las responsabilidades | [Arquitectura](#arquitectura) y [vistas arquitectónicas](docs/17_arquitectura.md) |
| Ejecutar el prototipo en tu equipo | [Instalación desde cero](#instalación-desde-cero-windows--powershell) |
| Explorar las operaciones disponibles | [API REST](#api-rest) y [referencia de la API](docs/backend-api.md) |
| Proteger y recuperar una instalación local | [Respaldo y recuperación](#respaldo-y-recuperación) |
| Consultar el diseño de datos y los resultados | [Modelo relacional](docs/modelo_relacional.png) e [informe final](docs/Informe_Final_SITP_Recaudo.docx) |

### ¿Qué se puede explorar?

- **Operación simulada:** registrar tarjetas, consultar saldos y movimientos, realizar recargas y validar viajes.
- **Reglas de cobro:** consultar funciones de tarifas y observar cómo los procedimientos de MySQL aplican las operaciones de recaudo.
- **Gestión y catálogos:** administrar usuarios y consultar los tipos de tarjeta, puntos de recarga, paradas y rutas disponibles.
- **Análisis histórico:** importar un archivo de validaciones troncales y consultar la demanda agregada, sin alterar los saldos simulados.
- **Respaldo y recuperación:** crear una copia lógica y verificar su restauración en una instancia MySQL separada.

### Tecnologías

| Parte | Herramientas |
|---|---|
| API y acceso a datos | Java, Spring Boot, Spring Data JPA y JDBC |
| Base de datos | MySQL 8.4: tablas, vistas, índices, funciones, procedimientos y triggers |
| Entorno local | Docker Compose, Maven Wrapper y PowerShell |
| Documentación de diseño | Diagramas Mermaid, MySQL Workbench y documentación del repositorio |

## Alcance y resultados

| Elemento | Implementación |
|---|---:|
| Tablas relacionales | 12 |
| Consultas SQL | 8 |
| Vistas | 3 principales y 2 opcionales de analítica |
| Índices secundarios adicionales | 3 principales y 1 opcional de cobertura |
| Procedimientos almacenados | 3 |
| Funciones | 2 |
| Triggers | 2 |
| Roles de base de datos | 3 |
| Rutas HTTP | 18 |
| Validaciones del archivo histórico evaluado | 1.313.467 |

El catálogo operativo, las tarifas, los usuarios y las tarjetas de prueba son simulados. El archivo histórico no está incluido y su importación es opcional: las 1.313.467 filas corresponden al archivo evaluado, no a una instalación nueva. Las validaciones históricas se mantienen separadas de las operaciones simuladas y no modifican los saldos del sistema.

### Un viaje por el sistema

1. Una tarjeta se registra con un tipo existente; según el tipo, puede estar asociada a un usuario.
2. Una recarga exitosa registra el movimiento y aumenta el saldo. Las reglas de integridad se aplican en MySQL.
3. Una validación consulta la tarifa vigente y determina si corresponde un cobro pleno o un transbordo simulado.
4. Si el saldo no alcanza o los datos no son válidos, la operación se rechaza; las operaciones exitosas quedan disponibles para consulta.
5. Por separado, las vistas analíticas permiten estudiar el histórico importado sin convertirlo en movimientos de las tarjetas de prueba.

## Arquitectura

```mermaid
flowchart TD
    C[Cliente HTTP] -->|REST / JSON| B[Spring Boot]
    B --> U[UsuarioController]
    B --> R[RecaudoController]
    U --> J[Spring Data JPA / Hibernate]
    R --> S[RecaudoService]
    S --> Q[RecaudoRepository / JdbcTemplate]
    J --> P[HikariCP]
    Q --> P
    P -->|JDBC| M[(MySQL 8.4)]
    M --- O[Funciones, procedimientos y triggers]
    M --- V[Vistas e índices]
```

Java implementa el acceso HTTP, la coordinación y el CRUD de usuarios. MySQL decide el tipo y valor de cobro, verifica el saldo, serializa operaciones sobre una tarjeta mediante bloqueos de fila y controla las transacciones de recaudo. Los procedimientos administran sus propias transacciones; la API no recalcula el cobro.

En otras palabras, la API recibe la solicitud y delega la operación; la base de datos es la encargada de aplicar las reglas y conservar los cambios. La gestión de usuarios sigue otra ruta: utiliza JPA para acceder a la tabla correspondiente.

Para profundizar en los componentes y sus conexiones, consulta las [vistas arquitectónicas](docs/17_arquitectura.md). El [modelo relacional](docs/modelo_relacional.png) muestra la estructura de datos.

## Estructura del repositorio

```text
sitp-recaudo/
├── backend/                 # Spring Boot, JPA, JDBC y Maven Wrapper
├── database/
│   ├── schema/               # 01_schema.sql
│   ├── seeds/                # 02_seed_demo.sql, 03_import_historico.sql
│   ├── queries/              # 04_queries.sql
│   ├── views/                # 05_views.sql
│   ├── indexes/              # 06_indexes.sql
│   ├── functions/            # 08_functions.sql
│   ├── triggers/             # 09_triggers.sql
│   ├── procedures/           # 10_procedures.sql
│   ├── security/             # 12_roles.sql
│   └── tests/                # Benchmarks, pruebas de negocio y manifiesto de respaldo
├── data/raw/                 # Archivos locales, excluidos de Git
├── docs/                     # Informe, modelo EER, álgebra y arquitectura
├── scripts/                  # API, respaldo, restauración y mejoras analíticas
├── compose.yaml
├── compose.restore.yaml      # Instancia separada para restaurar respaldos
├── .env.example
└── README.md
```

## Instalación desde cero (Windows / PowerShell)

Requisitos: Git, Docker Desktop con Docker Compose, JDK 25 o compatible (probado con JDK 27), PowerShell, conexión a Internet para descargar dependencias de Maven y espacio suficiente para el CSV y el volumen de MySQL. MySQL Workbench es opcional para consultar el modelo. No se necesita una instalación nativa de MySQL ni Maven global.

### Antes de instalar

La guía sigue este orden: configurar credenciales, iniciar MySQL, preparar los datos opcionales, instalar los objetos SQL y, por último, iniciar y verificar la API.

| Objetivo | ¿Se necesita el archivo histórico? |
|---|---|
| Instalar y explorar el simulador | No. Omite la importación histórica y los benchmarks como se indica más adelante. |
| Consultar los datos históricos y ejecutar la prueba HTTP integral | Sí. El archivo original no está incluido en el repositorio. |

Los comandos de esta guía están escritos para **Windows y PowerShell**. Los bloques SQL se ejecutan dentro del cliente MySQL, no directamente en PowerShell. Lee las indicaciones de cada paso antes de ejecutar los comandos. (^_^)

### 1. Clonar y configurar

```powershell
git clone https://github.com/ArtFallen/sitp-recaudo.git
cd sitp-recaudo
Copy-Item .env.example .env
notepad .env
```

Sustituir ambos valores de ejemplo por contraseñas propias, diferentes entre sí. Mantener `.env` fuera de Git. El usuario `sitp_app` y el esquema `sitp_recaudo` se inicializan con Compose en un volumen nuevo. Cambiar `.env` no modifica automáticamente las credenciales de un volumen existente.

```powershell
docker compose up -d
docker compose ps
```

Esperar a que MySQL esté listo. El puerto publicado es `127.0.0.1:3307` y el puerto interno es `3306`.

### 2. Preparar el histórico

Obtener el archivo `validacionTroncal20261128.zip`, correspondiente al conjunto de validaciones troncales de TransMilenio del 28 de noviembre de 2026. El archivo original no se distribuye en este repositorio. Consultar el portal de datos abiertos de TransMilenio o solicitar al equipo la referencia de descarga del archivo exacto; su disponibilidad externa y condiciones de redistribución no se han verificado aquí.

Guardar el ZIP en `data/raw/`. Si no se dispone del archivo, se puede instalar el simulador omitiendo la importación histórica y los benchmarks, pero la prueba HTTP integral requiere el histórico.

```powershell
New-Item -ItemType Directory -Force data/raw | Out-Null
# Colocar el ZIP en data/raw/ antes de ejecutar las siguientes líneas.
Expand-Archive -Path data/raw/validacionTroncal20261128.zip -DestinationPath data/raw
Test-Path data/raw/20261128.csv
docker compose cp data/raw/20261128.csv mysql:/var/lib/mysql-files/20261128.csv
```

Si `Test-Path` devuelve `False`, localizar el CSV y ajustar la ruta local antes de copiarlo. Mantener el nombre de destino `20261128.csv`.

### 3. Copiar los scripts SQL

Desde la raíz del proyecto:

```powershell
Get-ChildItem database -Recurse -File -Filter '*.sql' | ForEach-Object {
    docker compose cp $_.FullName "mysql:/tmp/$($_.Name)"
    if ($LASTEXITCODE -ne 0) { throw "No se pudo copiar $($_.Name)" }
}
docker compose cp scripts/mejoras_analitica.sql mysql:/tmp/mejoras_analitica.sql
if ($LASTEXITCODE -ne 0) { throw "No se pudo copiar mejoras_analitica.sql" }
```

### 4. Instalar el esquema y la lógica SQL

Ejecutar esta inicialización **solo sobre una base nueva**. Los datos demo deben cargarse antes de los triggers. El script de importación y el de índices no se deben ejecutar por segunda vez sobre una carga ya instalada. No eliminar el volumen de una instalación existente para seguir estas instrucciones.

En PowerShell:

```powershell
docker compose exec mysql mysql --default-character-set=utf8mb4 -u root -p sitp_recaudo
```

Introducir `MYSQL_ROOT_PASSWORD` cuando se solicite. Dentro de MySQL (`mysql>`), ejecutar **una línea a la vez**, comprobando que no haya errores antes de seguir:

```sql
SOURCE /tmp/01_schema.sql;
SOURCE /tmp/02_seed_demo.sql;
SHOW VARIABLES LIKE 'secure_file_priv';
```

Si `secure_file_priv` devuelve `/var/lib/mysql-files/` y el CSV está allí:

```sql
SOURCE /tmp/03_import_historico.sql;
SELECT COUNT(*) FROM validacion_historica;
```

Resultado esperado para ese archivo: 1.313.467 filas. La advertencia 1287 observada en la importación corresponde a una asignación de variable SQL en una expresión; revisar cualquier otro aviso o error.

Continuar con consultas, vistas e índices. Para comparar rendimiento, ejecutar `07_benchmark.sql` antes y después de crear los índices (contiene hashes de prueba en los planes: no publicar la salida sin censurarlos).

```sql
SOURCE /tmp/04_queries.sql;
SOURCE /tmp/05_views.sql;
SOURCE /tmp/07_benchmark.sql;
SOURCE /tmp/06_indexes.sql;
SOURCE /tmp/07_benchmark.sql;
SOURCE /tmp/08_functions.sql;
SOURCE /tmp/09_triggers.sql;
SOURCE /tmp/10_procedures.sql;
SOURCE /tmp/11_test_negocio.sql;
SOURCE /tmp/12_roles.sql;
```

Sin histórico, omitir ambas ejecuciones de `07_benchmark.sql`. El script 11 debe devolver `PASS`, con saldo final de 800 COP. El script 12 genera contraseñas aleatorias para las cuentas independientes: guardarlas de forma privada y no publicar su salida. También restringe `sitp_app` a los permisos de los tres roles. Después de aplicar roles, utilizar root para mantenimiento y consultas históricas directas, no para ejecutar la API.

Si también deseas instalar las [vistas analíticas adicionales](#analítica-adicional), ejecuta estas líneas como root en la misma sesión, **una sola vez**:

```sql
SOURCE /tmp/mejoras_analitica.sql;
SOURCE /tmp/14_test_mejoras.sql;
```

La prueba requiere los datos demo y devuelve `PASS: vistas de analitica`. La instalación adicional crea un índice: no repitas el primer `SOURCE` sobre una base que ya lo tenga.

```sql
exit;
```

### 5. Ejecutar el backend

En PowerShell:

```powershell
cd backend
.\mvnw.cmd clean package -DskipTests
$secure = Read-Host 'Password de sitp_app (MYSQL_PASSWORD)' -AsSecureString
$env:DB_PASSWORD = [System.Net.NetworkCredential]::new('', $secure).Password
.\mvnw.cmd spring-boot:run
```

El servicio escucha en `http://127.0.0.1:8080`. El valor `DB_PASSWORD` corresponde a `MYSQL_PASSWORD`, no a `MYSQL_ROOT_PASSWORD`. Hibernate está configurado con `ddl-auto=none` para preservar el esquema SQL.

### 6. Verificar la API

Abrir otra terminal de PowerShell en la raíz del repositorio, manteniendo el backend en ejecución:

```powershell
Invoke-RestMethod http://127.0.0.1:8080/api/tarjetas
Invoke-RestMethod 'http://127.0.0.1:8080/api/analitica/demanda?dia=2026-11-28&limite=10'
powershell -ExecutionPolicy Bypass -File scripts/test-api.ps1
```

Resultado observado en la implementación original:

```text
PASS - API REST; tarjeta de prueba 14; saldo 800.00; movimientos 3
```

El identificador de tarjeta puede variar. Cada ejecución exitosa conserva una tarjeta de prueba y sus tres movimientos. El script prueba las 18 rutas, incluyendo CRUD, funciones, vistas y operaciones de recaudo. La compilación original omitió las pruebas Maven internas; el `PASS` corresponde a la prueba HTTP integral y no sustituye una suite de pruebas unitarias.

## Analítica adicional

El script opcional `scripts/mejoras_analitica.sql` añade dos vistas y un índice de cobertura:

| Objeto | Uso |
|---|---|
| `vw_recaudo_por_troncal` | Agrupa validaciones históricas por troncal e informa cuántas tienen monto disponible. |
| `vw_resumen_recargas_usuario` | Resume recargas y saldo de las tarjetas asociadas a usuarios. |
| `idx_hist_cobertura` | Índice sobre parada de origen, fecha y valor cobrado; reemplaza a `idx_hist_parada_fecha`. |

La primera vista usa `parada_id` para relacionar el histórico con el catálogo: las filas sin parada conciliada o sin troncal se agrupan como **Sin conciliar**, sin inferir correspondencias por nombre. Los montos ausentes no se cuentan como montos disponibles. Son vistas SQL adicionales, no rutas nuevas de la API. El script 16 da acceso de lectura a `vw_recaudo_por_troncal` al analista; `vw_resumen_recargas_usuario` contiene nombres y queda solo para administración.

Las consultas Q9 a Q12, la vista `vw_resumen_analitico` y la medición del índice se explican en [Analítica del histórico](docs/analitica.md).

## API REST

| Método | Ruta | Acceso SQL |
|---|---|---|
| GET | `/api/usuarios` | JPA |
| GET | `/api/usuarios/{id}` | JPA |
| POST | `/api/usuarios` | JPA |
| PUT | `/api/usuarios/{id}` | JPA |
| DELETE | `/api/usuarios/{id}` | JPA |
| GET | `/api/tarjetas` | `vw_saldo_tarjeta` |
| GET | `/api/tarjetas/{id}/saldo` | `vw_saldo_tarjeta` |
| GET | `/api/tarjetas/{id}/movimientos` | `vw_movimientos_tarjeta` |
| POST | `/api/tarjetas` | `sp_registrar_tarjeta` |
| POST | `/api/recargas` | `sp_registrar_recarga` |
| POST | `/api/validaciones` | `sp_registrar_validacion` |
| GET | `/api/analitica/demanda` | `vw_demanda_diaria_parada` |
| POST | `/api/tarifas/tipo-cobro` | `fn_tipo_cobro` |
| POST | `/api/tarifas/valor-cobro` | `fn_valor_cobro` |
| GET | `/api/tipos-tarjeta` | Catálogo |
| GET | `/api/puntos-recarga` | Catálogo |
| GET | `/api/paradas` | Catálogo |
| GET | `/api/rutas` | Catálogo |

Los cuerpos JSON, ejemplos y códigos HTTP se describen en [docs/backend-api.md](docs/backend-api.md).

## Pruebas e integración continua

Las comprobaciones cubren niveles distintos; ninguna, por sí sola, demuestra que el sistema sea apto para producción. (・ω・)b

| Comprobación | Qué verifica | Requisitos y efectos |
|---|---|---|
| `database/tests/11_test_negocio.sql` | Recarga, cobro pleno, transbordo y rechazo de operaciones inválidas. | Requiere el esquema, datos demo y lógica SQL; conserva una tarjeta de prueba si termina correctamente. |
| `database/tests/14_test_mejoras.sql` | Vistas analíticas, conciliación por ID y agrupación sin conciliar. | Requiere datos demo y las vistas adicionales instaladas. |
| `.\mvnw.cmd verify` desde `backend/` | Compilación y prueba de carga del contexto Spring. | Requiere MySQL configurado y `DB_PASSWORD`; la suite Maven actual es limitada. |
| `scripts/test-api.ps1` | Flujo HTTP sobre las 18 rutas. | Requiere la API activa y datos históricos para la consulta de demanda; conserva una tarjeta de prueba y movimientos. |

El flujo de GitHub Actions incluido está configurado para ejecutarse en cada push y pull request, o manualmente. Prepara MySQL 8.4, instala los objetos SQL principales y ejecuta la prueba de negocio, Maven y la prueba HTTP integral. Para esta última utiliza diez registros históricos **sintéticos**, no el archivo real; no sustituye la validación de la importación ni los benchmarks. Las credenciales del flujo son exclusivas de su base temporal.

## Respaldo y recuperación

El volumen de Docker conserva los datos cuando se recrea el contenedor, pero no protege frente a una eliminación accidental o una pérdida del disco. Para generar una copia lógica:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/backup.ps1
```

Antes de ejecutar el comando, detén las escrituras y los cambios de esquema durante toda la operación. Conserva juntos el archivo `.sql`, su huella `.sha256` y el manifiesto generado en `backups/`. Las copias contienen datos sin cifrar y no incluyen cuentas, roles ni contraseñas de MySQL.

Para comprobar la recuperación, usa el nombre real de tu copia:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/restore.ps1 -BackupFile backups/ARCHIVO.sql
```

La restauración utiliza una instancia y un volumen separados, normalmente en `127.0.0.1:3308`; comprueba la huella y compara el contenido restaurado con el manifiesto. Restaura únicamente archivos propios: el SQL se ejecuta como root y una huella no identifica al autor. Para repetir la restauración, reinstalar roles o conocer las limitaciones, consulta la [guía de respaldo y recuperación](docs/backup-recovery.md).

## Resultados experimentales

Mediciones del 7 de diciembre de 2026, con MySQL 8.4.13. El histórico se importó en 29,29 s, sin filas omitidas ni eliminadas. Se observaron 780.653 identificadores de tarjeta distintos.

La comparación siguiente muestra el efecto observado al crear índices para tres patrones de consulta. La columna de aceleración compara el tiempo sin índice con el tiempo con índice: un valor menor que 1 indica que la consulta fue más lenta en esa medición.

| Consulta (`EXPLAIN ANALYZE`) | Sin índice (ms) | Con índice (ms) | Aceleración |
|---|---:|---:|---:|
| Rango temporal | 1143 | 190 | 6,02× |
| Estación y rango temporal | 1119 | 2433 | 0,46× |
| Tarjeta y rango temporal | 1215 | 1,08 | 1125× |

Son mediciones individuales, no promedios. El índice por estación empeoró el rendimiento en esa prueba. Con el índice de cobertura la misma consulta bajó a una mediana de 55 ms, según la [medición posterior](docs/analitica.md). Los resultados dependen del hardware, la caché y el plan de ejecución.

## Seguridad y limitaciones

- Roles de MySQL: gestor (CRUD de usuarios), operador (lecturas de recaudo y ejecución de rutinas), analista (catálogos y demanda agregada). La cuenta de servicio reúne los tres roles, sin escritura directa del saldo ni DDL.
- API sin autenticación HTTP, limitada a loopback. No exponerla a Internet ni usar datos personales reales.
- Catálogo y reglas de tarifa simulados; no se afirma equivalencia con las reglas oficiales de TuLlave.
- Falta reconciliar las paradas históricas con un catálogo oficial, comprobar la representación de algunos caracteres acentuados y realizar pruebas independientes de permisos y concurrencia.
- No publicar `.env`, contraseñas, volcados de MySQL, archivos CSV originales ni hashes de tarjetas del histórico. Los identificadores se tratan como seudónimos, no como garantía de anonimato irreversible.
- El modelo EER puede abrirse con Workbench; se observó una advertencia de compatibilidad con MySQL 8.4 que no impidió la ingeniería inversa.

## Documentación

| Recurso | Contenido |
|---|---|
| [Informe final](docs/Informe_Final_SITP_Recaudo.docx) | Desarrollo y resultados del proyecto. |
| [Álgebra relacional](docs/16_algebra_relacional.md) | Consultas expresadas desde la perspectiva relacional. |
| [Vistas arquitectónicas](docs/17_arquitectura.md) | Descomposición, componentes, conexiones y modelado. |
| [Referencia de la API](docs/backend-api.md) | Rutas, ejemplos JSON y códigos HTTP. |
| [Persistencia, respaldo y recuperación](docs/backup-recovery.md) | Copias, restauración, verificación y límites de seguridad. |
| [Analítica del histórico](docs/analitica.md) | Consultas de ventana, vista de resumen y medición del índice de cobertura. |
| [Modelo EER para Workbench](docs/modelo_relacional.mwb) · [Imagen del modelo](docs/modelo_relacional.png) | Diseño relacional en formato editable y gráfico. |

## Detener los servicios

Detener Spring Boot con `Ctrl+C`. Desde la raíz del repositorio:

```powershell
docker compose down
```

El volumen de MySQL conserva los datos. No utilizar `docker compose down -v` salvo que se desee explícitamente eliminar la base de datos local. Para crear y restaurar copias, consultar la [guía de respaldo](docs/backup-recovery.md).
