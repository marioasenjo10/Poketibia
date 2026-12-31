# Pone los dibujos nuevos (suelos, agua, bordes, plantas, entrenadores, bicis y monturas) en el cliente. Con el cliente cerrado. Se puede repetir.
# Con -SinEntrenadores deja el mapa nuevo pero los entrenadores y bicis de antes. Con -Quitar vuelve todo a lo de antes.
# Tibia.spr se guarda ligero, sin los dibujos que nada usa; los originales quedan en Tibia.spr.base (no borrarlo). Con -Completo se guarda entero:
# hace falta antes de usar otra herramienta que anada o cambie dibujos (torneo, gimnasios, pokeassets).
param([switch]$Quitar, [switch]$SinEntrenadores, [switch]$Completo)
$ErrorActionPreference = 'Stop'
$log = Join-Path $PSScriptRoot 'poner-dibujos.log'
try {
	$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
	$c = "$root\bases\pokedashpota1.0_client\data\things\1098"
	$copia = "$c\Tibia.dat.antes-dibujos"
	$base = "$c\Tibia.spr.base"
	$monturas = "$root\bases\pokedashpota1.0\data\lib\core\ridelooks_datos.lua"; $sinMonturas = "RIDER_LOOKS = {}`r`nMOUNT_SEATS = {}`r`n"
	if (Get-Process -Name 'pokedash_*' -ErrorAction SilentlyContinue) { throw 'Cierra antes el cliente del juego.' }
	if ($Quitar) {
		if (-not (Test-Path $copia)) { throw 'No hay copia: los dibujos nuevos no estan puestos.' }
		$a = [IO.File]::ReadAllBytes("$c\Tibia.dat")[4..11] -join ','; $b = [IO.File]::ReadAllBytes($copia)[4..11] -join ','
		if ($a -ne $b) { throw 'Despues se han anadido objetos al cliente: la copia ya no sirve para volver atras.' }
		if ((Test-Path $base) -and ((Get-Content "$PSScriptRoot\estado.txt" -Raw) -match 'ligero')) { Copy-Item $base "$c\Tibia.spr" -Force } # la version ligera no lleva los dibujos de antes
		Copy-Item $copia "$c\Tibia.dat" -Force
		[IO.File]::WriteAllText($monturas, $sinMonturas)
		'OK: vuelven los dibujos de antes. Reinicia el servidor.' | Tee-Object -FilePath $log
	} else {
		Add-Type -Path "$root\tools\pokeassets\Otb.cs", "$root\tools\pokeassets\Things.cs", "$PSScriptRoot\DibujosMapa.cs" -ReferencedAssemblies System.Drawing, System.Core
		$tmp = Join-Path $env:TEMP 'poketibia-dibujos'
		Expand-Archive -Path "$PSScriptRoot\dibujos.zip" -DestinationPath $tmp -Force
		# los dibujos vienen en trozos (dibujos.zip, dibujos2.zip...)
		$partes = @('dibujos.1'); $np = 2
		while (Test-Path "$PSScriptRoot\dibujos$np.zip") { Expand-Archive -Path "$PSScriptRoot\dibujos$np.zip" -DestinationPath $tmp -Force; $partes += "dibujos.$np"; $np++ }
		if ($np -gt 2) {
			$sal = [IO.File]::Create("$tmp\dibujos.bin")
			foreach ($n in $partes) { $e = [IO.File]::OpenRead("$tmp\$n"); $e.CopyTo($sal); $e.Close() }
			$sal.Close()
		}
		# suelos a doble detalle y fachadas (mejoras1.zip, mejoras2.zip...): se anaden encima de dibujos.bin
		if (Test-Path "$PSScriptRoot\mejoras1.zip") {
			$sal = [IO.File]::Create("$tmp\mejoras.bin"); $nm = 1
			while (Test-Path "$PSScriptRoot\mejoras$nm.zip") {
				Expand-Archive -Path "$PSScriptRoot\mejoras$nm.zip" -DestinationPath $tmp -Force
				$e = [IO.File]::OpenRead("$tmp\mejoras.$nm"); $e.CopyTo($sal); $e.Close(); $nm++
			}
			$sal.Close()
			[DibujosMapa]::Unir("$tmp\dibujos.bin", "$tmp\mejoras.bin")
		}
		# Poke Balls a doble detalle (bolas.zip): vuelo, captura, salida e icono
		if (Test-Path "$PSScriptRoot\bolas.zip") {
			Expand-Archive -Path "$PSScriptRoot\bolas.zip" -DestinationPath $tmp -Force
			[DibujosMapa]::Unir("$tmp\dibujos.bin", "$tmp\bolas.bin")
		}
		# suelos de sala redibujados despues (salas.zip): gimnasio de Sabrina en horizontal
		if (Test-Path "$PSScriptRoot\salas.zip") {
			Expand-Archive -Path "$PSScriptRoot\salas.zip" -DestinationPath $tmp -Force
			[DibujosMapa]::Unir("$tmp\dibujos.bin", "$tmp\salas.bin")
		}
		# personajes hechos despues (trajes.zip): Alto Mando de Kanto
		if (Test-Path "$PSScriptRoot\trajes.zip") {
			Expand-Archive -Path "$PSScriptRoot\trajes.zip" -DestinationPath $tmp -Force
			[DibujosMapa]::UnirTrajes("$tmp\dibujos.bin", "$tmp\trajes.bin")
		}
		[DibujosMapa]::PrepararBase("$c\Tibia.spr", "$PSScriptRoot\estado.txt", $base); [GC]::Collect()
		$r = [DibujosMapa]::Poner("$c\Tibia.dat", "$c\Tibia.spr", "$tmp\dibujos.bin", "$PSScriptRoot\estado.txt", $copia, [bool]$SinEntrenadores, $base, [bool]$Completo)
		# la tabla del servidor va a la par con los dibujos
		if ($SinEntrenadores) { [IO.File]::WriteAllText($monturas, $sinMonturas) } else { Copy-Item "$tmp\ridelooks_datos.lua" $monturas -Force }
		# Cambios en el programa del cliente, solo para los entrenadores y bicis nuevos (copia en .antes-animacion.bak):
		#  - cambia el dibujo de quien camina 6 veces por casilla en vez de 3 (trajes de 32 pasos o mas)
		#  - pone el nombre encima de la cabeza (trajes con desplazamiento 0,4), tambien al ir montado
		#  - pinta cada diagonal del mapa de arriba-derecha a abajo-izquierda, para que la pared de detras no tape la cabeza de quien esta delante
		#  - dibuja el mapa a 64 puntos por casilla en vez de 32 y admite personajes al doble de detalle (los de medida 67); copia en .antes-hd.bak
		#  - amplia los dibujos del mapa sin emborronarlos (quita la linea fina entre casillas)
		#  - no pierde de vista al personaje montado mientras anda
		#  - admite desplazamientos negativos (monturas y jinetes) y coloca al jinete con el suyo, no con el de la montura
		$anim = '8B-C8-B8-56-55-55-55-F7-E9-8B-4F-60-8B-DA-C1-EB-1F-03-DA', '6A-03-59-83-7D-F0-20-7C-02-03-C9-99-F7-F9-8B-D8-8B-4F-60'
		$cero = (@('00') * 43) -join '-'
		$cambios = @{
			'pokedash_OpenGL.exe' = @(
				# la letra de los nombres se pedia con 3 caracteres de mas y no se encontraba; ' says:' en espanol
				@(0x27668A, '6A-14', '6A-11'),
				@(0x3C9BE4, '20-73-61-79-73-3A-0A-00', '20-64-69-63-65-3A-0A-00'),
				@(0x3C9CA4, '20-73-61-79-73-3A-0A-00', '20-64-69-63-65-3A-0A-00'),
				@(0x3C1844, '20-79-65-6C-6C-73-3A-0A-00', '20-67-72-69-74-61-3A-0A-00'),
				@(0x3C1734, '20-77-68-69-73-70-65-72-73-3A-0A-00', '20-73-75-73-75-72-72-61-3A-20-0A-00'),
				# nombres blancos con letra propia, vida en colores suaves y sin barra azul
				@(0x278F94, 'C7-86-60-01-00-00-00-00-00-00-C7-86-64-01-00-00-BD-BC-3C-3F-C7-86-68-01-00-00-00-00-00-00', 'C7-86-60-01-00-00-5C-8F-C2-3E-C7-86-64-01-00-00-3D-0A-57-3F-C7-86-68-01-00-00-5C-8F-C2-3E'),
				@(0x278FBC, 'C7-86-60-01-00-00-A1-A0-A0-3E-C7-86-64-01-00-00-A2-A1-21-3F-C7-86-68-01-00-00-A1-A0-A0-3E', 'C7-86-60-01-00-00-52-B8-1E-3F-C7-86-64-01-00-00-3D-0A-57-3F-C7-86-68-01-00-00-9A-99-99-3E'),
				@(0x278FE4, 'C7-86-60-01-00-00-A2-A1-21-3F-C7-86-64-01-00-00-A2-A1-21-3F-C7-86-68-01-00-00-00-00-00-00', 'C7-86-60-01-00-00-8F-C2-75-3F-C7-86-64-01-00-00-5C-8F-42-3F-C7-86-68-01-00-00-CD-CC-4C-3E'),
				@(0x279009, 'C7-86-60-01-00-00-C0-BF-3F-3F-C7-86-64-01-00-00-A1-A0-20-3D-C7-86-68-01-00-00-A1-A0-20-3D', 'C7-86-60-01-00-00-7B-14-6E-3F-C7-86-64-01-00-00-3D-0A-D7-3E-C7-86-68-01-00-00-AE-47-61-3E'),
				@(0x27902E, 'C7-86-60-01-00-00-92-91-11-3F-C7-86-64-01-00-00-F1-F0-70-3D-C7-86-68-01-00-00-F1-F0-70-3D', 'C7-86-60-01-00-00-AE-47-61-3F-C7-86-64-01-00-00-00-00-80-3E-C7-86-68-01-00-00-AE-47-61-3E'),
				@(0x27904E, 'C7-86-60-01-00-00-86-85-05-3F-C7-86-64-01-00-00-C1-C0-40-3D-C7-86-68-01-00-00-C1-C0-40-3D', 'C7-86-60-01-00-00-00-00-40-3F-C7-86-64-01-00-00-0A-D7-23-3E-C7-86-68-01-00-00-0A-D7-23-3E'),
				@(0x27A5A3, '8D-57-F4', '8D-57-EE'),
				@(0x45DDA0, '00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00', '70-6F-6B-65-2D-6E-6F-6D-62-72-65-73-2D-31-34-70-78-00'),
				@(0x27668D, 'B0-61-7A-00', 'A0-EB-85-00'),
				@(0x27A70F, '0F-84', '90-E9'),
				@(0x27A831, '8D-45-B4-50-8D-4D-90-0F-10-46-0C-0F-11-45-90-E8-AB-72-DA-FF-84-C0-74-0B', '80-7D-B6-CC-74-0E-B8-48-E1-7A-3F-89-45-B4-89-45-B8-89-45-BC-90-90-90-90'),
				@(0x2A2516, 'C7-45-E8-20-00-00-00', 'C7-45-E8-40-00-00-00'),
				# al andar montado, la casilla en la que se pinta no cuenta el desplazamiento de la montura (si no, desaparecia al ir hacia arriba o a la izquierda)
				@(0x2795C7, '8B-78-2C', '33-FF-90'), @(0x279610, '8B-48-28', '33-C9-90'),
				@(0x2C249D, '8B-11-89-54-24-28-8B-79-04-89-7C-24-2C-8B-41-08-89-44-24-30-2B-C2-8B-49-0C-40-89-4C-24-34-2B-CF-41-66-0F-6E-C0-0F-5B-C0-8B-46-20-48-F3-0F-59-C2-F3-0F-2C-D8-66-0F-6E-C1-8B-4E-24-0F-5B-C0-49-F3-0F-59-C2-F3-0F-2C-F8-66-0F-6E-C0-8B-44-24-10-2B-46-2C-0F-5B-C0-89-44-24-10-F3-0F-59-05-FC-32-80-00-F3-0F-2C-D0-66-0F-6E-C1-8B-4C-24-14-2B-4E-28-8B-74-24-10-2B-CA-0F-5B-C0-F3-0F-59-05-FC-32-80-00-F3-0F-2C-C0-66-0F-6E-C1-0F-5B-C0-2B-F0-8B-45-08-F3-0F-59-C2-F3-0F-2C-D0-66-0F-6E-C6-8B-30-0F-5B-C0-03-F2-8B-50-04-89-74-24-38-8D-46-FF-8B-74-24-1C-F3-0F-59-C2-03-C3-89-44-24-40-F3-0F-2C-C8', '0F-10-21-0F-11-64-24-28-66-0F-70-EC-EE-66-0F-FA-EC-66-0F-76-F6-66-0F-FA-EE-F3-0F-7E-44-24-10-66-0F-70-C0-E1-F3-0F-7E-4E-28-66-0F-FA-C1-F3-0F-7E-7E-20-66-0F-FE-FE-66-0F-72-F7-05-66-0F-FA-C7-83-7E-3C-43-75-2E-66-0F-FA-C1-66-0F-6F-FE-66-0F-72-F7-05-66-0F-FA-C7-EB-09-CC-CC-CC-CC-CC-FC-32-80-00-66-0F-76-FF-66-0F-72-D7-1A-66-0F-72-F7-18-F3-0F-59-D7-0F-14-D2-0F-5B-C0-EB-06-CC-CC-FC-32-80-00-0F-59-C2-F3-0F-5B-C0-8B-45-08-F3-0F-7E-38-66-0F-FE-C7-66-0F-D6-44-24-38-0F-5B-ED-0F-59-EA-F3-0F-5B-ED-66-0F-FE-E8-66-0F-FE-EE-66-0F-D6-6C-24-40-8B-54-24-3C-31-C9-8B-7C-24-44-29-D7-47-EB-00'),
				@(0x2E53C0, '80-79-4D-00-57-74-0E-B8-01-26-00-00-BA-03-27-00-00-8B-F8-EB-0C-B8-00-26-00-00-BA-00-27-00-00-8B-F8-80-79-4C-00-0F-45-C2', '80-79-4D-00-57-B8-00-26-00-00-BA-00-27-00-00-8B-F8-74-0E-40-BA-03-27-00-00-80-79-4C-00-75-02-8B-F8-80-79-4C-00-0F-45-C2'),
				@(0x2C1803, '3D-00-10-00-00', '3D-00-40-00-00'),
				@(0x2A2863, '2B-73-24', '2B-73-20'), @(0x2A2873, '3B-73-20', '3B-73-24'), @(0x2A28BB, '03-D6', '03-D7'), @(0x2A28C5, '8B-C7', '8B-C6'),
				@(0x27990B, $anim[0], $anim[1]),
				@(0x2A3B3F, 'B9-10-00-00-00-2B-C8-B8-FE-FF-FF-FF-2B-45-DC', 'E9-90-46-0B-00-90-90-90-90-90-90-90-90-90-90'),
				@(0x3581D4, "$cero|6A-10-59-2B-C8-8B-55-DC-85-C0-75-08-83-FA-04-75-03-83-C2-1D-F7-D2-4A-92-E9-5D-B9-F4-FF-00-00-00-00-00-00-00-00-00-00-00-00-00-00", '6A-10-59-8B-55-DC-85-C0-78-12-75-08-83-FA-04-75-03-83-C2-1D-2B-C8-F7-D2-4A-92-EB-0A-6B-C8-0C-83-C1-04-C1-E2-03-92-E9-4F-B9-F4-FF'),
				@(0x2C12A3, '0F-B7-C0', '0F-BF-C0'), @(0x2C12B7, '0F-B7-C0', '0F-BF-C0'),
				@(0x27AEF7, 'F3-0F-10-4D-F8-6A-00-56-8B-14-88-0F-28-D1-6A-00-6A-00-57-66-0F-6E-42-28-0F-5B-C0-6A-00-F3-0F-59-C1-F3-0F-2C-C8-66-0F-6E-42-2C-29-4D-18-8B-CA-0F-5B-C0-F3-0F-59-C1-F3-0F-2C-C0-29-45-1C-8D-45-18-50-E8-93-74-04-00-8D-45-F0-8B-CB-50-8B-03-FF-50-40-66-0F-6E-00-0F-5B-C0-F3-0F-59-45-F8-F3-0F-2C-C8-66-0F-6E-40-04-01-4D-18-8B-CB-0F-5B-C0-F3-0F-59-45-F8-F3-0F-2C-C0-01-45-1C-8B-03-FF-50-3C|8B-14-88-F3-0F-10-55-F8-F3-0F-7E-42-28-66-0F-D6-45-F0-0F-5B-C0-0F-28-CA-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FA-C8-66-0F-D6-4D-18-6A-00-56-6A-00-6A-00-57-6A-00-8D-45-18-50-89-D1-E8-94-74-04-00-8B-03-89-D9-FF-50-3C-F3-0F-7E-45-F0-66-0F-FE-C0-F3-0F-7E-48-28-66-0F-FA-C1-0F-5B-C0-F3-0F-10-4D-F8-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FE-C8-66-0F-D6-4D-18-90', '8B-14-88-F3-0F-10-55-F8-F3-0F-7E-42-28-66-0F-D6-45-F0-0F-5B-C0-0F-28-CA-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FA-C8-66-0F-D6-4D-18-6A-00-56-6A-00-6A-00-57-6A-00-8D-45-18-50-89-D1-E8-94-74-04-00-8B-03-89-D9-FF-50-3C-F3-0F-7E-45-F0-0F-5B-C0-F3-0F-10-4D-F8-0F-14-C9-0F-59-C1-F3-0F-5B-C0-F3-0F-7E-4D-18-66-0F-FE-C8-66-0F-D6-4D-18-90-90-90-90-90-90-90-90-90-90-90-90-90-90'))
			'pokedash_DX9.exe' = @(
				# la letra de los nombres se pedia con 3 caracteres de mas y no se encontraba; ' says:' en espanol
				@(0x2765DA, '6A-14', '6A-11'),
				@(0x3C3440, '20-73-61-79-73-3A-0A-00', '20-64-69-63-65-3A-0A-00'),
				@(0x3C3448, '20-73-61-79-73-3A-0A-00', '20-64-69-63-65-3A-0A-00'),
				@(0x3C16C4, '20-79-65-6C-6C-73-3A-0A-00', '20-67-72-69-74-61-3A-0A-00'),
				@(0x3C0D9C, '20-77-68-69-73-70-65-72-73-3A-0A-00', '20-73-75-73-75-72-72-61-3A-20-0A-00'),
				# nombres blancos con letra propia, vida en colores suaves y sin barra azul
				@(0x278ED4, 'C7-86-60-01-00-00-00-00-00-00-C7-86-64-01-00-00-BD-BC-3C-3F-C7-86-68-01-00-00-00-00-00-00', 'C7-86-60-01-00-00-5C-8F-C2-3E-C7-86-64-01-00-00-3D-0A-57-3F-C7-86-68-01-00-00-5C-8F-C2-3E'),
				@(0x278EFC, 'C7-86-60-01-00-00-A1-A0-A0-3E-C7-86-64-01-00-00-A2-A1-21-3F-C7-86-68-01-00-00-A1-A0-A0-3E', 'C7-86-60-01-00-00-52-B8-1E-3F-C7-86-64-01-00-00-3D-0A-57-3F-C7-86-68-01-00-00-9A-99-99-3E'),
				@(0x278F24, 'C7-86-60-01-00-00-A2-A1-21-3F-C7-86-64-01-00-00-A2-A1-21-3F-C7-86-68-01-00-00-00-00-00-00', 'C7-86-60-01-00-00-8F-C2-75-3F-C7-86-64-01-00-00-5C-8F-42-3F-C7-86-68-01-00-00-CD-CC-4C-3E'),
				@(0x278F49, 'C7-86-60-01-00-00-C0-BF-3F-3F-C7-86-64-01-00-00-A1-A0-20-3D-C7-86-68-01-00-00-A1-A0-20-3D', 'C7-86-60-01-00-00-7B-14-6E-3F-C7-86-64-01-00-00-3D-0A-D7-3E-C7-86-68-01-00-00-AE-47-61-3E'),
				@(0x278F6E, 'C7-86-60-01-00-00-92-91-11-3F-C7-86-64-01-00-00-F1-F0-70-3D-C7-86-68-01-00-00-F1-F0-70-3D', 'C7-86-60-01-00-00-AE-47-61-3F-C7-86-64-01-00-00-00-00-80-3E-C7-86-68-01-00-00-AE-47-61-3E'),
				@(0x278F8E, 'C7-86-60-01-00-00-86-85-05-3F-C7-86-64-01-00-00-C1-C0-40-3D-C7-86-68-01-00-00-C1-C0-40-3D', 'C7-86-60-01-00-00-00-00-40-3F-C7-86-64-01-00-00-0A-D7-23-3E-C7-86-68-01-00-00-0A-D7-23-3E'),
				@(0x27A4E3, '8D-57-F4', '8D-57-EE'),
				@(0x452930, '00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00-00', '70-6F-6B-65-2D-6E-6F-6D-62-72-65-73-2D-31-34-70-78-00'),
				@(0x2765DD, '40-61-7A-00', '30-39-85-00'),
				@(0x27A6BD, '0F-84', '90-E9'),
				@(0x27A859, '8D-45-D4-50-8D-4D-90-0F-10-46-0C-0F-11-45-90-E8-53-72-DA-FF-84-C0-74-3C', '80-7D-D6-CC-74-0E-B8-48-E1-7A-3F-89-45-D4-89-45-D8-89-45-DC-90-90-90-90'),
				@(0x2A29B6, 'C7-45-E8-20-00-00-00', 'C7-45-E8-40-00-00-00'),
				@(0x279507, '8B-78-2C', '33-FF-90'), @(0x279550, '8B-48-28', '33-C9-90'),
				@(0x2C28CD, '8B-11-89-54-24-28-8B-79-04-89-7C-24-2C-8B-41-08-89-44-24-30-2B-C2-8B-49-0C-40-89-4C-24-34-2B-CF-41-66-0F-6E-C0-0F-5B-C0-8B-46-20-48-F3-0F-59-C2-F3-0F-2C-D8-66-0F-6E-C1-8B-4E-24-0F-5B-C0-49-F3-0F-59-C2-F3-0F-2C-F8-66-0F-6E-C0-8B-44-24-10-2B-46-2C-0F-5B-C0-89-44-24-10-F3-0F-59-05-24-8A-7F-00-F3-0F-2C-D0-66-0F-6E-C1-8B-4C-24-14-2B-4E-28-8B-74-24-10-2B-CA-0F-5B-C0-F3-0F-59-05-24-8A-7F-00-F3-0F-2C-C0-66-0F-6E-C1-0F-5B-C0-2B-F0-8B-45-08-F3-0F-59-C2-F3-0F-2C-D0-66-0F-6E-C6-8B-30-0F-5B-C0-03-F2-8B-50-04-89-74-24-38-8D-46-FF-8B-74-24-1C-F3-0F-59-C2-03-C3-89-44-24-40-F3-0F-2C-C8', '0F-10-21-0F-11-64-24-28-66-0F-70-EC-EE-66-0F-FA-EC-66-0F-76-F6-66-0F-FA-EE-F3-0F-7E-44-24-10-66-0F-70-C0-E1-F3-0F-7E-4E-28-66-0F-FA-C1-F3-0F-7E-7E-20-66-0F-FE-FE-66-0F-72-F7-05-66-0F-FA-C7-83-7E-3C-43-75-2E-66-0F-FA-C1-66-0F-6F-FE-66-0F-72-F7-05-66-0F-FA-C7-EB-09-CC-CC-CC-CC-CC-24-8A-7F-00-66-0F-76-FF-66-0F-72-D7-1A-66-0F-72-F7-18-F3-0F-59-D7-0F-14-D2-0F-5B-C0-EB-06-CC-CC-24-8A-7F-00-0F-59-C2-F3-0F-5B-C0-8B-45-08-F3-0F-7E-38-66-0F-FE-C7-66-0F-D6-44-24-38-0F-5B-ED-0F-59-EA-F3-0F-5B-ED-66-0F-FE-E8-66-0F-FE-EE-66-0F-D6-6C-24-40-8B-54-24-3C-31-C9-8B-7C-24-44-29-D7-47-EB-00'),
				@(0x2E5730, '80-79-4D-00-57-74-0E-B8-01-26-00-00-BA-03-27-00-00-8B-F8-EB-0C-B8-00-26-00-00-BA-00-27-00-00-8B-F8-80-79-4C-00-0F-45-C2', '80-79-4D-00-57-B8-00-26-00-00-BA-00-27-00-00-8B-F8-74-0E-40-BA-03-27-00-00-80-79-4C-00-75-02-8B-F8-80-79-4C-00-0F-45-C2'),
				@(0x2C1C33, '3D-00-10-00-00', '3D-00-40-00-00'),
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
