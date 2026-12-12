# Funciones compartidas por backup.ps1 y restore.ps1. No se ejecuta directamente.

$script:RepoRoot = Split-Path -Parent $PSScriptRoot
$script:ManifestSql = Join-Path $RepoRoot 'database/tests/13_manifiesto_respaldo.sql'

function Assert-Prerequisites {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        throw 'No se encontro Docker. Instalar Docker Desktop.'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $RepoRoot '.env'))) {
        throw 'Falta el archivo .env. Copiar .env.example y definir las contrasenas.'
    }
    docker info --format '{{.ServerVersion}}' | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Docker no responde. Iniciar Docker Desktop.' }
}

# Ejecuta docker compose y convierte cualquier codigo de salida distinto de 0 en un error.
function Invoke-Compose {
    param(
        [Parameter(Mandatory)] [string[]] $Project,
        [Parameter(Mandatory)] [string[]] $Arguments,
        [Parameter(Mandatory)] [string] $ErrorMessage
    )
    docker compose --progress quiet @Project @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$ErrorMessage (codigo $LASTEXITCODE)" }
}

# Ejecuta una orden dentro del contenedor como root de MySQL. La contrasena se lee de una
# variable del propio contenedor: no aparece en los argumentos, la consola ni el historial.
function Invoke-InMySqlContainer {
    param(
        [Parameter(Mandatory)] [string[]] $Project,
        [Parameter(Mandatory)] [string] $Command,
        [Parameter(Mandatory)] [string] $ErrorMessage
    )
    Invoke-Compose -Project $Project -ErrorMessage $ErrorMessage -Arguments @(
        'exec', '-T', 'mysql', 'sh', '-c', ('MYSQL_PWD=$MYSQL_ROOT_PASSWORD ' + $Command)
    )
}

# Devuelve el manifiesto (objetos, filas, sumas de verificacion y totales) de una instancia.
function Get-DatabaseManifest {
    param([Parameter(Mandatory)] [string[]] $Project)
    $remote = '/tmp/13_manifiesto_respaldo.sql'
    Invoke-Compose -Project $Project -Arguments @('cp', $ManifestSql, "mysql:$remote") `
        -ErrorMessage 'No se pudo copiar el script de manifiesto' | Out-Null
    Invoke-InMySqlContainer -Project $Project `
        -Command "mysql -u root --default-character-set=utf8mb4 --batch < $remote" `
        -ErrorMessage 'No se pudo generar el manifiesto'
}
