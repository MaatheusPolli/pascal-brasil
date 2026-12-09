unit Tests.Cep;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$M+} // testes são métodos published (descobertos pelo shim no FPC)

interface

uses
  DUnitX.TestFramework, PascalBrasil.Http, PascalBrasil.Cep, Mocks.HttpClient;

type
  {$IFNDEF FPC}[TestFixture]{$ENDIF}
  TCepTests = class
  private
    FMock: TMockHttpClient;
    FHttp: IHttpClient; // mantém o mock vivo (contagem de referência)
    FClient: TCepClient;
    FCep: string;
    procedure Consultar;
    function ConfigSemEspera: TConsultaConfig;
  published
    {$IFNDEF FPC}[Setup]{$ENDIF}
    procedure Setup;
    {$IFNDEF FPC}[TearDown]{$ENDIF}
    procedure TearDown;
    procedure ViaCep_Sucesso_MapeiaCampos;
    procedure Url_UsaSomenteDigitos;
    procedure ViaCep_Erro_TentaBrasilApi;
    procedure ViaCep_Timeout_FallbackBrasilApi;
    procedure ViaCep_5xx_Retry_DepoisSucesso;
    procedure ViaCep_JsonMalformado_Fallback;
    procedure ViaCep_RespostaIncompleta_Fallback;
    procedure ProviderUnico_BrasilApi;
    procedure NaoEncontrado_EmTodos_Levanta404;
    procedure Timeout_EmTodos_LevantaETimeout;
    procedure FalhaRede_EmTodos_LevantaEConsultaFalhou;
    procedure CepInvalido_NaoFazRequisicao;
  end;

implementation

uses
  SysUtils, PascalBrasil.Exceptions;

procedure TCepTests.Setup;
begin
  FMock := TMockHttpClient.Create;
  FHttp := FMock;
  FClient := TCepClient.Create(FHttp);
  FClient.Config := ConfigSemEspera;
  FCep := '01310-100';
end;

procedure TCepTests.TearDown;
begin
  FClient.Free;
  FHttp := nil;
end;

function TCepTests.ConfigSemEspera: TConsultaConfig;
begin
  Result := TConsultaConfig.Padrao;
  Result.IntervaloMs := 0;
end;

procedure TCepTests.Consultar;
begin
  FClient.Consultar(FCep);
end;

procedure TCepTests.ViaCep_Sucesso_MapeiaCampos;
var
  E: TEndereco;
begin
  FMock.ResponderFixture('viacep', 200, 'viacep_ok.json');
  E := FClient.Consultar(FCep);
  Assert.AreEqual('01310100', E.Cep);
  Assert.AreEqual('Avenida Paulista', E.Logradouro);
  Assert.AreEqual('de 612 a 1510 - lado par', E.Complemento);
  Assert.AreEqual('Bela Vista', E.Bairro);
  Assert.AreEqual('SP', E.UF);
  Assert.AreEqual('3550308', E.Ibge);
  Assert.AreEqual('ViaCEP', E.Provider);
  Assert.StartsWith('S', E.Cidade);
  Assert.AreEqual(0, FMock.Chamadas('brasilapi'));
end;

procedure TCepTests.Url_UsaSomenteDigitos;
begin
  FMock.ResponderFixture('viacep', 200, 'viacep_ok.json');
  FClient.Consultar(FCep);
  Assert.AreEqual('https://viacep.com.br/ws/01310100/json/', FMock.UltimaUrl);
end;

procedure TCepTests.ViaCep_Erro_TentaBrasilApi;
var
  E: TEndereco;
begin
  FMock.ResponderFixture('viacep', 200, 'viacep_erro.json');
  FMock.ResponderFixture('brasilapi', 200, 'brasilapi_cep_ok.json');
  E := FClient.Consultar(FCep);
  Assert.AreEqual('BrasilAPI', E.Provider);
  Assert.AreEqual('Avenida Paulista', E.Logradouro);
  Assert.AreEqual('Bela Vista', E.Bairro);
  Assert.AreEqual('SP', E.UF);
