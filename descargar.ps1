# Descarga los sprites (Tibia.spr, que no va en git por su tamano) desde una Release de GitHub y los
# coloca en su sitio. Ejecutalo despues de hacer git clone, desde la raiz del proyecto:
#
#   powershell -ExecutionPolicy Bypass -File .\descargar.ps1
#
# Baja Tibia.spr.zip y lo descomprime solo. Si esa Release no tiene el zip, baja Tibia.spr entero.
# Si cambian los sprites: sube el Tibia.spr nuevo a una Release nueva, cambia $Tag y pon en $Sha256
# el resultado de:  (Get-FileHash .\bases\pokedashpota1.0_client\data\things\1098\Tibia.spr).Hash
# y sube tambien el zip (backups\subir-zip.bat).

$Repo   = "marioasenjo10/Poketibia"
$Tag    = "datos-v6"
$Nombre = "Tibia.spr"
$Sha256 = "DADCBF27215468B0EBCD89AC2F42A6657E3C847E77D70177EE293678427AF570"

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"   # con la barra, PowerShell 5.1 descarga muchisimo mas lento
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$carpeta = Join-Path $PSScriptRoot "bases\pokedashpota1.0_client\data\things\1098"
$ruta = Join-Path $carpeta $Nombre
$temporal = "$ruta.descargando"
$zip = "$ruta.zip.descargando"
$url = "https://github.com/$Repo/releases/download/$Tag/$Nombre"

if ((Test-Path $ruta) -and (Get-FileHash $ruta -Algorithm SHA256).Hash -eq $Sha256) {
    Write-Host "Ya tienes los sprites de la release $Tag." -ForegroundColor Green
    exit 0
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
$listo = $false
Write-Host "Descargando $Nombre comprimido (unos 300 MB, puede tardar) ..."
try {
    Invoke-WebRequest -Uri "$url.zip" -OutFile $zip -UseBasicParsing
    Write-Host "Descomprimiendo ..."
    Descomprimir $zip $temporal
    $listo = (Get-FileHash $temporal -Algorithm SHA256).Hash -eq $Sha256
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
    if ((Get-FileHash $temporal -Algorithm SHA256).Hash -ne $Sha256) {
        Remove-Item $temporal
        Write-Host "El archivo descargado esta incompleto o no es el esperado. Vuelve a intentarlo." -ForegroundColor Red
        exit 1
    }
}

if (Test-Path $ruta) {
    # la version anterior se guarda a un lado (no se borra), y solo cuando la nueva ya esta comprobada
    Write-Host "Tus sprites anteriores se guardan como $Nombre.anterior." -ForegroundColor Yellow
    Move-Item $ruta "$ruta.anterior" -Force
}
Move-Item $temporal $ruta

Write-Host "Listo. Ahora importa schema.sql en MySQL y arranca el servidor (mira SETUP.md)." -ForegroundColor Green
