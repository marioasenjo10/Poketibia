param([string[]]$Scenes, [string]$SheetIds, [string]$SheetOut, [int]$Scale = 2)
$ErrorActionPreference = 'Stop'
$root = 'C:\Develop\Poketibia-project'
$t = "$root\tools\pokeassets"
Add-Type -Path "$t\Otb.cs", "$t\Things.cs", "$PSScriptRoot\Scene.cs" -ReferencedAssemblies System.Drawing
$d = "$root\bases\pokedashpota1.0_client\data\things\1098"
[Scene]::Init("$d\Tibia.dat", "$d\Tibia.spr", "$root\bases\pokedashpota1.0\data\items\items.otb")
foreach ($s in $Scenes) { "$s -> " + [Scene]::Render("$PSScriptRoot\$s.scene", "$PSScriptRoot\$s.png", $Scale) }
if ($SheetIds) { [Scene]::Sheet([int[]]($SheetIds -split ','), "$PSScriptRoot\$SheetOut", 12) }
