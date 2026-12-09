unit PascalBrasil.Http;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

type
  /// <summary>Resposta HTTP simplificada.</summary>
  THttpResposta = record
    StatusCode: Integer;
    Corpo: string;
  end;

  /// <summary>Cliente HTTP injetável. Nos testes, substituído por um mock.</summary>
  /// <remarks>Implementações devem levantar ETimeout em estouro de tempo e
  /// EConsultaFalhou (StatusCode 0) em falhas de rede. Status HTTP de erro
  /// (4xx/5xx) são devolvidos na resposta, sem exceção.</remarks>
  IHttpClient = interface
    ['{7B1D0C6E-3F2A-4C8B-9E51-2A6D4F0B8C13}']
    function Get(const AUrl: string; ATimeoutMs: Integer): THttpResposta;
  end;

  /// <summary>Parâmetros de rede das consultas.</summary>
  TConsultaConfig = record
    /// <summary>Tempo limite por tentativa, em ms.</summary>
    TimeoutMs: Integer;
    /// <summary>Número total de tentativas por provider (mín. 1).</summary>
    Tentativas: Integer;
    /// <summary>Espera entre tentativas, em ms.</summary>
    IntervaloMs: Integer;
    /// <summary>Configuração padrão: 5 s, 2 tentativas, 300 ms.</summary>
    class function Padrao: TConsultaConfig; static;
  end;

/// <summary>Cria o cliente HTTP padrão (System.Net.HttpClient no Delphi;
/// fphttpclient + OpenSSL no Free Pascal).</summary>
function NovoHttpClient: IHttpClient;

/// <summary>GET com retry em timeout, falha de rede ou status 5xx.</summary>
/// <remarks>Após a última tentativa, relança a exceção ou devolve a resposta 5xx.</remarks>
function GetComRetry(const AHttp: IHttpClient; const AUrl: string;
  const AConfig: TConsultaConfig): THttpResposta;

implementation

uses
  SysUtils, Classes, PascalBrasil.Exceptions
  {$IFDEF FPC}, fphttpclient, opensslsockets{$ELSE}, System.Net.HttpClient{$ENDIF};

class function TConsultaConfig.Padrao: TConsultaConfig;
begin
  Result.TimeoutMs := 5000;
  Result.Tentativas := 2;
  Result.IntervaloMs := 300;
end;

function PareceTimeout(const AMsg: string): Boolean;
var
  M: string;
begin
  M := LowerCase(AMsg);
  Result := (Pos('timeout', M) > 0) or (Pos('timed out', M) > 0) or
    (Pos('12002', M) > 0) or (Pos('tempo limite', M) > 0);
end;

procedure RelancarComoConsulta(E: Exception);
begin
  if PareceTimeout(E.Message) then
    raise ETimeout.Create('Tempo esgotado na consulta HTTP');
  raise EConsultaFalhou.Create('Falha no transporte HTTP');
end;

type
  TRtlHttpClient = class(TInterfacedObject, IHttpClient)
  public
    function Get(const AUrl: string; ATimeoutMs: Integer): THttpResposta;
  end;

{$IFDEF FPC}
function TRtlHttpClient.Get(const AUrl: string; ATimeoutMs: Integer): THttpResposta;
var
  LClient: TFPHTTPClient;
  LStream: TStringStream;
begin
  LClient := TFPHTTPClient.Create(nil);
  LStream := TStringStream.Create('');
  try
    LClient.ConnectTimeout := ATimeoutMs;
    LClient.IOTimeout := ATimeoutMs;
    LClient.AllowRedirect := False;
    LClient.AddHeader('User-Agent', 'PascalBrasil');
    LClient.AddHeader('Accept', 'application/json');
    try
      LClient.HTTPMethod('GET', AUrl, LStream, []);
    except
      on E: Exception do
        RelancarComoConsulta(E);
    end;
    Result.StatusCode := LClient.ResponseStatusCode;
    Result.Corpo := LStream.DataString;
  finally
    LStream.Free;
    LClient.Free;
  end;
end;
{$ELSE}
function TRtlHttpClient.Get(const AUrl: string; ATimeoutMs: Integer): THttpResposta;
var
  LClient: THTTPClient;
  LResp: IHTTPResponse;
begin
  LClient := THTTPClient.Create;
  try
    LClient.HandleRedirects := False;
    LClient.ConnectionTimeout := ATimeoutMs;
    LClient.ResponseTimeout := ATimeoutMs;
    LClient.CustomHeaders['User-Agent'] := 'PascalBrasil';
    LClient.Accept := 'application/json';
    try
      LResp := LClient.Get(AUrl);
    except
      on E: Exception do
        RelancarComoConsulta(E);
    end;
    Result.StatusCode := LResp.StatusCode;
    Result.Corpo := LResp.ContentAsString(TEncoding.UTF8);
  finally
    LClient.Free;
  end;
end;
{$ENDIF}

function NovoHttpClient: IHttpClient;
begin
  Result := TRtlHttpClient.Create;
end;

function GetComRetry(const AHttp: IHttpClient; const AUrl: string;
  const AConfig: TConsultaConfig): THttpResposta;
var
  LTentativa, LMax: Integer;
begin
  LMax := AConfig.Tentativas;
  if LMax < 1 then
    LMax := 1;
  for LTentativa := 1 to LMax do
  begin
    try
      Result := AHttp.Get(AUrl, AConfig.TimeoutMs);
      if (Result.StatusCode < 500) or (LTentativa = LMax) then
        Exit;
    except
      on E: EConsultaFalhou do
        if LTentativa = LMax then
          raise;
    end;
    if AConfig.IntervaloMs > 0 then
      Sleep(AConfig.IntervaloMs);
  end;
end;

end.
