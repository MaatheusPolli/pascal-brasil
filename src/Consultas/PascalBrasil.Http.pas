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
/// curl com verificacao TLS no Free Pascal).</summary>
function NovoHttpClient: IHttpClient;

/// <summary>GET com retry em timeout, falha de rede ou status 5xx.</summary>
/// <remarks>Após a última tentativa, relança a exceção ou devolve a resposta 5xx.</remarks>
function GetComRetry(const AHttp: IHttpClient; const AUrl: string;
  const AConfig: TConsultaConfig): THttpResposta;

implementation

uses
  SysUtils, PascalBrasil.Exceptions
  {$IFDEF FPC}, Process{$IFDEF MSWINDOWS}, Windows{$ENDIF}
  {$ELSE}, System.Net.HttpClient{$ENDIF};

class function TConsultaConfig.Padrao: TConsultaConfig;
begin
  Result.TimeoutMs := 5000;
  Result.Tentativas := 2;
  Result.IntervaloMs := 300;
end;

{$IFNDEF FPC}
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
{$ENDIF}

type
  TRtlHttpClient = class(TInterfacedObject, IHttpClient)
  public
    function Get(const AUrl: string; ATimeoutMs: Integer): THttpResposta;
  end;

{$IFDEF FPC}
function CurlExecutable: string;
{$IFDEF MSWINDOWS}
var
  LDirectory: array[0..MAX_PATH] of Char;
  LLength: Cardinal;
begin
  LLength := GetSystemDirectory(@LDirectory[0], Length(LDirectory));
  if (LLength = 0) or (LLength >= Cardinal(Length(LDirectory))) then
    Exit('');
  Result := IncludeTrailingPathDelimiter(StrPas(@LDirectory[0])) + 'curl.exe';
end;
{$ELSE}
begin
  Result := FileSearch('curl', GetEnvironmentVariable('PATH'), False);
end;
{$ENDIF}

function TRtlHttpClient.Get(const AUrl: string; ATimeoutMs: Integer): THttpResposta;
var
  LExecutable, LOutput, LTimeout: string;
  LExitStatus: Integer;
  LFormat: TFormatSettings;
begin
  if not SameText(Copy(AUrl, 1, 8), 'https://') then
    raise EConsultaFalhou.Create('A consulta exige HTTPS');
  if ATimeoutMs <= 0 then
    raise EParametroInvalido.Create('Timeout deve ser positivo');

  LExecutable := CurlExecutable;
  if (LExecutable = '') or not FileExists(LExecutable) then
    raise EConsultaFalhou.Create('Executavel curl nao encontrado');
  LFormat := DefaultFormatSettings;
  LFormat.DecimalSeparator := '.';
  LTimeout := FormatFloat('0.000', ATimeoutMs / 1000, LFormat);

  // Ignora curlrc e passa a URL como argumento literal. A validacao da cadeia
  // e do hostname fica a cargo do backend TLS do curl.
  try
    if RunCommandInDir('', LExecutable, ['--disable', '--silent', '--globoff',
      '--proto', '=https', '--tlsv1.2', '--max-time', LTimeout, '--max-filesize', '1048576',
      '--user-agent', 'PascalBrasil', '--header', 'Accept: application/json',
      '--write-out', '%{http_code}', '--', AUrl], LOutput, LExitStatus, [], swoHide) <> 0 then
      raise EConsultaFalhou.Create('Falha ao executar curl');
  except
    on E: EProcess do
      raise EConsultaFalhou.Create('Falha ao executar curl');
  end;
  case LExitStatus of
    0: ;
    28: raise ETimeout.Create('Tempo esgotado na consulta HTTP');
    60: raise EConsultaFalhou.Create('Certificado HTTPS rejeitado');
  else
    raise EConsultaFalhou.CreateFmt('Falha no transporte HTTP (curl %d)', [LExitStatus]);
  end;
  if Length(LOutput) < 3 then
    raise EConsultaFalhou.Create('Resposta HTTP sem status');
  Result.StatusCode := StrToIntDef(Copy(LOutput, Length(LOutput) - 2, 3), 0);
  if (Result.StatusCode < 100) or (Result.StatusCode > 599) then
    raise EConsultaFalhou.Create('Status HTTP invalido');
  Result.Corpo := Copy(LOutput, 1, Length(LOutput) - 3);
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
