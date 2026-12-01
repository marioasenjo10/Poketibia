# Descarga los sprites (Tibia.spr, que no va en git por su tamano) desde una Release de GitHub y los
# coloca en su sitio. Ejecutalo despues de hacer git clone, desde la raiz del proyecto:
#
#   powershell -ExecutionPolicy Bypass -File .\descargar.ps1
#
# Si cambian los sprites: sube el Tibia.spr nuevo a una Release nueva, cambia $Tag y pon en $Sha256
# el resultado de:  (Get-FileHash .\bases\pokedashpota1.0_client\data\things\1098\Tibia.spr).Hash

$Repo   = "marioasenjo10/Poketibia"
$Tag    = "datos-v3"
$Nombre = "Tibia.spr"
$Sha256 = "3F76DB61F24E25ECB63C98566CB1BAF3D891B0078264BA1C1C69C1865512D21B"

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"   # con la barra, PowerShell 5.1 descarga muchisimo mas lento
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$carpeta = Join-Path $PSScriptRoot "bases\pokedashpota1.0_client\data\things\1098"
$ruta = Join-Path $carpeta $Nombre
$temporal = "$ruta.descargando"

if (Test-Path $ruta) {
    if ((Get-FileHash $ruta -Algorithm SHA256).Hash -eq $Sha256) {
        Write-Host "Ya tienes los sprites de la release $Tag." -ForegroundColor Green
        exit 0
    }
    # hay una version anterior: se guarda a un lado (no se borra) y se baja la nueva
    Write-Host "Tienes unos sprites anteriores: se guardan como $Nombre.anterior y se descargan los de $Tag." -ForegroundColor Yellow
    Move-Item $ruta "$ruta.anterior" -Force
}

New-Item -ItemType Directory -Force -Path $carpeta | Out-Null
$url = "https://github.com/$Repo/releases/download/$Tag/$Nombre"
Write-Host "Descargando $Nombre (unos 465 MB, puede tardar) ..."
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
Move-Item $temporal $ruta

Write-Host "Listo. Ahora importa schema.sql en MySQL y arranca el servidor (mira SETUP.md)." -ForegroundColor Green
