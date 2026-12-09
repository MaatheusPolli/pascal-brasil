# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/); versionamento [SemVer](https://semver.org/lang/pt-BR/).

## [Não lançado]

- Adicionada validação local de PIS/PASEP, com exemplo e cobertura na suíte.
- Corrigida a decodificação TLV para rejeitar cabeçalhos inválidos e valores truncados.
- Consultas rejeitam respostas com identificador ausente ou divergente. O transporte padrão desabilita redirecionamentos e omite URLs e detalhes brutos nas exceções de rede.
- O CRC no FPC usa os bytes UTF-8 recebidos, sem reconversão pela página de códigos do sistema.
- O script Delphi verifica se a compilação gerou um executável novo antes de rodar a suíte.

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
