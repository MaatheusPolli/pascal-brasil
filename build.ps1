# Compila e executa a suíte DUnitX localmente (Win32).
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$out  = Join-Path $root 'tests\bin'
New-Item -ItemType Directory -Force $out | Out-Null
$src = 'src;src\Documentos;src\Mascaras;src\Pix;src\Consultas' -split ';' | ForEach-Object { Join-Path $root $_ }
Push-Location (Join-Path $root 'tests')
try {
  & dcc32 -B -Q "-E$out" "-NU$out" "-U$($src -join ';')" "-NSSystem;Winapi" PascalBrasilTests.dpr
  if ($LASTEXITCODE -ne 0) { throw 'Falha na compilação' }
  & (Join-Path $out 'PascalBrasilTests.exe') --exitbehavior:Continue "--xmlfile:$out\dunitx-results.xml"
  exit $LASTEXITCODE
} finally { Pop-Location }
