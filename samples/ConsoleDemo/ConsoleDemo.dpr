program ConsoleDemo;

{ Demonstra cada módulo da PascalBrasil. Compila no Delphi e no Free Pascal:
    fpc -Mdelphi -Fu../../src -Fu../../src/Documentos -Fu../../src/Mascaras
        -Fu../../src/Pix -Fu../../src/Consultas ConsoleDemo.dpr
  Passe --online para também consultar CEP e CNPJ na internet. }

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$APPTYPE CONSOLE}

uses
  SysUtils,
  PascalBrasil.Exceptions,
  PascalBrasil.Version,
  PascalBrasil.Cpf,
  PascalBrasil.Pis,
  PascalBrasil.Cnpj,
  PascalBrasil.InscricaoEstadual,
  PascalBrasil.Mask,
  PascalBrasil.Pix.Chave,
  PascalBrasil.Pix.Payload,
  PascalBrasil.Cep,
  PascalBrasil.Cnpj.Consulta;

procedure Titulo(const ATexto: string);
begin
  Writeln;
  Writeln('== ', ATexto, ' ==');
end;

procedure DemoDocumentos;
var
  LCpf: string;
begin
  Titulo('Documentos');
  Writeln('PIS 120.00000.00-4 valido? ', BoolToStr(TPis.IsValid('120.00000.00-4'), True));
  Writeln('CPF 529.982.247-25 valido? ', BoolToStr(TCpf.IsValid('529.982.247-25'), True));
  Writeln('CPF 111.111.111-11 valido? ', BoolToStr(TCpf.IsValid('111.111.111-11'), True));
  LCpf := TCpf.Generate(True);
  Writeln('CPF gerado: ', LCpf);
  Writeln('CNPJ 11.222.333/0001-81 valido? ', BoolToStr(TCnpj.IsValid('11.222.333/0001-81'), True));
  Writeln('CNPJ alfanumerico 12.ABC.345/01DE-35 valido? ', BoolToStr(TCnpj.IsValid('12.ABC.345/01DE-35'), True));
  Writeln('CNPJ alfanumerico gerado: ', TCnpj.Generate(True, True));
  Writeln('IE SP 110.042.490.114 valida? ', BoolToStr(TInscricaoEstadual.IsValid('SP', '110.042.490.114'), True));
  Writeln('IE MG 062.307.904/0081 valida? ', BoolToStr(TInscricaoEstadual.IsValid('MG', '062.307.904/0081'), True));
  try
    TCpf.Validate('123.456.789-00');
  except
    on E: EDocumentoInvalido do
      Writeln('Excecao tipada: ', E.ClassName, ' - ', E.Message);
  end;
end;

procedure DemoMascaras;
begin
  Titulo('Mascaras');
  Writeln(TMask.Apply('###.###.###-##', '52998224725'));
  Writeln(TMask.Telefone('11912345678'));
  Writeln(TMask.Cep('01310100'));
  Writeln(TMask.Moeda(1234.56));
end;

procedure DemoPix;
var
  LOpcoes: TPixOptions;
  LChave: TPixChave;
begin
  Titulo('PIX copia e cola');
  LOpcoes := Default(TPixOptions);
  if not TPixChave.TryIdentificar('123E4567-E12B-12D1-A456-426655440000', LChave) then
    raise EParametroInvalido.Create('Chave PIX invalida');
  LOpcoes.Chave := LChave.Valor;
  LOpcoes.NomeRecebedor := 'Fulano de Tal';
  LOpcoes.Cidade := 'BRASILIA';
  LOpcoes.Valor := 10.50;
  LOpcoes.Txid := 'PEDIDO42';
  Writeln(TPix.GerarPayload(LOpcoes));
end;

procedure DemoConsultas;
var
  LCep: TCepClient;
  LCnpj: TCnpjClient;
  LEndereco: TEndereco;
  LEmpresa: TEmpresa;
begin
  Titulo('Consultas (online)');
  LCep := TCepClient.Create;
  try
    try
      LEndereco := LCep.Consultar('01310-100');
      Writeln(LEndereco.Logradouro, ', ', LEndereco.Bairro, ' - ', LEndereco.Cidade, '/', LEndereco.UF,
        ' [', LEndereco.Provider, ']');
    except
      on E: EConsultaFalhou do
      begin
        Writeln('Falha CEP: ', E.ClassName, ' - ', E.Message);
        ExitCode := 1;
      end;
    end;
  finally
    LCep.Free;
  end;
  LCnpj := TCnpjClient.Create;
  try
    try
      LEmpresa := LCnpj.Consultar('00.000.000/0001-91');
      Writeln(LEmpresa.RazaoSocial, ' - ', LEmpresa.Situacao, ' [', LEmpresa.Provider, ']');
    except
      on E: EConsultaFalhou do
      begin
        Writeln('Falha CNPJ: ', E.ClassName, ' - ', E.Message);
        ExitCode := 1;
      end;
    end;
  finally
    LCnpj.Free;
  end;
end;

function Online: Boolean;
var
  I: Integer;
begin
  for I := 1 to ParamCount do
    if SameText(ParamStr(I), '--online') then
      Exit(True);
  Result := False;
end;

begin
  try
    if ParamStr(1) = '--version' then
    begin
      Writeln(PascalBrasilFullVersion);
      Exit;
    end;
    DemoDocumentos;
    DemoMascaras;
    DemoPix;
    if Online then
      DemoConsultas
    else
      Writeln(sLineBreak, '(use --online para consultar CEP/CNPJ)');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
