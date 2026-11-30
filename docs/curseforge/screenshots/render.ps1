# Renderiza screenshots.html (?s=1..4) a out/*.png (1600x900) con Edge/Chrome headless.
$ErrorActionPreference = 'Continue'  # Edge escribe ruido en stderr
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$browser = @(
  "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
  "C:\Program Files\Google\Chrome\Application\chrome.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $browser) { throw "No se encontro Edge ni Chrome." }

$html = (Join-Path $here 'screenshots.html') -replace '\\', '/'
$names = @{ 1 = '01-run-vs-record'; 2 = '02-first-time'; 3 = '03-new-record'; 4 = '04-minimap-lens' }
New-Item -ItemType Directory -Force (Join-Path $here 'out') | Out-Null

foreach ($s in 1..4) {
  $out = Join-Path $here "out\$($names[$s]).png"
  $tmp = Join-Path $env:TEMP "qdt-shot-profile-$s"
  & $browser --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 `
    --user-data-dir="$tmp" --window-size=1600,900 --virtual-time-budget=4000 `
    --screenshot="$out" "file:///$html`?s=$s" 2>$null | Out-Null
  Write-Output "$s -> $out"
}
