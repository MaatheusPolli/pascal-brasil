unit PascalBrasil.Json;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

{ Leitura mínima de objetos JSON planos, sobre System.JSON (Delphi) ou
  fpjson (Free Pascal). Uso interno dos clientes de consulta. }

interface

uses
  {$IFDEF FPC}fpjson{$ELSE}System.JSON{$ENDIF};

type
  /// <summary>Objeto JSON somente leitura.</summary>
  TJsonLeitor = class
  private
    {$IFDEF FPC}
    FRaiz: TJSONData;
    {$ELSE}
    FRaiz: TJSONValue;
    {$ENDIF}
    FObjeto: TJSONObject;
  public
    /// <exception cref="EConsultaFalhou">JSON malformado ou raiz que não é objeto.</exception>
    constructor Create(const ATexto: string);
    destructor Destroy; override;
    /// <summary>True se a chave existe (mesmo com valor null).</summary>
    function Has(const AChave: string): Boolean;
    /// <summary>Valor como texto; '' se ausente ou null. Números e booleanos
    /// são convertidos para texto.</summary>
    function Str(const AChave: string): string;
  end;

implementation

uses
  SysUtils, PascalBrasil.Exceptions{$IFDEF FPC}, jsonparser{$ENDIF};

constructor TJsonLeitor.Create(const ATexto: string);
begin
  inherited Create;
  {$IFDEF FPC}
  try
    FRaiz := GetJSON(ATexto);
  except
    on E: Exception do
      raise EConsultaFalhou.Create('Resposta JSON malformada: ' + E.Message);
  end;
  {$ELSE}
  FRaiz := TJSONObject.ParseJSONValue(ATexto);
  {$ENDIF}
  if not (FRaiz is TJSONObject) then
    raise EConsultaFalhou.Create('Resposta JSON malformada ou não é um objeto');
  FObjeto := TJSONObject(FRaiz);
end;

destructor TJsonLeitor.Destroy;
begin
  FRaiz.Free;
  inherited;
end;

function TJsonLeitor.Has(const AChave: string): Boolean;
begin
  {$IFDEF FPC}
  Result := FObjeto.IndexOfName(AChave) >= 0;
  {$ELSE}
  Result := FObjeto.GetValue(AChave) <> nil;
  {$ENDIF}
end;

function TJsonLeitor.Str(const AChave: string): string;
{$IFDEF FPC}
var
  D: TJSONData;
  R: RawByteString;
begin
  D := FObjeto.Find(AChave);
  if (D = nil) or (D.JSONType = jtNull) then
    Exit('');
  if D.JSONType in [jtString, jtNumber, jtBoolean] then
    R := D.AsString
  else
    R := D.AsJSON;
  // Convenção Lazarus: string guarda UTF-8; evita conversão para a codepage do sistema.
  SetCodePage(R, DefaultSystemCodePage, False);
  Result := R;
end;
{$ELSE}
var
  V: TJSONValue;
begin
  V := FObjeto.GetValue(AChave);
  if (V = nil) or (V is TJSONNull) then
    Exit('');
  if (V is TJSONString) or (V is TJSONNumber) or (V is TJSONBool) then
    Result := V.Value
  else
    Result := V.ToJSON;
end;
{$ENDIF}

end.
