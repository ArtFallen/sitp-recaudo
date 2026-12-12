<#
.SYNOPSIS
    Restaura un respaldo en una instancia local separada y verifica su contenido.
.DESCRIPTION
    Usa compose.restore.yaml: proyecto sitp-restore, volumen y puerto propios. Nunca
    escribe en la base principal. Comprueba la huella SHA-256 antes de restaurar y, al
    terminar, compara la base restaurada con el manifiesto creado por backup.ps1.
    Solo debe usarse con respaldos propios: un archivo .sql se ejecuta como root.
.PARAMETER BackupFile
    Ruta del archivo .sql. Debe conservar a su lado los archivos .sha256 y .manifest.txt.
.PARAMETER Port
    Puerto local de la instancia restaurada. Por defecto, 3308.
.PARAMETER Recreate
    Elimina primero la instancia de restauracion anterior y su volumen. Pide confirmacion.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts/restore.ps1 -BackupFile backups/ARCHIVO.sql
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)] [string] $BackupFile,
    [ValidateRange(1024, 65535)] [int] $Port = 3308,
    [switch] $Recreate
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'backup-common.ps1')

# -p fija el proyecto aunque exista COMPOSE_PROJECT_NAME: garantiza otro contenedor y volumen.
$target = @('-p', 'sitp-restore', '--project-directory', $RepoRoot,
            '-f', (Join-Path $RepoRoot 'compose.restore.yaml'))
$remote = '/tmp/restore.sql'

# 1. Validar los archivos antes de crear o modificar algo.
if ($Port -eq 3307) { throw 'El puerto 3307 pertenece a la base principal. Elegir otro.' }
if (-not (Test-Path -LiteralPath $BackupFile -PathType Leaf)) { throw "No existe el respaldo: $BackupFile" }
$backup = (Resolve-Path -LiteralPath $BackupFile).ProviderPath
if ([IO.Path]::GetExtension($backup) -ne '.sql') { throw 'El respaldo debe ser un archivo .sql' }
$hashFile = "$backup.sha256"
$manifestFile = [IO.Path]::ChangeExtension($backup, '.manifest.txt')
foreach ($file in $hashFile, $manifestFile) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Falta el archivo de verificacion: $file" }
}
$expectedHash = ((Get-Content -LiteralPath $hashFile -TotalCount 1) -split '\s+')[0]
if ((Get-FileHash -LiteralPath $backup -Algorithm SHA256).Hash -ne $expectedHash) {
    throw 'La huella SHA-256 no coincide: el respaldo esta danado o fue modificado.'
}
Write-Host 'Huella SHA-256 correcta.'

Assert-Prerequisites
$previousPort = $env:RESTORE_PORT
$env:RESTORE_PORT = "$Port"
try {
    # 2. Preparar la instancia separada.
    if ($Recreate) {
        if (-not $PSCmdlet.ShouldProcess('instancia sitp-restore y su volumen', 'Eliminar')) { return }
        Invoke-Compose -Project $target -Arguments @('down', '-v') `
            -ErrorMessage 'No se pudo eliminar la instancia de restauracion'
    }
    Write-Host "Iniciando la instancia de restauracion en 127.0.0.1:$Port..."
    Invoke-Compose -Project $target -Arguments @('up', '-d', '--wait') `
        -ErrorMessage 'La instancia de restauracion no inicio'

    $countTables = 'mysql -u root -N -B -e ' +
        "'SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = DATABASE()' sitp_recaudo"
    $tables = Invoke-InMySqlContainer -Project $target -Command $countTables `
        -ErrorMessage 'No se pudo consultar la instancia de restauracion'
    if ([int] "$tables" -ne 0) {
        throw 'La instancia de restauracion ya contiene datos. Usar -Recreate para reemplazarla.'
    }

    # 3. Restaurar. El cliente se detiene en el primer error SQL.
    Write-Host 'Restaurando...'
    Invoke-Compose -Project $target -Arguments @('cp', $backup, "mysql:$remote") `
        -ErrorMessage 'No se pudo copiar el respaldo al contenedor' | Out-Null
    Invoke-InMySqlContainer -Project $target `
        -Command "mysql -u root --default-character-set=utf8mb4 sitp_recaudo < $remote" `
        -ErrorMessage 'La restauracion fallo; la copia quedo incompleta. Repetir con -Recreate'
    docker compose @target exec -T mysql rm -f $remote

    # 4. Comparar con el contenido registrado al crear el respaldo.
    Write-Host 'Verificando contenido...'
    $expected = @(Get-Content -LiteralPath $manifestFile -Encoding UTF8)
    $actual = @(Get-DatabaseManifest -Project $target)
    $differences = @(Compare-Object -ReferenceObject $expected -DifferenceObject $actual)
    if ($differences.Count -gt 0) {
        $differences | Format-Table -AutoSize | Out-String | Write-Host
        throw 'La base restaurada no coincide con el manifiesto del respaldo.'
    }
    $actual | Where-Object { $_ -match '^(FILAS|TOTAL|seccion\tsaldo)' } | Write-Host
    Write-Host "PASS - Restauracion verificada en 127.0.0.1:$Port; la base principal no se modifico."
}
finally {
    $env:RESTORE_PORT = $previousPort
}
