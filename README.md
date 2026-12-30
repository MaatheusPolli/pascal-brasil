# PascalBrasil

**Versão atual**: `0.4.0+build.5`

[![FPC](https://github.com/MaatheusPolli/pascal-brasil/actions/workflows/fpc.yml/badge.svg)](https://github.com/MaatheusPolli/pascal-brasil/actions/workflows/fpc.yml)
[![Delphi](https://github.com/MaatheusPolli/pascal-brasil/actions/workflows/delphi.yml/badge.svg)](https://github.com/MaatheusPolli/pascal-brasil/actions/workflows/delphi.yml)
[![Licença: MIT pessoal + comercial](https://img.shields.io/badge/licen%C3%A7a-MIT%20pessoal%20%2B%20comercial-blue.svg)](LICENSE)

Biblioteca Delphi com utilitários brasileiros: validação de documentos (CPF, CNPJ **alfanumérico**, PIS/PASEP, IE das 27 UFs), máscaras, payload **PIX copia e cola** e consulta de **CEP** e **CNPJ** — com testes automatizados e suporte a Free Pascal. Para consultas HTTPS com o transporte padrão do FPC, use curl 8.4 ou superior.

As mudanças por versão estão no [CHANGELOG](CHANGELOG.md). A versão 0.4.0 ainda não tem tag; a última tag é a [v0.3.0](https://github.com/MaatheusPolli/pascal-brasil/tree/v0.3.0).

## Versionamento

A unidade `PascalBrasil.Version` define a versão SemVer e o número de build. Cada conjunto de alterações entregue incrementa o build. Incremente também a versão SemVer conforme o impacto da entrega (patch, minor ou major) e mantenha `boss.json` e a versão acima em sincronia. Rode `pwsh -File scripts/check-version.ps1` antes de enviar a alteração.

O `ConsoleDemo --version` imprime a versão completa. No Windows ou Linux, `pwsh -File scripts/build-fpc.ps1` compila e testa o núcleo sem Delphi. Os artefatos da CI usam essa mesma identificação.

## Instalação

```
boss install github.com/MaatheusPolli/pascal-brasil
```

Sem Boss: adicione `src` e suas subpastas ao *Library Path*. Detalhes em [docs/instalacao.md](docs/instalacao.md).

## Módulos

| Módulo | Unidades | Rede? |
|--------|----------|:-----:|
| Documentos | `PascalBrasil.Cpf`, `PascalBrasil.Cnpj`, `PascalBrasil.Pis`, `PascalBrasil.InscricaoEstadual`, `PascalBrasil.Modulo11` | não |
| Máscaras | `PascalBrasil.Mask` | não |
| PIX | `PascalBrasil.Pix.Chave`, `PascalBrasil.Pix.Payload`, `PascalBrasil.Pix.Tlv`, `PascalBrasil.Pix.Crc16` | não |
| Consultas | `PascalBrasil.Cep`, `PascalBrasil.Cnpj.Consulta`, `PascalBrasil.Http` | sim |
| Base | `PascalBrasil.Types`, `PascalBrasil.Exceptions`, `PascalBrasil.Version` | não |

As unidades são independentes: usar só documentos não linka nada de rede.

## Exemplos

### Documentos

```pascal
uses PascalBrasil.Cpf, PascalBrasil.Cnpj, PascalBrasil.Pis, PascalBrasil.InscricaoEstadual;

TCpf.IsValid('529.982.247-25');            // True
TCpf.Format('52998224725');                // '529.982.247-25'
TPis.IsValid('120.00000.00-4');             // True (dígito verificador)
TCpf.Generate(True);                       // CPF válido aleatório, formatado

TCnpj.IsValid('11.222.333/0001-81');       // True
TCnpj.IsValid('12.ABC.345/01DE-35');       // True — CNPJ alfanumérico (2026)

TInscricaoEstadual.IsValid('SP', '110.042.490.114'); // True
TCpf.Validate('123.456.789-00');           // levanta EDocumentoInvalido
```

### Máscaras

```pascal
uses PascalBrasil.Mask;

TMask.Apply('###.###.###-##', '52998224725'); // '529.982.247-25'
TMask.Apply('###.###.###-##', '52998');       // '529.98' (parcial, bom para OnChange)
TMask.Telefone('11912345678');                // '(11) 91234-5678'
TMask.Cep('01310100');                        // '01310-100'
TMask.Moeda(1234.56);                         // 'R$ 1.234,56' (independe do locale)
```

### PIX copia e cola

`TPixChave.TryIdentificar` identifica e normaliza CPF, CNPJ, e-mail, telefone E.164 e EVP localmente. Quando o tipo já é conhecido, `TryIdentificar('(11) 91234-5678', pcTelefone, LChave)` aceita o telefone nacional e devolve `+5511912345678`. `TPix.LerPayload` lê um BR Code estático e valida o CRC e os campos obrigatórios.

```pascal
program ExemploPix;

uses PascalBrasil.Pix.Chave, PascalBrasil.Pix.Payload;

var
  LChave: TPixChave;
  LOpcoes, LLido: TPixOptions;
  LPayload: string;
begin
  if not TPixChave.TryIdentificar('Loja@Exemplo.com', LChave) then
    Halt(1);

  LOpcoes := Default(TPixOptions);
  LOpcoes.Chave := LChave.Valor;
  LOpcoes.NomeRecebedor := 'Loja Exemplo';
  LOpcoes.Cidade := 'Brasilia';
  LOpcoes.Valor := 10.50;
  LOpcoes.Txid := 'PEDIDO42';

  LPayload := TPix.GerarPayload(LOpcoes);
  LLido := TPix.LerPayload(LPayload);
  Writeln(LLido.Chave);
end.
```

### Consultas de CEP e CNPJ

```pascal
uses PascalBrasil.Cep, PascalBrasil.Exceptions;

var
  LClient: TCepClient;
  LEndereco: TEndereco;
begin
  LClient := TCepClient.Create;   // ViaCEP, com fallback para BrasilAPI
  try
    try
      LEndereco := LClient.Consultar('01310-100');
      ShowMessage(LEndereco.Logradouro + ' - ' + LEndereco.Cidade);
    except
      on E: ETimeout do ShowMessage('Serviço lento, tente de novo');
      on E: EConsultaFalhou do
        if E.StatusCode = 404 then ShowMessage('CEP não encontrado')
        else ShowMessage(E.Message);
    end;
  finally
    LClient.Free;
  end;
end;
```

`TCnpjClient` funciona igual (BrasilAPI → ReceitaWS). Timeout, tentativas e ordem dos providers são configuráveis por `Config` e `Providers`; o cliente HTTP é injetável (`IHttpClient`).

### Exceções

| Classe | Quando |
|--------|--------|
| `EDocumentoInvalido` | documento com formato ou dígito inválido (`Validate`, `Format`, consultas) |
| `EParametroInvalido` | entrada inválida (ex.: campo obrigatório do PIX vazio) |
| `EConsultaFalhou` | falha de consulta; `StatusCode = 404` quando não encontrado |
| `ETimeout` | consulta excedeu o tempo (descende de `EConsultaFalhou`) |

Todas descendem de `EPascalBrasil`. Referência completa em [docs/api.md](docs/api.md).

## Testes

- **Delphi** (DUnitX): `powershell -File build.ps1` — requer `dcc32` de linha de comando (não disponível na Community Edition; nela, abra `tests/PascalBrasilTests.dpr` na IDE e rode).
- **Free Pascal no Windows ou Linux** — `pwsh -File scripts/build-fpc.ps1` compila e roda a suíte e o `ConsoleDemo`. `bash run-tests-fpc.sh` executa somente a suíte.

Os testes são métodos `published` das fixtures, descobertos tanto pelo DUnitX quanto pelo shim do FPC (que não suporta atributos). As consultas são testadas com `Mocks.HttpClient` e fixtures JSON — a suíte roda offline.

Vetores de referência: CRC16 `"123456789"` → `29B1`; payload PIX idêntico ao exemplo do Manual do BR Code (Bacen); CNPJ alfanumérico `12.ABC.345/01DE-35` da Receita; IE com os exemplos do SINTEGRA para as 27 UFs.

## Samples

- `samples/ConsoleDemo` — todos os módulos em console (Delphi e FPC). `--online` consulta CEP/CNPJ de verdade.
- `samples/VclDemo` — formulário Delphi para validar documentos, consultar CEP em segundo plano e gerar PIX.

## Compatibilidade

Delphi 10.4+ e Free Pascal 3.2+ (`{$MODE DELPHI}`). No FPC, `string` é tratada como UTF-8 (convenção Lazarus) e as consultas HTTPS usam curl com validação TLS. No Windows, o adaptador usa o curl do sistema. Nos demais sistemas, usa o curl do PATH.

## Status

O escopo previsto está implementado. A versão `0.4.0+build.5` passou nos 92 testes do Free Pascal para Windows.

- Validar a suíte DUnitX e o `VclDemo` em um ambiente Delphi compatível.
- Validar a instalação via Boss usando a tag `v0.3.0`.

## Licença

Este projeto usa **licença dupla**. O texto completo está em [LICENSE](LICENSE).

- **Uso pessoal, educacional e não comercial:** livre, nos termos da licença MIT (mantenha o aviso de copyright).
- **Uso comercial:** exige licença comercial. Isso inclui usar em produto ou serviço comercial, vender acesso ou derivados, usar em atividades com fins lucrativos e implantar em empresas.

Contato para licença comercial: ma.polli@hotmail.com
