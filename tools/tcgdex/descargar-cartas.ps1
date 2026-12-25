# Baja la coleccion 151 (sv03.5) de TCGdex en espanol y genera los datos de las cartas para el
# servidor y el cliente, mas las imagenes (low, 245x337: unos 25 MB). Con -Grandes baja tambien las de 600x825.
#
# Uso (desde la raiz del repo):
#   doble clic en tools\tcgdex\descargar-cartas.bat
# Se puede volver a lanzar: las imagenes que ya estan no se vuelven a bajar.

param(
	[string]$Repo = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path,
	[string]$Lang = "es",
	[string]$SetId = "sv03.5",
	[switch]$Grandes
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue" # con la barra, Windows PowerShell baja mucho mas lento
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$api = "https://api.tcgdex.net/v2/$Lang"
$serverData = Join-Path $Repo "bases\pokedashpota1.0\data\lib\core\tcgcards_data.lua"
$clientModule = Join-Path $Repo "bases\pokedashpota1.0_client\modules\game_tcgcards"
$clientData = Join-Path $clientModule "cards_data.lua"
$lowDir = Join-Path $clientModule "cards\low"
$highDir = Join-Path $clientModule "cards\high"
New-Item -ItemType Directory -Force -Path $lowDir | Out-Null
if ($Grandes) { New-Item -ItemType Directory -Force -Path $highDir | Out-Null }

$i_ = [string][char]0x00ED; $a_ = [string][char]0x00E1; $o_ = [string][char]0x00F3
$energia = @{ G = "Planta"; R = "Fuego"; W = "Agua"; L = "Rayo"; P = "Ps${i_}quica"; F = "Lucha"; D = "Oscura"; M = "Met${a_}lica"; N = "Drag${o_}n"; C = "Incolora" }

# el juego usa latin-1: se quedan las tildes y se cambian los simbolos que no existen ahi
function Clean([object]$value) {
	if ($null -eq $value) { return "" }
	$s = [string]$value
	$s = $s.Replace([string][char]0x2640, " (H)").Replace([string][char]0x2642, " (M)")
	$s = $s.Replace([string][char]0x2019, "'").Replace([string][char]0x2018, "'").Replace([string][char]0x00D7, "x")
	$s = $s.Replace([string][char]0x201C, "'").Replace([string][char]0x201D, "'").Replace([string][char]0x2013, "-").Replace([string][char]0x2212, "-")
	# simbolos de energia dentro de los textos: {L} -> Rayo
	foreach ($k in $energia.Keys) { $s = $s.Replace("{$k}", $energia[$k]) }
	$sb = New-Object Text.StringBuilder
	foreach ($ch in $s.ToCharArray()) {
		if ([int]$ch -lt 128 -or ([int]$ch -ge 160 -and [int]$ch -lt 256)) { [void]$sb.Append($ch) }
	}
	return $sb.ToString().Trim()
}

function LuaStr([object]$value) {
	$s = Clean $value
	$s = $s.Replace("\", "\\").Replace('"', '\"').Replace("`r", "").Replace("`n", "\n")
	return '"' + $s + '"'
}

function Get-Json([string]$url) {
	for ($try = 1; $try -le 4; $try++) {
		# WebClient en UTF-8: Invoke-RestMethod de Windows PowerShell 5 rompe las tildes si el servidor no dice la codificacion
		try {
			$wc = New-Object Net.WebClient
			$wc.Encoding = [Text.Encoding]::UTF8
			return ($wc.DownloadString($url) | ConvertFrom-Json)
		}
		catch { if ($try -eq 4) { throw }; Start-Sleep -Seconds (2 * $try) }
	}
}

function Get-File([string]$url, [string]$path) {
	if ((Test-Path $path) -and (Get-Item $path).Length -gt 1000) { return }
	for ($try = 1; $try -le 4; $try++) {
		try { Invoke-WebRequest -Uri $url -OutFile $path -TimeoutSec 60 -UseBasicParsing; return }
		catch { if ($try -eq 4) { Write-Warning "No se pudo bajar $url"; return }; Start-Sleep -Seconds (2 * $try) }
	}
}

# TCGdex da los PNG entrelazados y con paleta, y el cliente del juego los pinta como ruido:
# se guardan otra vez en RGBA normal. Byte 25 = tipo de color (6 es RGBA), byte 28 = entrelazado.
Add-Type -AssemblyName System.Drawing
function Convert-Png([string]$path) {
	if (-not (Test-Path $path)) { return $false }
	$bytes = [IO.File]::ReadAllBytes($path)
	if ($bytes.Length -lt 33 -or ($bytes[25] -eq 6 -and $bytes[28] -eq 0)) { return $false }
	$stream = New-Object IO.MemoryStream(,$bytes)
	$source = New-Object Drawing.Bitmap($stream)
	$copy = New-Object Drawing.Bitmap($source.Width, $source.Height, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
	$copy.SetResolution($source.HorizontalResolution, $source.VerticalResolution)
	$g = [Drawing.Graphics]::FromImage($copy)
	$g.CompositingMode = [Drawing.Drawing2D.CompositingMode]::SourceCopy
	$g.DrawImage($source, 0, 0, $source.Width, $source.Height)
	$g.Dispose(); $source.Dispose(); $stream.Dispose()
	$copy.Save($path, [Drawing.Imaging.ImageFormat]::Png)
	$copy.Dispose()
	return $true
}

Write-Host "Leyendo la coleccion $SetId..."
$set = Get-Json "$api/sets/$SetId"
$lines = New-Object Collections.Generic.List[string]
$lines.Add("-- GENERADO por tools/tcgdex/descargar-cartas.ps1 desde TCGdex ($Lang, $SetId). No editar a mano.")
$lines.Add("tcgCardSet = {id = " + (LuaStr $set.id) + ", name = " + (LuaStr $set.name) + ", official = " + $set.cardCount.official + ", total = " + $set.cardCount.total + "}")
$lines.Add("tcgCards = {")

$i = 0
foreach ($brief in $set.cards) {
	$i++
	$n = [int]$brief.localId
	$card = Get-Json "$api/cards/$($brief.id)"
	Write-Host ("[{0}/{1}] {2}" -f $i, $set.cards.Count, $card.name)

	$f = New-Object Collections.Generic.List[string]
	$f.Add("id = " + (LuaStr $card.id))
	$f.Add("name = " + (LuaStr $card.name))
	$f.Add("category = " + (LuaStr $card.category))
	# TCGdex no tiene traducida esta rareza
	$rarity = if ($card.rarity -eq "Uncommon") { "Infrecuente" } else { $card.rarity }
	$f.Add("rarity = " + (LuaStr $rarity))
	$f.Add("illustrator = " + (LuaStr $card.illustrator))
	if ($card.dexId) { $f.Add("dex = " + [int]$card.dexId[0]) }
	if ($card.hp) { $f.Add("hp = " + [int]$card.hp) }
	if ($card.types) { $f.Add("types = {" + (($card.types | ForEach-Object { LuaStr $_ }) -join ", ") + "}") }
	if ($card.stage) { $f.Add("stage = " + (LuaStr $card.stage)) }
	if ($card.suffix) { $f.Add("suffix = " + (LuaStr $card.suffix)) }
	if ($card.evolveFrom) { $f.Add("evolveFrom = " + (LuaStr $card.evolveFrom)) }
	if ($card.trainerType) { $f.Add("trainerType = " + (LuaStr $card.trainerType)) }
	if ($card.effect) { $f.Add("effect = " + (LuaStr $card.effect)) }
	if ($null -ne $card.retreat) { $f.Add("retreat = " + [int]$card.retreat) }
	if ($card.weaknesses) {
		$f.Add("weakness = " + (LuaStr (($card.weaknesses | ForEach-Object { "$($_.type) $($_.value)" }) -join ", ")))
	}
	if ($card.resistances) {
		$f.Add("resistance = " + (LuaStr (($card.resistances | ForEach-Object { "$($_.type) $($_.value)" }) -join ", ")))
	}
	if ($card.attacks) {
		$attacks = foreach ($a in $card.attacks) {
			$cost = ($a.cost | ForEach-Object { LuaStr $_ }) -join ", "
			"{name = " + (LuaStr $a.name) + ", cost = {" + $cost + "}, damage = " + (LuaStr $a.damage) + ", effect = " + (LuaStr $a.effect) + "}"
		}
		$f.Add("attacks = {" + ($attacks -join ", ") + "}")
	}
	if ($card.abilities) {
		$abilities = foreach ($a in $card.abilities) { "{name = " + (LuaStr $a.name) + ", effect = " + (LuaStr $a.effect) + "}" }
		$f.Add("abilities = {" + ($abilities -join ", ") + "}")
	}
	$lines.Add("`t[$n] = {" + ($f -join ", ") + "},")

	$num = "{0:D3}" -f $n
	Get-File "$($card.image)/low.png" (Join-Path $lowDir "$num.png")
	if ($Grandes) { Get-File "$($card.image)/high.png" (Join-Path $highDir "$num.png") }
}
$lines.Add("}")

$latin1 = [Text.Encoding]::GetEncoding(28591)
$text = ($lines -join "`n") + "`n"
[IO.File]::WriteAllText($serverData, $text, $latin1)
[IO.File]::WriteAllText($clientData, $text, $latin1)
$convertidas = 0
foreach ($dir in @($lowDir, $highDir)) {
	if (Test-Path $dir) {
		Get-ChildItem $dir -Filter *.png | ForEach-Object { if (Convert-Png $_.FullName) { $convertidas++ } }
	}
}
Write-Host "Imagenes adaptadas al cliente: $convertidas"
$faltan = $set.cards.Count - @(Get-ChildItem $lowDir -Filter *.png).Count
if ($faltan -gt 0) { Write-Warning "Faltan $faltan imagenes: vuelve a lanzarlo y baja solo las que no estan." }
Write-Host "Listo: $($set.cards.Count) cartas."
Write-Host "  $serverData"
Write-Host "  $clientData"
Write-Host "  imagenes en $clientModule\cards"
