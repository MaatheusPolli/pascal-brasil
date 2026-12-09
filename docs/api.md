# Referência da API

Todas as funções públicas também têm XMLDoc no código (aparece no Code Insight).

## PascalBrasil.Types

| Membro | Descrição |
|--------|-----------|
| `TUF` | enum das 27 UFs (`ufAC` … `ufTO`) |
| `UF_SIGLAS[TUF]` | sigla de cada UF |
| `TryStrToUF(Sigla, out UF): Boolean` | converte 'sp', ' SP ' etc. |
| `OnlyDigits(S): string` | somente 0-9 |

## PascalBrasil.Exceptions

`EPascalBrasil` → `EDocumentoInvalido`, `EParametroInvalido`, `EConsultaFalhou` (`StatusCode`) → `ETimeout`.

## Documentos

### TCpf
| Método | Descrição |
|--------|-----------|
| `IsValid(S): Boolean` | com ou sem máscara; rejeita sequências repetidas |
| `Validate(S)` | levanta `EDocumentoInvalido` |
| `Format(S): string` | `000.000.000-00`; exige 11 dígitos |
| `Unformat(S): string` | só dígitos |
| `Generate(Formatado = False): string` | CPF válido aleatório |
| `CalcularDV(Base9): string` | 2 dígitos verificadores |

### TCnpj
Mesmos métodos de `TCpf`, mais:
| Método | Descrição |
|--------|-----------|
| `Generate(Formatado = False; Alfanumerico = False)` | matriz (`0001`); raiz com letras se `Alfanumerico` |
| `IsAlfanumerico(S): Boolean` | contém letras |

CNPJ alfanumérico: posições 1–12 aceitam `0-9A-Z` (minúsculas são normalizadas), DVs numéricos; valor de cada caractere = `Ord(c) - 48`, pesos 2..9.

### TPis

A unidade `PascalBrasil.Pis` oferece `IsValid(S): Boolean` e `Validate(S)`. A validação local usa módulo 11, aceita 11 dígitos ou a máscara `000.00000.00-0` e rejeita sequências repetidas. `Validate` levanta `EDocumentoInvalido` quando a validação falha. Existência e titularidade dependem de consulta cadastral.

### TInscricaoEstadual
| Método | Descrição |
|--------|-----------|
| `IsValid(UF: string; Valor): Boolean` / `IsValid(UF: TUF; Valor)` | máscara ignorada; sigla inválida → False |
| `Validate(UF, Valor)` | levanta `EDocumentoInvalido` |
| `IsIsento(Valor): Boolean` | 'ISENTO' (IsValid retorna False para ele) |
| `Unformat(Valor): string` | remove `. - /` e espaços |

Formatos aceitos por UF: AC 13 · AL 9 · AP 9 · AM 9 · BA 8 ou 9 · CE 9 · DF 13 · ES 9 · GO 9 · MA 9 · MT até 11 · MS 9 · MG 13 · PA 9 · PB 9 · PR 10 · PE 9 (e-Fisco) ou 14 (CACEPE) · PI 9 · RJ 8 · RN 9 ou 10 · RS 10 · RO 14 · RR 9 · SC 9 · SP 12 ou produtor rural `P` + 12 · SE 9 · TO 9 ou 11.

### TModulo11
`SomaPonderada(Valores, MaxPeso)`, `Digito(Valores, MaxPeso)`, `DeString(S)` — núcleo reutilizável do dígito verificador.

## Máscaras — TMask
| Método | Descrição |
|--------|-----------|
| `Apply(Mascara, Valor)` | `#` = próximo caractere alfanumérico; parcial; excesso descartado |
| `Remove(Valor)` | só letras e dígitos |
| `Telefone(Valor)` | 8, 9, 10 ou 11 dígitos; DDI 55 descartado |
| `Cep(Valor)` | `00000-000` |
| `Moeda(Valor: Currency)` | `R$ 1.234,56` / `-R$ 0,50`, independente do locale |

A consulta aceita CEP como `01310100` ou `01310-100`, com espaços externos opcionais.

## PIX

