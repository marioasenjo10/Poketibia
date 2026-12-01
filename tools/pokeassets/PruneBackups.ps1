# Deja solo la copia de seguridad mas reciente de cada archivo de graficos, items y mapa.
# Ejecutar despues de cada cambio que cree una copia nueva.
#   powershell -ExecutionPolicy Bypass -File tools\pokeassets\PruneBackups.ps1           # solo dice que borraria
#   powershell -ExecutionPolicy Bypass -File tools\pokeassets\PruneBackups.ps1 -Apply    # borra
param([switch]$Apply)
$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$groups = @(
	@{ Dir = 'bases\pokedashpota1.0_client\data\things\1098'; Name = 'Tibia.spr' },
	@{ Dir = 'bases\pokedashpota1.0_client\data\things\1098'; Name = 'Tibia.dat' },
	@{ Dir = 'bases\pokedashpota1.0\data\items'; Name = 'items.otb' },
	@{ Dir = 'bases\pokedashpota1.0\data\world'; Name = 'global_dash.otbm' }
)
$freed = 0
foreach ($g in $groups) {
	# copias: <archivo>.bak, <archivo>.bak-<fecha> y <archivo>.<motivo>.bak
	$copies = @(Get-ChildItem -LiteralPath (Join-Path $root $g.Dir) -File |
		Where-Object { $_.Name -ne $g.Name -and $_.Name.StartsWith($g.Name + '.') -and $_.Name -match '\.bak(-[0-9-]+)?$' } |
		Sort-Object LastWriteTime -Descending)
	if ($copies.Count -eq 0) { continue }
	"$($g.Name): se queda $($copies[0].Name); sobran $($copies.Count - 1)"
	foreach ($old in ($copies | Select-Object -Skip 1)) {
		$freed += $old.Length
		if ($Apply) { Remove-Item -LiteralPath $old.FullName -Confirm:$false }
	}
}
$verb = if ($Apply) { 'Liberados' } else { 'Se liberarian' }
"$verb {0:N2} GB" -f ($freed / 1GB)
