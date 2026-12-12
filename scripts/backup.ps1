<#
.SYNOPSIS
    Crea un respaldo logico de la base sitp_recaudo.
.DESCRIPTION
    Ejecuta mysqldump dentro del contenedor definido en compose.yaml e incluye tablas,
    datos, vistas, funciones, procedimientos y triggers. Genera tres archivos:
      *.sql            respaldo
      *.sql.sha256     huella para detectar archivos danados o modificados
      *.manifest.txt   contenido esperado, que restore.ps1 compara al restaurar
    No incluye cuentas, roles ni contrasenas de MySQL. Solo lee la base de origen.
.PARAMETER OutputDirectory
    Carpeta de destino. Por defecto, backups/ en la raiz del repositorio (excluida de Git).
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts/backup.ps1
#>
[CmdletBinding()]
param([string] $OutputDirectory)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'backup-common.ps1')

if (-not $OutputDirectory) { $OutputDirectory = Join-Path $RepoRoot 'backups' }
$source = @('--project-directory', $RepoRoot, '-f', (Join-Path $RepoRoot 'compose.yaml'))

Assert-Prerequisites
$running = @(docker compose @source ps --status running --services)
if ($running -notcontains 'mysql') { throw 'MySQL no esta en ejecucion. Usar: docker compose up -d' }

$directory = (New-Item -ItemType Directory -Force -Path $OutputDirectory).FullName
$name = 'sitp_recaudo_{0}_{1}' -f (Get-Date -Format 'yyyyMMdd_HHmmss'), [guid]::NewGuid().ToString('N')
$backup = Join-Path $directory "$name.sql"
$partial = "$backup.partial"
$remote = "/tmp/$name.sql"

try {
    Write-Host 'Generando manifiesto inicial...'
    $initialManifest = @(Get-DatabaseManifest -Project $source)

    Write-Host 'Generando respaldo...'
    # --single-transaction: copia consistente de InnoDB sin bloquear las tablas.
    # --routines y --triggers: incluyen la logica de negocio almacenada en MySQL.
    # --result-file: el archivo se escribe en el contenedor; redirigir con ">" en
    #   PowerShell cambiaria la codificacion y danaria las tildes.
    $dump = 'mysqldump -u root --single-transaction --routines --triggers ' +
            '--no-tablespaces --set-gtid-purged=OFF --default-character-set=utf8mb4 ' +
            "--result-file=$remote sitp_recaudo"
    Invoke-InMySqlContainer -Project $source -Command $dump -ErrorMessage 'mysqldump fallo'
    Invoke-Compose -Project $source -Arguments @('cp', "mysql:$remote", $partial) `
        -ErrorMessage 'No se pudo copiar el respaldo' | Out-Null

    # mysqldump escribe esta linea solo cuando termina correctamente.
    if ((Get-Content -LiteralPath $partial -Tail 1) -notlike '-- Dump completed*') {
        throw 'El respaldo esta incompleto.'
    }

    Write-Host 'Generando manifiesto...'
    $manifest = @(Get-DatabaseManifest -Project $source)
    if (@(Compare-Object -ReferenceObject $initialManifest -DifferenceObject $manifest).Count -gt 0) {
        throw 'La base cambio durante el respaldo. Detener las escrituras y volver a intentarlo.'
    }

    # El nombre definitivo se asigna al final: un .sql siempre es un respaldo completo.
    $hash = (Get-FileHash -LiteralPath $partial -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath "$backup.sha256" -Value "$hash  $name.sql" -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $directory "$name.manifest.txt") -Value $manifest -Encoding UTF8
    Move-Item -LiteralPath $partial -Destination $backup
}
finally {
    if (Test-Path -LiteralPath $partial) { Remove-Item -LiteralPath $partial }
    docker compose @source exec -T mysql rm -f $remote
}

$size = (Get-Item -LiteralPath $backup).Length / 1MB
Write-Host ('PASS - Respaldo creado: {0} ({1:N2} MB)' -f $backup, $size)
