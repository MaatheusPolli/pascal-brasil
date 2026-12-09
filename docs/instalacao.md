# Instalação

## Boss (recomendado)

```
boss init            # se o projeto ainda não tiver boss.json
boss install github.com/MaatheusPolli/pascal-brasil
```

O Boss baixa o pacote em `modules/` e adiciona as pastas de `src` ao search path do projeto (`browsingpath` do `boss.json`).

Para uma versão publicada específica, informe a tag ao Boss. Por exemplo, `boss install github.com/MaatheusPolli/pascal-brasil:0.2.0` após a publicação dessa versão.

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
- O transporte padrão das consultas FPC requer curl 8.4 ou superior, com armazenamento de certificados confiáveis configurado. É utilizado TLS 1.2 ou superior. No Windows usa o curl do diretório de sistema. Nos demais sistemas procura no PATH. Em ambientes com outro transporte, injete um `IHttpClient` com verificações TLS habilitadas.
- Os módulos offline e os testes com mocks dispensam curl.

## Rodando os testes

| Ambiente | Comando |
|----------|---------|
| Delphi com `dcc32` CLI | `powershell -File build.ps1` |
| Delphi Community | abrir `tests/PascalBrasilTests.dpr` na IDE e executar |
| Free Pascal (Windows/Linux) | `pwsh -File scripts/build-fpc.ps1` |
| Free Pascal (Bash) | `bash run-tests-fpc.sh` |

## CI

- `.github/workflows/fpc.yml` — Windows e Ubuntu, instala FPC, roda a suíte e verifica o ConsoleDemo.
- `.github/workflows/delphi.yml` — execução manual. Exige um runner self-hosted Windows com Delphi (label `delphi`), com `dcc32` e DUnitX disponíveis. O job manual gera o relatório DUnitX e compila o VclDemo. Você pode executar esse job em um runner remoto licenciado e usar somente FPC na sua máquina. O Lazarus/LCL é uma alternativa para uma demonstração gráfica portátil, que exigiria adaptar o formulário VCL.
