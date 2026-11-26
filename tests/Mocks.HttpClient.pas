unit Mocks.HttpClient;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

{ IHttpClient falso: responde conforme regras registradas, sem tocar a rede. }

interface

uses
  PascalBrasil.Http;

type
  TMockRegra = record
    Trecho: string;
    Status: Integer;
    Corpo: string;
    Timeout: Boolean;
    FalhaRede: Boolean;
    /// <summary>Usos restantes; -1 = ilimitado.</summary>
    Restantes: Integer;
  end;

  TMockHttpClient = class(TInterfacedObject, IHttpClient)
  private
    FRegras: array of TMockRegra;
    FUrls: array of string;
    procedure Adicionar(const ARegra: TMockRegra);
  public
    function Get(const AUrl: string; ATimeoutMs: Integer): THttpResposta;
    /// <summary>URLs contendo ATrecho respondem AStatus/ACorpo. AVezes = -1: sempre.</summary>
    procedure Responder(const ATrecho: string; AStatus: Integer; const ACorpo: string; AVezes: Integer = -1);
    /// <summary>Idem, com o corpo lido de tests/fixtures/AFixture.</summary>
    procedure ResponderFixture(const ATrecho: string; AStatus: Integer; const AFixture: string; AVezes: Integer = -1);
    /// <summary>URLs contendo ATrecho levantam ETimeout.</summary>
    procedure SimularTimeout(const ATrecho: string; AVezes: Integer = -1);
    /// <summary>URLs contendo ATrecho levantam EConsultaFalhou (falha de rede).</summary>
    procedure SimularFalhaRede(const ATrecho: string; AVezes: Integer = -1);
    /// <summary>Quantas requisições foram feitas a URLs contendo ATrecho.</summary>
    function Chamadas(const ATrecho: string): Integer;
    function UltimaUrl: string;
  end;

/// <summary>Conteúdo de tests/fixtures/ANome (procura a pasta subindo a partir do executável).</summary>
function LerFixture(const ANome: string): string;

implementation

uses
  SysUtils, Classes, PascalBrasil.Exceptions;

function LerFixture(const ANome: string): string;
var
  LDir, LArquivo: string;
  LLista: TStringList;
  I: Integer;
begin
  LDir := ExtractFilePath(ParamStr(0));
  LArquivo := '';
  for I := 1 to 6 do
  begin
    if FileExists(LDir + 'fixtures' + PathDelim + ANome) then
      LArquivo := LDir + 'fixtures' + PathDelim + ANome
    else if FileExists(LDir + 'tests' + PathDelim + 'fixtures' + PathDelim + ANome) then
      LArquivo := LDir + 'tests' + PathDelim + 'fixtures' + PathDelim + ANome;
    if LArquivo <> '' then
      Break;
    LDir := ExtractFilePath(ExcludeTrailingPathDelimiter(LDir));
  end;
  if LArquivo = '' then
    raise Exception.CreateFmt('Fixture não encontrada: %s', [ANome]);
  LLista := TStringList.Create;
  try
    {$IFDEF FPC}
    LLista.LoadFromFile(LArquivo); // bytes UTF-8 (convenção Lazarus)
    {$ELSE}
    LLista.LoadFromFile(LArquivo, TEncoding.UTF8);
    {$ENDIF}
    Result := LLista.Text;
  finally
    LLista.Free;
  end;
end;

procedure TMockHttpClient.Adicionar(const ARegra: TMockRegra);
begin
  SetLength(FRegras, Length(FRegras) + 1);
  FRegras[High(FRegras)] := ARegra;
end;

procedure TMockHttpClient.Responder(const ATrecho: string; AStatus: Integer;
  const ACorpo: string; AVezes: Integer);
var
  R: TMockRegra;
begin
  R := Default(TMockRegra);
  R.Trecho := ATrecho;
  R.Status := AStatus;
  R.Corpo := ACorpo;
  R.Restantes := AVezes;
  Adicionar(R);
end;

procedure TMockHttpClient.ResponderFixture(const ATrecho: string; AStatus: Integer;
  const AFixture: string; AVezes: Integer);
begin
  Responder(ATrecho, AStatus, LerFixture(AFixture), AVezes);
end;

procedure TMockHttpClient.SimularTimeout(const ATrecho: string; AVezes: Integer);
var
  R: TMockRegra;
begin
  R := Default(TMockRegra);
  R.Trecho := ATrecho;
  R.Timeout := True;
  R.Restantes := AVezes;
  Adicionar(R);
end;

procedure TMockHttpClient.SimularFalhaRede(const ATrecho: string; AVezes: Integer);
var
  R: TMockRegra;
begin
  R := Default(TMockRegra);
  R.Trecho := ATrecho;
  R.FalhaRede := True;
  R.Restantes := AVezes;
  Adicionar(R);
end;

function TMockHttpClient.Get(const AUrl: string; ATimeoutMs: Integer): THttpResposta;
var
  I: Integer;
begin
  SetLength(FUrls, Length(FUrls) + 1);
  FUrls[High(FUrls)] := AUrl;
  for I := 0 to High(FRegras) do
    if (Pos(FRegras[I].Trecho, AUrl) > 0) and (FRegras[I].Restantes <> 0) then
    begin
      if FRegras[I].Restantes > 0 then
        Dec(FRegras[I].Restantes);
      if FRegras[I].Timeout then
        raise ETimeout.CreateFmt('Tempo esgotado ao consultar %s', [AUrl]);
      if FRegras[I].FalhaRede then
        raise EConsultaFalhou.Create('Falha de rede simulada: ' + AUrl);
      Result.StatusCode := FRegras[I].Status;
      Result.Corpo := FRegras[I].Corpo;
      Exit;
    end;
  raise EConsultaFalhou.Create('Mock sem regra para ' + AUrl);
end;

function TMockHttpClient.Chamadas(const ATrecho: string): Integer;
var
  S: string;
begin
  Result := 0;
  for S in FUrls do
    if Pos(ATrecho, S) > 0 then
      Inc(Result);
end;

function TMockHttpClient.UltimaUrl: string;
begin
  if Length(FUrls) = 0 then
    Result := ''
  else
    Result := FUrls[High(FUrls)];
end;

end.
