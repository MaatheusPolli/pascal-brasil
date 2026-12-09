$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent

Push-Location $root
try {
  $version = & ./scripts/check-version.ps1
  $suffix = if ([Environment]::OSVersion.Platform -eq 'Win32NT') { '.exe' } else { '' }
  $paths = @('-Fusrc', '-Fusrc/Documentos', '-Fusrc/Mascaras', '-Fusrc/Pix', '-Fusrc/Consultas')
  $tests = 'tests/fpc/bin'
  $demo = 'samples/ConsoleDemo/bin'
  New-Item -ItemType Directory -Force $tests, $demo | Out-Null

  $testArgs = @("-FU$tests", "-FE$tests", '-Futests', '-Futests/fpc', 'tests/fpc/PascalBrasilTestsFpc.lpr')
  & fpc -B -Cr -Co -Mdelphi -Sh @paths @testArgs | Tee-Object "$tests/build.log"
  if ($LASTEXITCODE -ne 0) { throw 'Free Pascal test build failed.' }
  & "./$tests/PascalBrasilTestsFpc$suffix"
  if ($LASTEXITCODE -ne 0) { throw 'Free Pascal tests failed.' }

  & fpc -B -Mdelphi @paths "-FU$demo" "-FE$demo" samples/ConsoleDemo/ConsoleDemo.dpr
  if ($LASTEXITCODE -ne 0) { throw 'ConsoleDemo build failed.' }
  $actualVersion = & "./$demo/ConsoleDemo$suffix" --version
  if ($LASTEXITCODE -ne 0 -or $actualVersion -cne $version) {
    throw 'ConsoleDemo reported an unexpected version.'
  }
  & "./$demo/ConsoleDemo$suffix"
  if ($LASTEXITCODE -ne 0) { throw 'ConsoleDemo failed.' }
} finally {
  Pop-Location
}
