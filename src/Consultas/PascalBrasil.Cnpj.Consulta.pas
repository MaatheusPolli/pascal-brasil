unit PascalBrasil.Cnpj.Consulta;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

uses
  PascalBrasil.Http;

type
  /// <summary>Dados cadastrais de uma empresa.</summary>
  TEmpresa = record
    Cnpj: string;
    RazaoSocial: string;
    NomeFantasia: string;
    /// <summary>Situação cadastral (ex.: 'ATIVA').</summary>
    Situacao: string;
    Logradouro: string;
    Numero: string;
    Complemento: string;
    Bairro: string;
    Municipio: string;
    UF: string;
    Cep: string;
    /// <summary>Data de abertura como devolvida pelo provider.</summary>
    DataAbertura: string;
    Provider: string;
  end;

  /// <summary>Serviços públicos de CNPJ suportados.</summary>
  TCnpjProvider = (cnBrasilApi, cnReceitaWs);
  TCnpjProviders = array of TCnpjProvider;

  /// <summary>Consulta de CNPJ com provider configurável e fallback.</summary>
  TCnpjClient = class
  private
    FHttp: IHttpClient;
    FProviders: TCnpjProviders;
    FConfig: TConsultaConfig;
  public
    /// <param name="AHttp">Cliente HTTP; nil usa <see cref="NovoHttpClient"/>.</param>
    constructor Create(const AHttp: IHttpClient = nil);
    /// <summary>Consulta o CNPJ, tentando os providers em ordem.</summary>
    /// <exception cref="EDocumentoInvalido">CNPJ inválido (nenhuma requisição é feita).</exception>
    /// <exception cref="EConsultaFalhou">Não encontrado (StatusCode 404) ou todos os providers falharam.</exception>
    /// <exception cref="ETimeout">Todos os providers falharam e o último por timeout.</exception>
    function Consultar(const ACnpj: string): TEmpresa;
    /// <summary>Ordem de tentativa. Padrão: BrasilAPI, ReceitaWS.</summary>
    property Providers: TCnpjProviders read FProviders write FProviders;
    property Config: TConsultaConfig read FConfig write FConfig;
  end;

implementation

uses
  SysUtils, PascalBrasil.Types, PascalBrasil.Exceptions, PascalBrasil.Json,
  PascalBrasil.Cnpj;

type
  TResultado = (rOk, rNaoEncontrado);

constructor TCnpjClient.Create(const AHttp: IHttpClient);
begin
  inherited Create;
  if AHttp <> nil then
    FHttp := AHttp
  else
    FHttp := NovoHttpClient;
  SetLength(FProviders, 2);
  FProviders[0] := cnBrasilApi;
  FProviders[1] := cnReceitaWs;
  FConfig := TConsultaConfig.Padrao;
end;

function ConsultarBrasilApi(const AHttp: IHttpClient; const AConfig: TConsultaConfig;
  const ACnpj: string; out AEmpresa: TEmpresa): TResultado;
var
  R: THttpResposta;
  J: TJsonLeitor;
begin
  R := GetComRetry(AHttp, 'https://brasilapi.com.br/api/cnpj/v1/' + ACnpj, AConfig);
  if R.StatusCode = 404 then
    Exit(rNaoEncontrado);
  if R.StatusCode <> 200 then
    raise EConsultaFalhou.Create(Format('BrasilAPI respondeu HTTP %d', [R.StatusCode]), R.StatusCode);
  J := TJsonLeitor.Create(R.Corpo);
  try
    AEmpresa.Cnpj := TCnpj.Unformat(J.Str('cnpj'));
    if AEmpresa.Cnpj <> ACnpj then
      raise EConsultaFalhou.Create('Resposta com CNPJ ausente ou divergente');
    AEmpresa.RazaoSocial := J.Str('razao_social');
    AEmpresa.NomeFantasia := J.Str('nome_fantasia');
    AEmpresa.Situacao := J.Str('descricao_situacao_cadastral');
    AEmpresa.Logradouro := J.Str('logradouro');
    AEmpresa.Numero := J.Str('numero');
    AEmpresa.Complemento := J.Str('complemento');
    AEmpresa.Bairro := J.Str('bairro');
    AEmpresa.Municipio := J.Str('municipio');
    AEmpresa.UF := J.Str('uf');
    AEmpresa.Cep := OnlyDigits(J.Str('cep'));
    AEmpresa.DataAbertura := J.Str('data_inicio_atividade');
    AEmpresa.Provider := 'BrasilAPI';
    Result := rOk;
  finally
    J.Free;
  end;
