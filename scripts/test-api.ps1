$ErrorActionPreference = 'Stop'
$base = 'http://127.0.0.1:8080/api'
function Send($method,$path,$body) {
    Invoke-RestMethod -Uri "$base$path" -Method $method -ContentType 'application/json' -Body ($body | ConvertTo-Json -Compress)
}
function Assert($condition,$message){ if(-not $condition){throw $message} }
$uuid = [guid]::NewGuid().ToString('N')
$u = Send Post '/usuarios' @{tipoDocumento='CC';numeroDocumento=$uuid.Substring(0,25);nombres='API Test';apellidos='Demo';correo="api-$uuid@example.invalid"}
$uid = $u.id
Assert ($uid -gt 0) 'Usuario no creado'
Assert ((Invoke-RestMethod "$base/usuarios/$uid").id -eq $uid) 'GET usuario fallo'
$u = Send Put "/usuarios/$uid" @{tipoDocumento='CC';numeroDocumento=$uuid.Substring(0,25);nombres='API Updated';apellidos='Demo';correo="api-$uuid@example.invalid"}
Assert ($u.nombres -eq 'API Updated') 'PUT usuario fallo'
Invoke-RestMethod -Method Delete -Uri "$base/usuarios/$uid" | Out-Null
$usuarios = Invoke-RestMethod "$base/usuarios"
$tipos = Invoke-RestMethod "$base/tipos-tarjeta"
$tipo = $tipos | Where-Object codigo -eq 'DEMO-BASICA' | Select-Object -First 1
$puntos = Invoke-RestMethod "$base/puntos-recarga"
$punto = $puntos | Select-Object -First 1
$paradas = Invoke-RestMethod "$base/paradas"
$parada = $paradas | Where-Object codigo -eq 'DEMO-P01' | Select-Object -First 1
$rutas = Invoke-RestMethod "$base/rutas"
$ruta = $rutas | Where-Object codigo -eq 'DEMO-R01' | Select-Object -First 1
Assert ($tipo.id -and $punto.id -and $parada.id -and $ruta.id) 'Catalogos incompletos'
$t = Send Post '/tarjetas' @{numero="API-$uuid";tipoTarjetaId=$tipo.id}
$tid = $t.id
Assert ($t.saldo -eq 0) 'Saldo inicial incorrecto'
$rec = Send Post '/recargas' @{tarjetaId=$tid;puntoRecargaId=$punto.id;monto=4000}
$payload = @{tarjetaId=$tid;paradaId=$parada.id;rutaId=$ruta.id}
$v = Send Post '/validaciones' $payload
Assert ($v.valor_cobrado -eq 3200) 'Cobro pleno incorrecto'
$v = Send Post '/validaciones' $payload
Assert ($v.tipo_cobro -eq 'TRANSBORDO' -and $v.valor_cobrado -eq 0) 'Transbordo incorrecto'
$rejected = $false
try { Send Post '/validaciones' $payload | Out-Null }
catch { if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -eq 422){$rejected=$true}else{throw} }
Assert $rejected 'No se rechazo el saldo insuficiente'
$saldo = Invoke-RestMethod "$base/tarjetas/$tid/saldo"
Assert ($saldo.saldo -eq 800) 'Saldo final incorrecto'
$mov = Invoke-RestMethod "$base/tarjetas/$tid/movimientos"
Assert ($mov.Count -eq 3) 'Cantidad de movimientos incorrecta'
$tarjetas = Invoke-RestMethod "$base/tarjetas"
$demanda = Invoke-RestMethod "$base/analitica/demanda?dia=2026-11-28&limite=10"
Assert ($demanda.Count -eq 10) 'Consulta de demanda fallo'
$tipoCobro = Send Post '/tarifas/tipo-cobro' @{fechaAnterior='2026-11-28T07:00:00';tipoAnterior='PLENO';fecha='2026-11-28T07:10:00';ventanaMin=60}
Assert ($tipoCobro.tipo_cobro -eq 'TRANSBORDO') 'Funcion tipo cobro fallo'
$valor = Send Post '/tarifas/valor-cobro' @{pleno=3200;transbordo=0;tipo='TRANSBORDO'}
Assert ($valor.valor_cobrado -eq 0) 'Funcion valor cobro fallo'
Write-Host "PASS - API REST; tarjeta de prueba $tid; saldo $($saldo.saldo); movimientos $($mov.Count)" -ForegroundColor Green
