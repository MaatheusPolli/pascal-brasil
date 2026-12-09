# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/); versionamento [SemVer](https://semver.org/lang/pt-BR/).

## [Não lançado]

## [0.3.0] — build 4

- `TPixChave.TryIdentificar` identifica e normaliza chaves Pix de CPF, CNPJ, e-mail, telefone E.164 e EVP antes da geração do BR Code.

## [0.2.1] — build 3

- O gerador PIX rejeita valores que excedem o campo EMV ou arredondam para zero. O leitor aceita valores externos com até duas casas decimais e rejeita campos duplicados ou vazios nos níveis que interpreta.

## [0.2.0] — build 2

- Leitura de PIX estático com CRC e campos obrigatórios validados por `TPix.LerPayload`.
- Consultas aceitam CEP de oito dígitos ou no formato `00000-000`. Testes cobrem o fallback de CNPJ alfanumérico com provedores simulados.
- CI FPC no Windows e Linux. O exemplo VCL busca CEP em segundo plano e informa erros perto dos campos.

## [0.1.1] — build 1

- Versão e número de build disponíveis na biblioteca e no exemplo de console, com validação e identificação de artefatos na CI.
- O transporte padrão do Free Pascal verifica cadeia de certificados e hostname com curl e exige HTTPS.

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
