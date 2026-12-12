# SITP Recaudo

Prototipo académico de un sistema de recaudo para TransMilenio y el SITP de Bogotá. Desarrollado para el curso de Bases de Datos, Universidad Nacional de Colombia, semestre 2026-II.

El sistema simula la emisión de tarjetas, recargas, validaciones y transbordos, y permite analizar un conjunto real de validaciones troncales. La lógica de negocio se ejecuta en MySQL; el backend Java consume los objetos SQL mediante una API REST.

## Alcance y resultados

| Elemento | Implementación |
|---|---:|
| Tablas relacionales | 12 |
| Consultas SQL | 8 |
| Vistas | 3 |
| Índices secundarios adicionales | 3 |
| Procedimientos almacenados | 3 |
| Funciones | 2 |
| Triggers | 2 |
| Roles de base de datos | 3 |
| Rutas HTTP | 18 |
| Validaciones históricas importadas | 1.313.467 |

El catálogo operativo, las tarifas, los usuarios y las tarjetas de prueba son simulados. Las validaciones históricas proceden del archivo de datos de TransMilenio y se mantienen separadas de las operaciones simuladas; no modifican los saldos del sistema.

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
│   └── tests/                # 07_benchmark.sql, 11_test_negocio.sql, 13_manifiesto_respaldo.sql
├── data/raw/                 # Archivos locales, excluidos de Git
├── docs/                     # Informe, modelo EER, álgebra y arquitectura
├── scripts/                  # test-api.ps1, backup.ps1, restore.ps1 y funciones comunes
├── compose.yaml
├── compose.restore.yaml      # Instancia separada para restaurar respaldos
├── .env.example
└── README.md
```

## Instalación desde cero (Windows / PowerShell)

Requisitos: Git, Docker Desktop con Docker Compose, JDK 25 o compatible (probado con JDK 27), PowerShell, conexión a Internet para descargar dependencias de Maven y espacio suficiente para el CSV y el volumen de MySQL. MySQL Workbench es opcional para consultar el modelo. No se necesita una instalación nativa de MySQL ni Maven global.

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

## Resultados experimentales

Mediciones del 7 de diciembre de 2026, con MySQL 8.4.13. El histórico se importó en 29,29 s, sin filas omitidas ni eliminadas. Se observaron 780.653 identificadores de tarjeta distintos.

| Consulta (`EXPLAIN ANALYZE`) | Sin índice (ms) | Con índice (ms) | Aceleración |
|---|---:|---:|---:|
| Rango temporal | 1143 | 190 | 6,02× |
| Estación y rango temporal | 1119 | 2433 | 0,46× |
| Tarjeta y rango temporal | 1215 | 1,08 | 1125× |

Son mediciones individuales, no promedios. El índice por estación empeoró el rendimiento en esa prueba; se propone evaluar un índice de cobertura con `valor_cobrado` y repetir las mediciones. Los resultados dependen del hardware, la caché y el plan de ejecución.

## Seguridad y limitaciones

- Roles de MySQL: gestor (CRUD de usuarios), operador (lecturas de recaudo y ejecución de rutinas), analista (catálogos y demanda agregada). La cuenta de servicio reúne los tres roles, sin escritura directa del saldo ni DDL.
- API sin autenticación HTTP, limitada a loopback. No exponerla a Internet ni usar datos personales reales.
- Catálogo y reglas de tarifa simulados; no se afirma equivalencia con las reglas oficiales de TuLlave.
- Falta reconciliar las paradas históricas con un catálogo oficial, comprobar la representación de algunos caracteres acentuados y realizar pruebas independientes de permisos y concurrencia.
- No publicar `.env`, contraseñas, volcados de MySQL, archivos CSV originales ni hashes de tarjetas del histórico. Los identificadores se tratan como seudónimos, no como garantía de anonimato irreversible.
- El modelo EER puede abrirse con Workbench; se observó una advertencia de compatibilidad con MySQL 8.4 que no impidió la ingeniería inversa.

## Documentación

- [Informe final](docs/Informe_Final_SITP_Recaudo.docx)
- [Álgebra relacional](docs/16_algebra_relacional.md)
- [Vistas arquitectónicas](docs/17_arquitectura.md)
- [Referencia de la API](docs/backend-api.md)
- [Persistencia, respaldo y recuperación](docs/backup-recovery.md)
- Modelo EER: `docs/modelo_relacional.mwb` y su exportación gráfica.

## Detener los servicios

Detener Spring Boot con `Ctrl+C`. Desde la raíz del repositorio:

```powershell
docker compose down
```

El volumen de MySQL conserva los datos. No utilizar `docker compose down -v` salvo que se desee explícitamente eliminar la base de datos local. Para crear y restaurar copias, consultar la [guía de respaldo](docs/backup-recovery.md).
