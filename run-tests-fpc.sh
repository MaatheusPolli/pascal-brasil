#!/usr/bin/env bash
# Compila e executa a suíte com Free Pascal (mesmos testes da suíte DUnitX).
set -e
cd "$(dirname "$0")"
mkdir -p tests/fpc/bin
fpc -Mdelphi -Sh -FUtests/fpc/bin -FEtests/fpc/bin \
  -Fusrc -Fusrc/Documentos -Fusrc/Mascaras -Fusrc/Pix -Fusrc/Consultas -Futests -Futests/fpc \
  tests/fpc/PascalBrasilTestsFpc.lpr >tests/fpc/bin/build.log 2>&1 || { cat tests/fpc/bin/build.log; exit 1; }
./tests/fpc/bin/PascalBrasilTestsFpc
