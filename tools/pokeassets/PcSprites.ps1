# Imagenes centradas de los Pokemon para la ventana del PC (PcSprites.cs). Repetir cada vez que
# cambie el dibujo de un Pokemon:
#   powershell -ExecutionPolicy Bypass -File tools\pokeassets\PcSprites.ps1
$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$t = $PSScriptRoot
Add-Type -Path "$t\Otb.cs","$t\Things.cs","$t\PcSprites.cs" -ReferencedAssemblies System.Drawing
$monsters = "$root\bases\pokedashpota1.0\data\monster"
$looks = New-Object System.Collections.Generic.SortedSet[int]
foreach ($m in Select-String -LiteralPath "$monsters\monsters.xml" -Pattern '<monster name="[^"]+" file="(Pokes[^"]+)"') {
	$file = "$monsters\" + $m.Matches[0].Groups[1].Value
	if (-not (Test-Path -LiteralPath $file)) { continue }
	$look = [regex]::Match([System.IO.File]::ReadAllText($file), '<look [^>]*\btype="(\d+)"')
	if ($look.Success -and [int]$look.Groups[1].Value -gt 0) { [void]$looks.Add([int]$look.Groups[1].Value) }
}
$client = "$root\bases\pokedashpota1.0_client"
"Apariencias: $($looks.Count)"
[PcSprites]::Run("$client\data\things\1098\Tibia.dat", "$client\data\things\1098\Tibia.spr", [int[]]@($looks), "$client\modules\game_pc\sprites")
