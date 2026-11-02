# Instalação

## Boss (recomendado)

```
boss init            # se o projeto ainda não tiver boss.json
boss install github.com/MaatheusPolli/pascal-brasil
```

O Boss baixa o pacote em `modules/` e adiciona as pastas de `src` ao search path do projeto (`browsingpath` do `boss.json`).

Para uma versão específica: `boss install github.com/MaatheusPolli/pascal-brasil:0.1.0`.

## Manual (Delphi)

1. Clone ou baixe o repositório.
2. Em *Project > Options > Building > Delphi Compiler > Search path*, adicione:
   ```
   <pasta>\src;<pasta>\src\Documentos;<pasta>\src\Mascaras;<pasta>\src\Pix;<pasta>\src\Consultas
   ```
3. Adicione as unidades desejadas ao `uses`.

Os módulos são independentes; se você não usar `PascalBrasil.Cep`/`PascalBrasil.Cnpj.Consulta`, `System.Net.HttpClient` não é linkado.

## Free Pascal / Lazarus

```
fpc -Mdelphi -Fu<pasta>/src -Fu<pasta>/src/Documentos -Fu<pasta>/src/Mascaras \
    -Fu<pasta>/src/Pix -Fu<pasta>/src/Consultas seu_programa.lpr
```

No Lazarus, adicione as mesmas pastas em *Project Options > Paths > Other unit files*.

- Strings são tratadas como UTF-8 (padrão do Lazarus).
- As consultas usam `fphttpclient` + `opensslsockets`. No Windows, coloque `libssl-*.dll` e `libcrypto-*.dll` junto do executável ou no PATH.

## Rodando os testes

| Ambiente | Comando |
|----------|---------|
| Delphi com `dcc32` CLI | `powershell -File build.ps1` |
| Delphi Community | abrir `tests/PascalBrasilTests.dpr` na IDE e executar |
| Free Pascal | `bash run-tests-fpc.sh` |

## CI

- `.github/workflows/fpc.yml` — Ubuntu, instala FPC e roda a suíte completa.
- `.github/workflows/delphi.yml` — exige um runner self-hosted Windows com Delphi (label `delphi`), pois os runners do GitHub não têm Delphi.
