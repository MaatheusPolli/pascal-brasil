unit PascalBrasil.Cep;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

uses
  PascalBrasil.Http;

type
  /// <summary>Endereço retornado pela consulta de CEP.</summary>
  TEndereco = record
    Cep: string;
    Logradouro: string;
    Complemento: string;
    Bairro: string;
    Cidade: string;
    UF: string;
    /// <summary>Código IBGE do município (só ViaCEP).</summary>
    Ibge: string;
    /// <summary>Provider que respondeu.</summary>
    Provider: string;
  end;

  /// <summary>Serviços públicos de CEP suportados.</summary>
  TCepProvider = (cpViaCep, cpBrasilApi);
  TCepProviders = array of TCepProvider;

  /// <summary>Consulta de CEP com provider configurável e fallback.</summary>
  /// <example><code>
  /// LClient := TCepClient.Create;
  /// try
  ///   LEndereco := LClient.Consultar('01310-100');
  /// finally
  ///   LClient.Free;
  /// end;
  /// </code></example>
  TCepClient = class
  private
    FHttp: IHttpClient;
    FProviders: TCepProviders;
    FConfig: TConsultaConfig;
  public
    /// <param name="AHttp">Cliente HTTP; nil usa <see cref="NovoHttpClient"/>.</param>
    constructor Create(const AHttp: IHttpClient = nil);
    /// <summary>Consulta o CEP, tentando os providers em ordem.</summary>
    /// <exception cref="EDocumentoInvalido">CEP sem 8 dígitos (nenhuma requisição é feita).</exception>
    /// <exception cref="EConsultaFalhou">CEP não encontrado (StatusCode 404) ou todos os providers falharam.</exception>
    /// <exception cref="ETimeout">Todos os providers falharam e o último por timeout.</exception>
    function Consultar(const ACep: string): TEndereco;
    /// <summary>Ordem de tentativa. Padrão: ViaCEP, BrasilAPI.</summary>
    property Providers: TCepProviders read FProviders write FProviders;
    property Config: TConsultaConfig read FConfig write FConfig;
  end;

implementation

uses
  SysUtils, PascalBrasil.Types, PascalBrasil.Exceptions, PascalBrasil.Json;

type
  TResultado = (rOk, rNaoEncontrado);

constructor TCepClient.Create(const AHttp: IHttpClient);
begin
  inherited Create;
  if AHttp <> nil then
    FHttp := AHttp
  else
    FHttp := NovoHttpClient;
  SetLength(FProviders, 2);
  FProviders[0] := cpViaCep;
  FProviders[1] := cpBrasilApi;
  FConfig := TConsultaConfig.Padrao;
end;

function ConsultarViaCep(const AHttp: IHttpClient; const AConfig: TConsultaConfig;
  const ACep: string; out AEndereco: TEndereco): TResultado;
var
  R: THttpResposta;
  J: TJsonLeitor;
begin
  R := GetComRetry(AHttp, 'https://viacep.com.br/ws/' + ACep + '/json/', AConfig);
  if R.StatusCode <> 200 then
    raise EConsultaFalhou.Create(Format('ViaCEP respondeu HTTP %d', [R.StatusCode]), R.StatusCode);
  J := TJsonLeitor.Create(R.Corpo);
  try
    if SameText(J.Str('erro'), 'true') then
      Exit(rNaoEncontrado);
    AEndereco.Cep := OnlyDigits(J.Str('cep'));
    if AEndereco.Cep <> ACep then
      raise EConsultaFalhou.Create('Resposta com CEP ausente ou divergente');
    AEndereco.Logradouro := J.Str('logradouro');
    AEndereco.Complemento := J.Str('complemento');
    AEndereco.Bairro := J.Str('bairro');
    AEndereco.Cidade := J.Str('localidade');
    AEndereco.UF := J.Str('uf');
    AEndereco.Ibge := J.Str('ibge');
    AEndereco.Provider := 'ViaCEP';
    Result := rOk;
  finally
    J.Free;
  end;
end;

function ConsultarBrasilApi(const AHttp: IHttpClient; const AConfig: TConsultaConfig;
  const ACep: string; out AEndereco: TEndereco): TResultado;
var
  R: THttpResposta;
  J: TJsonLeitor;
begin
  R := GetComRetry(AHttp, 'https://brasilapi.com.br/api/cep/v1/' + ACep, AConfig);
  if R.StatusCode = 404 then
    Exit(rNaoEncontrado);
  if R.StatusCode <> 200 then
    raise EConsultaFalhou.Create(Format('BrasilAPI respondeu HTTP %d', [R.StatusCode]), R.StatusCode);
  J := TJsonLeitor.Create(R.Corpo);
  try
    AEndereco.Cep := OnlyDigits(J.Str('cep'));
    if AEndereco.Cep <> ACep then
      raise EConsultaFalhou.Create('Resposta com CEP ausente ou divergente');
    AEndereco.Logradouro := J.Str('street');
    AEndereco.Complemento := '';
    AEndereco.Bairro := J.Str('neighborhood');
    AEndereco.Cidade := J.Str('city');
    AEndereco.UF := J.Str('state');
    AEndereco.Ibge := '';
    AEndereco.Provider := 'BrasilAPI';
    Result := rOk;
  finally
    J.Free;
  end;
end;

function TCepClient.Consultar(const ACep: string): TEndereco;
var
  LCep, LEntrada, LUltimoErro: string;
  LProvider: TCepProvider;
  LResultado: TResultado;
  LNaoEncontrado, LUltimoTimeout: Boolean;
  LUltimoStatus: Integer;
begin
  LEntrada := Trim(ACep);
  LCep := OnlyDigits(LEntrada);
  if (Length(LCep) <> 8) or ((LEntrada <> LCep) and
    (LEntrada <> Copy(LCep, 1, 5) + '-' + Copy(LCep, 6, 3))) then
    raise EDocumentoInvalido.Create('CEP deve ter 8 dígitos ou usar o formato 00000-000');
  if Length(FProviders) = 0 then
    raise EParametroInvalido.Create('Nenhum provider de CEP configurado');

  LNaoEncontrado := False;
  LUltimoTimeout := False;
  LUltimoStatus := 0;
  LUltimoErro := '';
  for LProvider in FProviders do
  begin
    Result := Default(TEndereco);
    try
      case LProvider of
        cpViaCep: LResultado := ConsultarViaCep(FHttp, FConfig, LCep, Result);
      else
        LResultado := ConsultarBrasilApi(FHttp, FConfig, LCep, Result);
      end;
      if LResultado = rOk then
        Exit;
      LNaoEncontrado := True;
    except
      on E: EConsultaFalhou do
      begin
        LUltimoErro := E.Message;
        LUltimoStatus := E.StatusCode;
        LUltimoTimeout := E is ETimeout;
      end;
    end;
  end;

  if LNaoEncontrado then
    raise EConsultaFalhou.Create(Format('CEP %s não encontrado', [LCep]), 404);
  if LUltimoTimeout then
    raise ETimeout.Create('Consulta de CEP: ' + LUltimoErro);
  raise EConsultaFalhou.Create('Consulta de CEP: ' + LUltimoErro, LUltimoStatus);
end;

end.
