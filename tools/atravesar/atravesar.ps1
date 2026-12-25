# Parche del servidor: se puede atravesar a los Pokemon de los jugadores en todas partes, y a los jugadores
# en zona protegida a la primera. Los salvajes y los NPC siguen bloqueando.
# Toca Player::canWalkthrough (la regla) y Player::canWalkthroughEx (el aviso al cliente).
# Se puede ejecutar con el servidor abierto: vale al reiniciarlo.
param([switch]$Quitar)
$ErrorActionPreference = 'Stop'
$exe = Join-Path (Split-Path (Split-Path $PSScriptRoot)) 'bases\pokedashpota1.0\pokedashpota_win64.exe'
$log = Join-Path $PSScriptRoot 'atravesar.log'
function Say($t) { Write-Host $t; Add-Content $log ((Get-Date -Format 's') + ' ' + $t) }
function Hex($h) { ,[byte[]](0..($h.Length / 2 - 1) | ForEach-Object { [Convert]::ToByte($h.Substring($_ * 2, 2), 16) }) }
# posicion en el archivo, original, parcheado
$changes = @(
    @(0x1A44F1, '0f848e000000', '0f84392f0500'),
    @(0x1A4565, 'e8e602e6ff', 'eb65909090'),
    @(0x1AA178, '488b02488bcaff5008', 'e9e3d2040090909090'),
    @(0x1F7430, '00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000', '488b4b704885c90f8448d1faff488b01ff50084885c00f8439d1faffe97bd1faffcccccccccccccccccccccccccccccc4889542420488b02488bcaff50084885c00f85142dfbff488b4c2420488b49704885c9740e488b01ff50084885c00f95c0eb0233c04883c428c3cccccccccccc')
)
try {
    $data = [IO.File]::ReadAllBytes($exe)
    $on = 0; $off = 0
    foreach ($c in $changes) {
        $now = [BitConverter]::ToString($data, $c[0], $c[1].Length / 2).Replace('-', '').ToLower()
        if ($now -eq $c[1]) { $off++ } elseif ($now -eq $c[2]) { $on++ } else { throw 'El ejecutable no es el esperado: no se toca.' }
        $new = Hex $(if ($Quitar) { $c[1] } else { $c[2] })
        [Array]::Copy($new, 0, $data, $c[0], $new.Length)
    }
    if (($Quitar -and $on -eq 0) -or (-not $Quitar -and $off -eq 0)) { Say 'Ya estaba asi, no se cambia nada.'; return }
    # Windows no deja sobrescribir un programa abierto, pero si renombrarlo
    $old = "$exe.antes-atravesar.bak"; $n = 1
    while (Test-Path -LiteralPath $old) { $n++; $old = "$exe.antes-atravesar$n.bak" }
    [IO.File]::Move($exe, $old)
    try { [IO.File]::WriteAllBytes($exe, $data) }
    catch { if (Test-Path -LiteralPath $exe) { Remove-Item -LiteralPath $exe }; [IO.File]::Move($old, $exe); throw }
    Say ("Parche " + $(if ($Quitar) { 'quitado' } else { 'aplicado' }) + ". Copia anterior: " + (Split-Path $old -Leaf) + ". Reinicia el servidor.")
} catch { Say ('ERROR: ' + $_.Exception.Message) }
