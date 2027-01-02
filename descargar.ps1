# Descarga los sprites (Tibia.spr, que no va en git por su tamano) desde una Release de GitHub y los
# coloca en su sitio. No hace falta ejecutarlo a mano: lo llaman instalar.bat (la primera vez), cada
# git pull (.githooks) y jugar.bat. A mano, desde la raiz del proyecto:
#
#   powershell -ExecutionPolicy Bypass -File .\descargar.ps1
#
#   -Auto     solo cambia los sprites que bajo este mismo script; si los has editado tu, no los toca
#   -Forzar   pone los publicados aunque este PC sea el que los edita (existe Tibia.spr.base)
#
# Baja Tibia.spr.zip y lo descomprime solo. Si esa Release no tiene el zip, baja Tibia.spr entero.
# $Tag y $Sha256 los cambia backups\subir.bat al publicar sprites nuevos.
param([switch]$Auto, [switch]$Forzar)

$Repo   = "marioasenjo10/Poketibia"
$Tag    = "datos-v16"
$Nombre = "Tibia.spr"
$Sha256 = "3F60A91C918076CF04CA3C9890B6A722728A9C21335304BE429A2BC234F831CF"

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"   # con la barra, PowerShell 5.1 descarga muchisimo mas lento
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$carpeta = Join-Path $PSScriptRoot "bases\pokedashpota1.0_client\data\things\1098"
$ruta = Join-Path $carpeta $Nombre
$temporal = "$ruta.descargando"
$zip = "$ruta.zip.descargando"
$marca = "$ruta.version"      # que version puso este script: huella, tamano y fecha del archivo
$url = "https://github.com/$Repo/releases/download/$Tag/$Nombre"

function Huella($archivo) { (Get-FileHash $archivo -Algorithm SHA256).Hash }
function Sello { $f = Get-Item $ruta; "$($f.Length) $($f.LastWriteTimeUtc.Ticks)" }
function Marcar { [IO.File]::WriteAllLines($marca, [string[]]@($Sha256, (Sello))) }

if ((Test-Path "$ruta.base") -and (Test-Path $ruta) -and -not $Forzar) {
    if (-not $Auto) { Write-Host "En este PC se editan los sprites (existe $Nombre.base): no los toco. Para poner los publicados usa -Forzar." -ForegroundColor Yellow }
    exit 0
}

if (Test-Path $ruta) {
    $puesta = ""; $selloPuesto = ""
    if (Test-Path $marca) {
        $lineas = @([IO.File]::ReadAllLines($marca))
        if ($lineas.Count -ge 2) { $puesta = $lineas[0]; $selloPuesto = $lineas[1] }
    }
    $sinTocar = $puesta -and ($selloPuesto -eq (Sello))
    if ($sinTocar -and $puesta -eq $Sha256) {
        if (-not $Auto) { Write-Host "Ya tienes los sprites de la release $Tag." -ForegroundColor Green }
        exit 0
    }
    if (-not $sinTocar) {
        $actual = Huella $ruta
        if ($actual -eq $Sha256) {
            Marcar
            Write-Host "Ya tienes los sprites de la release $Tag." -ForegroundColor Green
            exit 0
        }
        if ($Auto -and $actual -ne $puesta) {
            Write-Host "Tus sprites no son los de ninguna descarga (los has editado o son de antes): no los toco." -ForegroundColor Yellow
            Write-Host "Para poner los publicados ($Tag) ejecuta instalar.bat; los tuyos se guardan como $Nombre.anterior." -ForegroundColor Yellow
            exit 0
        }
    }
}

if (Get-Process -Name "pokedash_*" -ErrorAction SilentlyContinue) {
    Write-Host "Hay sprites nuevos ($Tag), pero el juego esta abierto. Cierralo y abre jugar.bat: se bajan solos." -ForegroundColor Yellow
    exit 1
}

function Descomprimir($origen, $destino) {
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $z = [IO.Compression.ZipFile]::OpenRead($origen)
    try {
        $dentro = $z.GetEntry($Nombre)
        if (-not $dentro) { throw "el zip no trae $Nombre" }
        $lee = $dentro.Open(); $escribe = [IO.File]::Create($destino)
        try { $lee.CopyTo($escribe) } finally { $escribe.Close(); $lee.Close() }
    } finally { $z.Dispose() }
}

New-Item -ItemType Directory -Force -Path $carpeta | Out-Null

# para que git pull y jugar.bat no descarguen a la vez
try { $turno = [IO.File]::Open("$ruta.turno", "OpenOrCreate", "ReadWrite", "None") } catch {
    Write-Host "Ya se estan descargando los sprites en otra ventana. Espera a que termine." -ForegroundColor Yellow
    exit 1
}

$listo = $false
Write-Host "Descargando los sprites nuevos ($Tag), unos 300 MB. Puede tardar ..."
try {
    Invoke-WebRequest -Uri "$url.zip" -OutFile $zip -UseBasicParsing
    Write-Host "Descomprimiendo ..."
    Descomprimir $zip $temporal
    $listo = (Huella $temporal) -eq $Sha256
    if (-not $listo) { Write-Host "El zip no trae los sprites esperados." -ForegroundColor Yellow }
} catch {
    Write-Host "No se pudo usar el zip: $($_.Exception.Message)" -ForegroundColor Yellow
}
Remove-Item $zip -ErrorAction SilentlyContinue

if (-not $listo) {
    Write-Host "Descargando $Nombre sin comprimir (unos 920 MB, puede tardar) ..."
    try {
        Invoke-WebRequest -Uri $url -OutFile $temporal -UseBasicParsing
    } catch {
        Remove-Item $temporal -ErrorAction SilentlyContinue
        Write-Host "No se pudo descargar: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "Comprueba que existe la release '$Tag' con el archivo $Nombre en https://github.com/$Repo/releases"
        exit 1
    }
    if ((Huella $temporal) -ne $Sha256) {
        Remove-Item $temporal
        Write-Host "El archivo descargado esta incompleto o no es el esperado. Vuelve a intentarlo." -ForegroundColor Red
        exit 1
    }
}

try {
    if (Test-Path $ruta) {
        # la version anterior se guarda a un lado (no se borra), y solo cuando la nueva ya esta comprobada
        Write-Host "Tus sprites anteriores se guardan como $Nombre.anterior." -ForegroundColor Yellow
        Move-Item $ruta "$ruta.anterior" -Force
    }
    Move-Item $temporal $ruta
} catch {
    if (-not (Test-Path $ruta) -and (Test-Path "$ruta.anterior")) { Move-Item "$ruta.anterior" $ruta }
    Remove-Item $temporal -ErrorAction SilentlyContinue
    Write-Host "No se pudieron cambiar los sprites (esta abierto el juego?): $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
Marcar

Write-Host "Sprites listos ($Tag)." -ForegroundColor Green
exit 0