`TPixChave.TryIdentificar(Entrada, Chave): Boolean`, na unidade `PascalBrasil.Pix.Chave`, identifica o tipo e retorna o valor canônico. CPF e CNPJ aceitam a máscara usual e têm os dígitos verificadores conferidos. E-mail e EVP saem em minúsculas. Para telefone, informe a forma internacional E.164 com `+` e código de país. A validação é local e verifica formato e dígitos, sem consultar titularidade ou cadastro.

```pascal
if TPixChave.TryIdentificar('Loja@Exemplo.com', LChave) then
  LOpcoes.Chave := LChave.Valor;
```

[Formatos de chave da API DICT](https://www.bcb.gov.br/content/estabilidadefinanceira/pix/API-DICT.html).

`TPix.LerPayload(Payload): TPixOptions` extrai chave, nome, cidade, descrição, valor e TxID de um BR Code estático com conta PIX no campo 26. Valida CRC, ordem dos indicadores de formato e CRC, campos obrigatórios e formato do valor. Rejeita IDs duplicados e campos vazios no nível principal e nos grupos 26 e 62. O valor informado deve ser positivo e ocupar até 13 caracteres no BR Code. O gerador usa duas casas decimais. Valor omitido retorna zero e TxID livre retorna `***`. Payload inválido ou incompatível levanta `EParametroInvalido`.

```pascal
LOpcoes := TPix.LerPayload(LCodigoPix);
Writeln(LOpcoes.NomeRecebedor);
```

### TPixOptions (record)
`Chave`, `NomeRecebedor` (≤ 25), `Cidade` (≤ 15), `Valor` (0 = livre), `Txid` (≤ 25 alfanuméricos; vazio = `***`), `Descricao`.

### TPix
| Método | Descrição |
|--------|-----------|
| `GerarPayload(Opcoes): string` | BR Code estático com CRC16; `EParametroInvalido` em dados inválidos |
| `ValidarCrc(Payload): Boolean` | confere o CRC final |
| `Normalizar(S): string` | remove acentos e caracteres fora do ASCII |

### TTlv / TCrc16
`TTlv.Encode(Id, Valor)`, `TTlv.Decode(Dados): TTlvItems`, `TTlv.Find(Itens, Id)`; `TCrc16.Calcular(S): Word`, `TCrc16.CalcularHex(S): string`.

## Consultas

### PascalBrasil.Http
| Membro | Descrição |
|--------|-----------|
| `IHttpClient.Get(Url, TimeoutMs): THttpResposta` | contrato injetável; `ETimeout`/`EConsultaFalhou` em falha de rede, status HTTP na resposta |
| `THttpResposta` | `StatusCode`, `Corpo` |
| `TConsultaConfig` | `TimeoutMs` (5000), `Tentativas` (2), `IntervaloMs` (300); `TConsultaConfig.Padrao` |
| `NovoHttpClient` | implementação padrão (System.Net.HttpClient no Delphi, curl no Free Pascal) |
| `GetComRetry(Http, Url, Config)` | repete em timeout, falha de rede e 5xx |

### TCepClient
`Create(Http = nil)`, `Consultar(Cep): TEndereco`, `Providers` (`cpViaCep`, `cpBrasilApi`), `Config`.
`TEndereco`: `Cep`, `Logradouro`, `Complemento`, `Bairro`, `Cidade`, `UF`, `Ibge`, `Provider`.

### TCnpjClient
`Create(Http = nil)`, `Consultar(Cnpj): TEmpresa`, `Providers` (`cnBrasilApi`, `cnReceitaWs`), `Config`.
`TEmpresa`: `Cnpj`, `RazaoSocial`, `NomeFantasia`, `Situacao`, `Logradouro`, `Numero`, `Complemento`, `Bairro`, `Municipio`, `UF`, `Cep`, `DataAbertura`, `Provider`.

### Semântica de erros das consultas
1. Formato inválido → `EDocumentoInvalido`, sem requisição.
2. Providers tentados em ordem; timeout, falha de rede, HTTP de erro ou JSON malformado passam para o próximo.
3. Algum provider disse "não encontrado" e nenhum teve sucesso → `EConsultaFalhou` com `StatusCode = 404`.
4. Todos falharam e o último por timeout → `ETimeout`; senão → `EConsultaFalhou`.
