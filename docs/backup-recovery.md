# Persistencia, respaldo y recuperación

Guía del módulo C. Todos los comandos se ejecutan en PowerShell desde la raíz del repositorio, con Docker Desktop iniciado y el archivo `.env` configurado.

## Persistencia

MySQL guarda sus archivos en el volumen `mysql_data` definido en `compose.yaml`, fuera del contenedor. El contenedor se puede reemplazar; el volumen es el que contiene la base.

| Acción | Contenedor | Datos |
|---|---|---|
| `docker compose stop` / `start` | Se detiene y se reanuda | Se conservan |
| `docker compose down` y luego `up -d` | Se elimina y se crea otro | Se conservan |
| `docker compose down -v` o `docker volume rm` | Se elimina | **Se pierden**; solo se recuperan desde un respaldo |

El volumen protege frente a la recreación del contenedor, pero no es un respaldo: un `DELETE` equivocado o un daño en el disco también lo afectan.

## Crear un respaldo

```powershell
powershell -ExecutionPolicy Bypass -File scripts/backup.ps1
```

El script solo lee la base y genera tres archivos en `backups/`:

| Archivo | Contenido |
|---|---|
| `sitp_recaudo_FECHA.sql` | Tablas, datos, vistas, funciones, procedimientos y triggers |
| `sitp_recaudo_FECHA.sql.sha256` | Huella para detectar un archivo dañado o modificado |
| `sitp_recaudo_FECHA.manifest.txt` | Objetos, filas, sumas de verificación y totales esperados |

Los tres se deben conservar juntos. Opciones principales de `mysqldump`:

| Opción | Motivo |
|---|---|
| `--single-transaction` | Lee una versión consistente de las tablas InnoDB sin bloquearlas |
| `--routines`, `--triggers` | Incluyen la lógica de negocio; las rutinas no se exportan por defecto |
| `--default-character-set=utf8mb4` | Conserva tildes y caracteres especiales |
| `--set-gtid-purged=OFF`, `--no-tablespaces` | Omiten información propia del servidor de origen |

No cambiar el esquema ni registrar operaciones durante el respaldo. `--single-transaction` no protege frente a `ALTER`, `CREATE` o `DROP`. El script compara manifiestos antes y después de la copia y la rechaza si detecta cambios; esta comprobación no garantiza detectar todas las escrituras concurrentes, por lo que es necesario mantener la base sin escrituras durante toda la operación.

## Restaurar

```powershell
powershell -ExecutionPolicy Bypass -File scripts/restore.ps1 -BackupFile backups/sitp_recaudo_FECHA.sql
```

La copia se restaura en una instancia separada, definida en `compose.restore.yaml`. La base principal no se modifica.

| | Principal | Restauración |
|---|---|---|
| Puerto | `127.0.0.1:3307` | `127.0.0.1:3308` (parámetro `-Port`) |
| Volumen | `mysql_data` | `mysql_restore_data` |
| Archivo | `compose.yaml` | `compose.restore.yaml` (proyecto `sitp-restore`) |

El script comprueba la huella, inicia la instancia, se niega a continuar si ya contiene datos, restaura y compara el resultado con el manifiesto. Solo muestra `PASS` si todo coincide.

Para repetir la restauración se usa `-Recreate`, que elimina **únicamente** la instancia de restauración anterior y pide confirmación.

### Reinstalar roles y usuarios

El respaldo no contiene cuentas, roles ni contraseñas, porque pertenecen al servidor y no a la base. La instancia nueva solo tiene `root` y `sitp_app`, con las claves de `.env`, y `sitp_app` queda con permisos amplios hasta aplicar el script de seguridad:

```powershell
docker compose -p sitp-restore -f compose.restore.yaml cp database/security/12_roles.sql mysql:/tmp/12_roles.sql
docker compose -p sitp-restore -f compose.restore.yaml exec mysql mysql --default-character-set=utf8mb4 -u root -p sitp_recaudo
```

Dentro de MySQL:

```sql
SOURCE /tmp/12_roles.sql;
```

El script genera contraseñas nuevas y aleatorias para `sitp_gestor`, `sitp_operador` y `sitp_analista`. Guardarlas de forma privada y no publicar esa salida.

### Eliminar la instancia de restauración

```powershell
docker compose -p sitp-restore -f compose.restore.yaml down -v
```

Conservar `-p sitp-restore -f compose.restore.yaml`: sin esos parámetros, `down -v` eliminaría la base principal.

## Demostración

1. Consultar una tarjeta en la base principal (puerto 3307):

   ```powershell
   docker compose exec mysql mysql -u root -p sitp_recaudo -e "SELECT * FROM vw_saldo_tarjeta WHERE tarjeta_id = 1; SELECT * FROM vw_movimientos_tarjeta WHERE tarjeta_id = 1;"
   ```

2. Ejecutar `backup.ps1` y `restore.ps1`.
3. Repetir la consulta en la copia y comprobar que el saldo y los movimientos son iguales:

   ```powershell
   docker compose -p sitp-restore -f compose.restore.yaml exec mysql mysql -u root -p sitp_recaudo -e "SELECT * FROM vw_saldo_tarjeta WHERE tarjeta_id = 1; SELECT * FROM vw_movimientos_tarjeta WHERE tarjeta_id = 1;"
   ```

## Resultados observados

Pruebas del 11 de diciembre de 2026 con MySQL 8.4 y Windows PowerShell 5.1:

| Prueba | Resultado |
|---|---|
| Respaldo y restauración con datos demo | `PASS`; 13 tarjetas, 13 recargas, 12 validaciones y saldo total de 208.800 COP |
| Volumen: 1.313.467 filas históricas **sintéticas** | `PASS`; respaldo de 211 MB en 18 s, restauración y verificación en 3 min 55 s |
| `docker compose down` y `up -d` | Datos conservados |
| Archivo `.sql` modificado | Rechazado por la huella SHA-256 |
| Destino con datos | Rechazado; exige `-Recreate` |
| Manifiesto diferente | Diferencia detectada e informada |
| Roles reinstalados en la copia | Recarga por procedimiento aceptada; `UPDATE` directo del saldo denegado a `sitp_app` |

La prueba de volumen usó datos generados, no el archivo original de TransMilenio. Los tiempos son mediciones individuales y dependen del equipo.

## Seguridad y limitaciones

- Un respaldo contiene datos de usuarios y, si se importó el histórico, hashes de tarjetas, sin cifrar. `backups/` está excluida de Git; no compartir esos archivos.
- Restaurar solo respaldos propios: el archivo se ejecuta como `root`. La huella detecta daños, pero no demuestra quién creó el archivo.
- Los respaldos quedan en el mismo equipo. Para cubrir la pérdida del disco, copiarlos a otro medio privado.
- Es un respaldo completo y manual: lo registrado después de la última copia no se puede recuperar.