end;

function ConsultarReceitaWs(const AHttp: IHttpClient; const AConfig: TConsultaConfig;
  const ACnpj: string; out AEmpresa: TEmpresa): TResultado;
var
  R: THttpResposta;
  J: TJsonLeitor;
begin
  R := GetComRetry(AHttp, 'https://receitaws.com.br/v1/cnpj/' + ACnpj, AConfig);
  if R.StatusCode = 404 then
    Exit(rNaoEncontrado);
  if R.StatusCode <> 200 then
    raise EConsultaFalhou.Create(Format('ReceitaWS respondeu HTTP %d', [R.StatusCode]), R.StatusCode);
  J := TJsonLeitor.Create(R.Corpo);
  try
    // ReceitaWS responde 200 com {"status":"ERROR","message":"..."} quando não encontra.
    if SameText(J.Str('status'), 'ERROR') then
      Exit(rNaoEncontrado);
    AEmpresa.Cnpj := TCnpj.Unformat(J.Str('cnpj'));
    if AEmpresa.Cnpj <> ACnpj then
      raise EConsultaFalhou.Create('Resposta com CNPJ ausente ou divergente');
    AEmpresa.RazaoSocial := J.Str('nome');
    AEmpresa.NomeFantasia := J.Str('fantasia');
    AEmpresa.Situacao := J.Str('situacao');
    AEmpresa.Logradouro := J.Str('logradouro');
    AEmpresa.Numero := J.Str('numero');
    AEmpresa.Complemento := J.Str('complemento');
    AEmpresa.Bairro := J.Str('bairro');
    AEmpresa.Municipio := J.Str('municipio');
    AEmpresa.UF := J.Str('uf');
    AEmpresa.Cep := OnlyDigits(J.Str('cep'));
    AEmpresa.DataAbertura := J.Str('abertura');
    AEmpresa.Provider := 'ReceitaWS';
    Result := rOk;
  finally
    J.Free;
  end;
end;

function TCnpjClient.Consultar(const ACnpj: string): TEmpresa;
var
  LCnpj, LUltimoErro: string;
  LProvider: TCnpjProvider;
  LResultado: TResultado;
  LNaoEncontrado, LUltimoTimeout: Boolean;
  LUltimoStatus: Integer;
begin
  if not TCnpj.IsValid(ACnpj) then
    raise EDocumentoInvalido.CreateFmt('CNPJ inválido: "%s"', [ACnpj]);
  if Length(FProviders) = 0 then
    raise EParametroInvalido.Create('Nenhum provider de CNPJ configurado');
  LCnpj := TCnpj.Unformat(ACnpj);

  LNaoEncontrado := False;
  LUltimoTimeout := False;
  LUltimoStatus := 0;
  LUltimoErro := '';
  for LProvider in FProviders do
  begin
    Result := Default(TEmpresa);
    try
      case LProvider of
        cnBrasilApi: LResultado := ConsultarBrasilApi(FHttp, FConfig, LCnpj, Result);
      else
        LResultado := ConsultarReceitaWs(FHttp, FConfig, LCnpj, Result);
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
    raise EConsultaFalhou.Create(Format('CNPJ %s não encontrado', [LCnpj]), 404);
  if LUltimoTimeout then
    raise ETimeout.Create('Consulta de CNPJ: ' + LUltimoErro);
  raise EConsultaFalhou.Create('Consulta de CNPJ: ' + LUltimoErro, LUltimoStatus);
end;

end.
