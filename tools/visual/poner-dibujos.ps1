# Pone los dibujos nuevos (suelos, agua, bordes, plantas, entrenadores, bicis y monturas) en el cliente. Con el cliente cerrado. Se puede repetir.
# Con -SinEntrenadores deja el mapa nuevo pero los entrenadores y bicis de antes. Con -Quitar vuelve todo a lo de antes.
param([switch]$Quitar, [switch]$SinEntrenadores)
$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'poner-dibujos.log'
try {
	$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
	$c = "$root\bases\pokedashpota1.0_client\data\things\1098"
	$copia = "$c\Tibia.dat.antes-dibujos"
	$monturas = "$root\bases\pokedashpota1.0\data\lib\core\ridelooks_datos.lua"; $sinMonturas = "RIDER_LOOKS = {}`r`nMOUNT_SEATS = {}`r`n"
	if (Get-Process -Name 'pokedash_*' -ErrorAction SilentlyContinue) { throw 'Cierra antes el cliente del juego.' }
	if ($Quitar) {
		if (-not (Test-Path $copia)) { throw 'No hay copia: los dibujos nuevos no estan puestos.' }
		$a = [IO.File]::ReadAllBytes("$c\Tibia.dat")[4..11] -join ','; $b = [IO.File]::ReadAllBytes($copia)[4..11] -join ','
		if ($a -ne $b) { throw 'Despues se han anadido objetos al cliente: la copia ya no sirve para volver atras.' }
		Copy-Item $copia "$c\Tibia.dat" -Force
		[IO.File]::WriteAllText($monturas, $sinMonturas)
		'OK: vuelven los dibujos de antes. Reinicia el servidor.' | Tee-Object -FilePath $log
	} else {
		Add-Type -Path "$root\tools\pokeassets\Otb.cs", "$root\tools\pokeassets\Things.cs", "$PSScriptRoot\DibujosMapa.cs" -ReferencedAssemblies System.Drawing, System.Core
		$tmp = Join-Path $env:TEMP 'poketibia-dibujos'
		Expand-Archive -Path "$PSScriptRoot\dibujos.zip" -DestinationPath $tmp -Force
		# los dibujos vienen en tres trozos (dibujos.zip, dibujos2.zip y dibujos3.zip)
		if (Test-Path "$PSScriptRoot\dibujos2.zip") {
			Expand-Archive -Path "$PSScriptRoot\dibujos2.zip" -DestinationPath $tmp -Force
			Expand-Archive -Path "$PSScriptRoot\dibujos3.zip" -DestinationPath $tmp -Force
			$sal = [IO.File]::Create("$tmp\dibujos.bin")
			foreach ($n in 'dibujos.1', 'dibujos.2', 'dibujos.3') { $e = [IO.File]::OpenRead("$tmp\$n"); $e.CopyTo($sal); $e.Close() }
			$sal.Close()
		}
		$r = [DibujosMapa]::Poner("$c\Tibia.dat", "$c\Tibia.spr", "$tmp\dibujos.bin", "$PSScriptRoot\estado.txt", $copia, [bool]$SinEntrenadores)
		# la tabla del servidor va a la par con los dibujos
		if ($SinEntrenadores) { [IO.File]::WriteAllText($monturas, $sinMonturas) } else { Copy-Item "$tmp\ridelooks_datos.lua" $monturas -Force }
		# Cambios en el programa del cliente, solo para los entrenadores y bicis nuevos (copia en .antes-animacion.bak):
		#  - cambia el dibujo de quien camina 6 veces por casilla en vez de 3 (trajes de 32 pasos o mas)
		#  - pone el nombre encima de la cabeza (trajes con desplazamiento 0,4), tambien al ir montado
		#  - pinta cada diagonal del mapa de arriba-derecha a abajo-izquierda, para que la pared de detras no tape la cabeza de quien esta delante
		#  - admite desplazamientos negativos (monturas y jinetes) y coloca al jinete con el suyo, no con el de la montura
		$anim = '8B-C8-B8-56-55-55-55-F7-E9-8B-4F-60-8B-DA-C1-EB-1F-03-DA', '6A-03-59-83-7D-F0-20-7C-02-03-C9-99-F7-F9-8B-D8-8B-4F-60'
		$cero = (@('00') * 43) -join '-'
		$cambios = @{
			'pokedash_OpenGL.exe' = @(
				@(0x2A2863, '2B-73-24', '2B-73-20'), @(0x2A2873, '3B-73-20', '3B-73-24'), @(0x2A28BB, '03-D6', '03-D7'), @(0x2A28C5, '8B-C7', '8B-C6'),
				@(0x27990B, $anim[0], $anim[1]),
				@(0x2A3B3F, 'B9-10-00-00-00-2B-C8-B8-FE-FF-FF-FF-2B-45-DC', 'E9-90-46-0B-00-90-90-90-90-90-90-90-90-90-90'),
				@(0x3581D4, "$cero|6A-10-59-2B-C8-8B-55-DC-85-C0-75-08-83-FA-04-75-03-83-C2-1D-F7-D2-4A-92-E9-5D-B9-F4-FF-00-00-00-00-00-00-00-00-00-00-00-00-00-00", '6A-10-59-8B-55-DC-85-C0-78-12-75-08-83-FA-04-75-03-83-C2-1D-2B-C8-F7-D2-4A-92-EB-0A-6B-C8-0C-83-C1-04-C1-E2-03-92-E9-4F-B9-F4-FF'),
				@(0x2C12A3, '0F-B7-C0', '0F-BF-C0'), @(0x2C12B7, '0F-B7-C0', '0F-BF-C0'),
				@(0x27AEF7, 'F3-0F-10-4D-F8-6A-00-56-8B-14-88-0F-28-D1-6A-00-6A-00-57-66-0F-6E-42-28-0F-5B-C0-6A-00-F3-0F-59-C1-F3-0F-2C-C8-66-0F-6E-42-2C-29-4D-18-8B-CA-0F-5B-C0-F3-0F-59-C1-F3-0F-2C-C0-29-45-1C-8D-45-18-50-E8-93-74-04-00-8D-45-F0-8B-CB-50-8B-03-FF-50-40-66-0F-6E-00-0F-5B-C0-F3-0F-59-45-F8-F3-0F-2C-C8-66-0F-6E-40-04-01-4D-18-8B-CB-0F-5B-C0-F3-0F-59-45-F8-F3-0F-2C-C0-01-45-1C-8B-03-FF-50-3C|8B-14-88-F3-0F-10-55-F8-F3-0F-7E-42-28-66-0F-D6-45-F0-0F-5B-C0-0F-28-CA-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FA-C8-66-0F-D6-4D-18-6A-00-56-6A-00-6A-00-57-6A-00-8D-45-18-50-89-D1-E8-94-74-04-00-8B-03-89-D9-FF-50-3C-F3-0F-7E-45-F0-66-0F-FE-C0-F3-0F-7E-48-28-66-0F-FA-C1-0F-5B-C0-F3-0F-10-4D-F8-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FE-C8-66-0F-D6-4D-18-90', '8B-14-88-F3-0F-10-55-F8-F3-0F-7E-42-28-66-0F-D6-45-F0-0F-5B-C0-0F-28-CA-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FA-C8-66-0F-D6-4D-18-6A-00-56-6A-00-6A-00-57-6A-00-8D-45-18-50-89-D1-E8-94-74-04-00-8B-03-89-D9-FF-50-3C-F3-0F-7E-45-F0-0F-5B-C0-F3-0F-10-4D-F8-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FE-C8-66-0F-D6-4D-18-90-90-90-90-90-90-90-90-90-90-90-90-90-90'))
			'pokedash_DX9.exe' = @(
				@(0x2A2D03, '2B-73-24', '2B-73-20'), @(0x2A2D13, '3B-73-20', '3B-73-24'), @(0x2A2D5B, '03-D6', '03-D7'), @(0x2A2D65, '8B-C7', '8B-C6'),
				@(0x27984B, $anim[0], $anim[1]),
				@(0x2A405F, 'B9-10-00-00-00-2B-C8-B8-FE-FF-FF-FF-2B-45-E4', 'E9-10-3F-0B-00-90-90-90-90-90-90-90-90-90-90'),
				@(0x357F74, "$cero|6A-10-59-2B-C8-8B-55-E4-85-C0-75-08-83-FA-04-75-03-83-C2-1D-F7-D2-4A-92-E9-DD-C0-F4-FF-00-00-00-00-00-00-00-00-00-00-00-00-00-00", '6A-10-59-8B-55-E4-85-C0-78-12-75-08-83-FA-04-75-03-83-C2-1D-2B-C8-F7-D2-4A-92-EB-0A-6B-C8-0C-83-C1-04-C1-E2-03-92-E9-CF-C0-F4-FF'),
				@(0x2C16D3, '0F-B7-C0', '0F-BF-C0'), @(0x2C16E7, '0F-B7-C0', '0F-BF-C0'),
				@(0x27B088, 'F3-0F-10-4D-F8-6A-00-57-8B-14-88-0F-28-D1-6A-00-6A-00-56-66-0F-6E-42-28-0F-5B-C0-6A-00-F3-0F-59-C1-F3-0F-2C-C8-66-0F-6E-42-2C-29-4D-18-8B-CA-0F-5B-C0-F3-0F-59-C1-F3-0F-2C-C0-29-45-1C-8D-45-18-50-E8-32-77-04-00-8D-45-E4-8B-CB-50-8B-03-FF-50-40-66-0F-6E-00-0F-5B-C0-F3-0F-59-45-F8-F3-0F-2C-C8-66-0F-6E-40-04-01-4D-18-8B-CB-0F-5B-C0-F3-0F-59-45-F8-F3-0F-2C-C0-01-45-1C-8B-03-FF-50-3C|8B-14-88-F3-0F-10-55-F8-F3-0F-7E-42-28-66-0F-D6-45-E4-0F-5B-C0-0F-28-CA-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FA-C8-66-0F-D6-4D-18-6A-00-57-6A-00-6A-00-56-6A-00-8D-45-18-50-89-D1-E8-33-77-04-00-8B-03-89-D9-FF-50-3C-F3-0F-7E-45-E4-66-0F-FE-C0-F3-0F-7E-48-28-66-0F-FA-C1-0F-5B-C0-F3-0F-10-4D-F8-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FE-C8-66-0F-D6-4D-18-90', '8B-14-88-F3-0F-10-55-F8-F3-0F-7E-42-28-66-0F-D6-45-E4-0F-5B-C0-0F-28-CA-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FA-C8-66-0F-D6-4D-18-6A-00-57-6A-00-6A-00-56-6A-00-8D-45-18-50-89-D1-E8-33-77-04-00-8B-03-89-D9-FF-50-3C-F3-0F-7E-45-E4-0F-5B-C0-F3-0F-10-4D-F8-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FE-C8-66-0F-D6-4D-18-90-90-90-90-90-90-90-90-90-90-90-90-90-90'))
		}
		foreach ($nombre in $cambios.Keys) {
			$f = "$root\bases\pokedashpota1.0_client\$nombre"
			$b = [IO.File]::ReadAllBytes($f); $hay = $false; $mal = $false
			foreach ($c in $cambios[$nombre]) {
				$new = [byte[]]($c[2].Split('-') | ForEach-Object { [Convert]::ToByte($_, 16) })
				$now = [BitConverter]::ToString($b, $c[0], $new.Length)
				if ($now -eq $c[2]) { continue }
				if ($c[1].Split('|') -notcontains $now) { $mal = $true; break }
				[Array]::Copy($new, 0, $b, $c[0], $new.Length); $hay = $true
			}
			if ($mal) { $r += " AVISO: $nombre no es el esperado, no se toca."; continue }
			if ($hay) {
				if (-not (Test-Path "$f.antes-animacion.bak")) { Copy-Item $f "$f.antes-animacion.bak" }
				[IO.File]::WriteAllBytes($f, $b)
			}
			$r += " $nombre listo."
		}
		"OK: $r Reinicia el servidor." | Tee-Object -FilePath $log
	}
} catch {
	"ERROR: $($_.Exception.Message)" | Tee-Object -FilePath $log
}
