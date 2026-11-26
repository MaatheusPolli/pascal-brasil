# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/); versionamento [SemVer](https://semver.org/lang/pt-BR/).

## [Não lançado]

## [0.1.0] - 2026-09-28

### Adicionado
- Estrutura do projeto, `boss.json`, CI (Delphi self-hosted + FPC).
- `PascalBrasil.Types` (`TUF`, `TryStrToUF`, `OnlyDigits`) e `PascalBrasil.Exceptions`.
- Documentos: `TModulo11`, `TCpf`, `TCnpj` (inclui CNPJ alfanumérico).
- `TInscricaoEstadual` com as regras das 27 UFs.
- `TMask` (máscaras, telefone, CEP, moeda).
- PIX: `TCrc16`, `TTlv`, `TPix.GerarPayload`.
- Consultas: `IHttpClient` com retry, `TCepClient` (ViaCEP/BrasilAPI) e `TCnpjClient` (BrasilAPI/ReceitaWS) com fallback.
- Samples `ConsoleDemo` (Delphi/FPC) e `VclDemo`; README, `docs/instalacao.md`, `docs/api.md`.