end;

procedure TCepTests.ViaCep_Timeout_FallbackBrasilApi;
var
  E: TEndereco;
begin
  FMock.SimularTimeout('viacep');
  FMock.ResponderFixture('brasilapi', 200, 'brasilapi_cep_ok.json');
  E := FClient.Consultar(FCep);
  Assert.AreEqual('BrasilAPI', E.Provider);
  Assert.AreEqual(2, FMock.Chamadas('viacep'), 'deveria tentar 2x antes do fallback');
end;

procedure TCepTests.ViaCep_5xx_Retry_DepoisSucesso;
var
  E: TEndereco;
begin
  FMock.Responder('viacep', 503, 'indisponivel', 1);
  FMock.ResponderFixture('viacep', 200, 'viacep_ok.json');
  E := FClient.Consultar(FCep);
  Assert.AreEqual('ViaCEP', E.Provider);
  Assert.AreEqual(2, FMock.Chamadas('viacep'));
end;

procedure TCepTests.ViaCep_JsonMalformado_Fallback;
var
  E: TEndereco;
begin
  FMock.ResponderFixture('viacep', 200, 'malformado.json');
  FMock.ResponderFixture('brasilapi', 200, 'brasilapi_cep_ok.json');
  E := FClient.Consultar(FCep);
  Assert.AreEqual('BrasilAPI', E.Provider);
end;

procedure TCepTests.ProviderUnico_BrasilApi;
var
  LProviders: TCepProviders;
begin
  SetLength(LProviders, 1);
  LProviders[0] := cpBrasilApi;
  FClient.Providers := LProviders;
  FMock.ResponderFixture('brasilapi', 200, 'brasilapi_cep_ok.json');
  Assert.AreEqual('BrasilAPI', FClient.Consultar(FCep).Provider);
  Assert.AreEqual(0, FMock.Chamadas('viacep'));
end;

procedure TCepTests.NaoEncontrado_EmTodos_Levanta404;
begin
  FMock.ResponderFixture('viacep', 200, 'viacep_erro.json');
  FMock.Responder('brasilapi', 404, '{"message":"not found"}');
  try
    FClient.Consultar(FCep);
    Assert.Fail('Esperava EConsultaFalhou');
  except
    on E: EConsultaFalhou do
    begin
      Assert.IsFalse(E is ETimeout);
      Assert.AreEqual(404, E.StatusCode);
    end;
  end;
end;

procedure TCepTests.Timeout_EmTodos_LevantaETimeout;
begin
  FMock.SimularTimeout('viacep');
  FMock.SimularTimeout('brasilapi');
  Assert.WillRaise(Consultar, ETimeout);
end;

procedure TCepTests.FalhaRede_EmTodos_LevantaEConsultaFalhou;
begin
  FMock.SimularFalhaRede('viacep');
  FMock.Responder('brasilapi', 500, 'erro');
  Assert.WillRaise(Consultar, EConsultaFalhou);
  Assert.AreEqual(2, FMock.Chamadas('brasilapi'));
end;

procedure TCepTests.CepInvalido_NaoFazRequisicao;
begin
  FCep := '1234';
  Assert.WillRaise(Consultar, EDocumentoInvalido);
  FCep := 'CEP 01310-100';
  Assert.WillRaise(Consultar, EDocumentoInvalido);
  FCep := '0131.0100';
  Assert.WillRaise(Consultar, EDocumentoInvalido);
  Assert.AreEqual('', FMock.UltimaUrl);
end;

procedure TCepTests.ViaCep_RespostaIncompleta_Fallback;
begin
  FMock.Responder('viacep', 200, '{}');
  FMock.ResponderFixture('brasilapi', 200, 'brasilapi_cep_ok.json');
  Assert.AreEqual('BrasilAPI', FClient.Consultar(FCep).Provider);
end;

initialization
  TDUnitX.RegisterTestFixture(TCepTests);

end.
