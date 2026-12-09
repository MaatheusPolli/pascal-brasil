unit Tests.Cnpj.Consulta;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$M+} // testes são métodos published (descobertos pelo shim no FPC)

interface

uses
  DUnitX.TestFramework, PascalBrasil.Http, PascalBrasil.Cnpj.Consulta, Mocks.HttpClient;

type
  {$IFNDEF FPC}[TestFixture]{$ENDIF}
  TCnpjConsultaTests = class
  private
    FMock: TMockHttpClient;
    FHttp: IHttpClient;
    FClient: TCnpjClient;
    FCnpj: string;
    procedure Consultar;
  published
    {$IFNDEF FPC}[Setup]{$ENDIF}
    procedure Setup;
    {$IFNDEF FPC}[TearDown]{$ENDIF}
    procedure TearDown;
    procedure BrasilApi_Sucesso_MapeiaCampos;
    procedure BrasilApi_404_FallbackReceitaWs;
    procedure BrasilApi_CnpjDivergente_Fallback;
    procedure Alfanumerico_EnviaSemMascaraETentaFallback;
    procedure ReceitaWs_StatusErro_NaoEncontrado;
    procedure Timeout_EmTodos_LevantaETimeout;
    procedure JsonMalformado_EmTodos_Levanta;
    procedure CnpjInvalido_NaoFazRequisicao;
  end;

implementation

uses
  SysUtils, PascalBrasil.Exceptions;

procedure TCnpjConsultaTests.Setup;
var
  LConfig: TConsultaConfig;
begin
  FMock := TMockHttpClient.Create;
  FHttp := FMock;
  FClient := TCnpjClient.Create(FHttp);
  LConfig := TConsultaConfig.Padrao;
  LConfig.IntervaloMs := 0;
  FClient.Config := LConfig;
  FCnpj := '11.222.333/0001-81';
end;

procedure TCnpjConsultaTests.TearDown;
begin
  FClient.Free;
  FHttp := nil;
end;

procedure TCnpjConsultaTests.Consultar;
begin
  FClient.Consultar(FCnpj);
end;

procedure TCnpjConsultaTests.BrasilApi_Sucesso_MapeiaCampos;
var
  E: TEmpresa;
begin
  FMock.ResponderFixture('brasilapi', 200, 'brasilapi_cnpj_ok.json');
  E := FClient.Consultar(FCnpj);
  Assert.AreEqual('https://brasilapi.com.br/api/cnpj/v1/11222333000181', FMock.UltimaUrl);
  Assert.AreEqual('11222333000181', E.Cnpj);
  Assert.AreEqual('EMPRESA EXEMPLO LTDA', E.RazaoSocial);
  Assert.AreEqual('EXEMPLO', E.NomeFantasia);
  Assert.AreEqual('ATIVA', E.Situacao);
  Assert.AreEqual('AVENIDA BRIGADEIRO FARIA LIMA', E.Logradouro);
  Assert.AreEqual('1234', E.Numero);
  Assert.AreEqual('ANDAR 10', E.Complemento);
  Assert.AreEqual('ITAIM BIBI', E.Bairro);
  Assert.AreEqual('SAO PAULO', E.Municipio);
  Assert.AreEqual('SP', E.UF);
  Assert.AreEqual('04538133', E.Cep);
  Assert.AreEqual('2010-05-20', E.DataAbertura);
  Assert.AreEqual('BrasilAPI', E.Provider);
end;

procedure TCnpjConsultaTests.BrasilApi_404_FallbackReceitaWs;
var
  E: TEmpresa;
begin
  FMock.Responder('brasilapi', 404, '{"message":"CNPJ nao encontrado"}');
  FMock.ResponderFixture('receitaws', 200, 'receitaws_ok.json');
  E := FClient.Consultar(FCnpj);
  Assert.AreEqual('ReceitaWS', E.Provider);
  Assert.AreEqual('11222333000181', E.Cnpj);
  Assert.AreEqual('EMPRESA EXEMPLO LTDA', E.RazaoSocial);
  Assert.AreEqual('04538133', E.Cep);
  Assert.AreEqual('20/05/2010', E.DataAbertura);
end;

procedure TCnpjConsultaTests.ReceitaWs_StatusErro_NaoEncontrado;
begin
  FMock.Responder('brasilapi', 404, '{}');
  FMock.ResponderFixture('receitaws', 200, 'receitaws_erro.json');
  try
    FClient.Consultar(FCnpj);
    Assert.Fail('Esperava EConsultaFalhou');
  except
    on E: EConsultaFalhou do
      Assert.AreEqual(404, E.StatusCode);
  end;
end;

procedure TCnpjConsultaTests.Timeout_EmTodos_LevantaETimeout;
begin
  FMock.SimularTimeout('brasilapi');
  FMock.SimularTimeout('receitaws');
  Assert.WillRaise(Consultar, ETimeout);
end;

procedure TCnpjConsultaTests.JsonMalformado_EmTodos_Levanta;
begin
  FMock.ResponderFixture('brasilapi', 200, 'malformado.json');
  FMock.Responder('receitaws', 200, '[1, 2, 3]');
  Assert.WillRaise(Consultar, EConsultaFalhou);
end;

procedure TCnpjConsultaTests.CnpjInvalido_NaoFazRequisicao;
begin
  FCnpj := '11.222.333/0001-80';
  Assert.WillRaise(Consultar, EDocumentoInvalido);
  Assert.AreEqual('', FMock.UltimaUrl);
end;

procedure TCnpjConsultaTests.BrasilApi_CnpjDivergente_Fallback;
begin
  FMock.Responder('brasilapi', 200, '{"cnpj":"12345678000195"}');
  FMock.ResponderFixture('receitaws', 200, 'receitaws_ok.json');
  Assert.AreEqual('ReceitaWS', FClient.Consultar(FCnpj).Provider);
end;

procedure TCnpjConsultaTests.Alfanumerico_EnviaSemMascaraETentaFallback;
var
  LEmpresa: TEmpresa;
begin
  FCnpj := '12.abc.345/01de-35';
  FMock.Responder('brasilapi.com.br/api/cnpj/v1/12ABC34501DE35', 400, '{}');
  FMock.Responder('receitaws.com.br/v1/cnpj/12ABC34501DE35', 200,
    '{"status":"OK","cnpj":"12.ABC.345/01DE-35","nome":"EMPRESA EXEMPLO"}');
  LEmpresa := FClient.Consultar(FCnpj);
  Assert.AreEqual('12ABC34501DE35', LEmpresa.Cnpj);
  Assert.AreEqual('ReceitaWS', LEmpresa.Provider);
  Assert.AreEqual(1, FMock.Chamadas('brasilapi'));
end;

initialization
  TDUnitX.RegisterTestFixture(TCnpjConsultaTests);

end.
