# Rascunho — post LinkedIn

Publiquei uma biblioteca Delphi open-source com testes automatizados: **PascalBrasil** 🇧🇷

Há 20 anos a comunidade Delphi reescreve as mesmas rotinas — validar CPF, formatar CNPJ, consultar CEP, gerar PIX — quase sempre copiadas de fórum, sem testes. Resolvi juntar tudo numa lib coesa, instalável com um comando:

`boss install github.com/MaatheusPolli/pascal-brasil`

O que tem:
✅ CPF, CNPJ — já com o **CNPJ alfanumérico** que entra em vigor em 2026
✅ Inscrição Estadual das 27 UFs, cada regra comentada com a fonte do SINTEGRA
✅ PIX copia e cola, com payload idêntico ao exemplo do manual do Bacen
✅ Consulta de CEP e CNPJ com timeout, retry e fallback entre providers
✅ Máscaras de CPF, telefone, CEP e moeda

Por baixo: interfaces, records, cliente HTTP injetável (a suíte de 76 testes roda offline com mocks), exceções tipadas, XMLDoc em toda a API e CI no GitHub Actions — que também compila e testa com Free Pascal.

Contribuições e issues são bem-vindas: <link do repositório>

#Delphi #ObjectPascal #FreePascal #OpenSource #PIX
