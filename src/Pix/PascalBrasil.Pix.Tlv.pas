unit PascalBrasil.Pix.Tlv;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

type
  /// <summary>Um campo EMV: ID (2 dígitos) + tamanho (2 dígitos) + valor.</summary>
  TTlvItem = record
    Id: string;
    Valor: string;
  end;
  TTlvItems = array of TTlvItem;

  /// <summary>Codificação e decodificação TLV no formato EMV-MPM do BR Code.</summary>
  TTlv = record
  public
    /// <summary>Monta 'IDTTvalor'.</summary>
    /// <exception cref="EParametroInvalido">ID fora de 00..99 ou valor com mais de 99 caracteres.</exception>
    class function Encode(const AId, AValor: string): string; static;
    /// <summary>Decodifica uma sequência TLV em itens (não recursivo).</summary>
    /// <exception cref="EParametroInvalido">Se a sequência estiver truncada ou malformada.</exception>
    class function Decode(const ADados: string): TTlvItems; static;
    /// <summary>Retorna o valor do primeiro item com AId, ou '' se ausente.</summary>
    class function Find(const AItems: TTlvItems; const AId: string): string; static;
  end;

implementation

uses
  SysUtils, PascalBrasil.Exceptions;

class function TTlv.Encode(const AId, AValor: string): string;
begin
  if (Length(AId) <> 2) or not CharInSet(AId[1], ['0'..'9']) or not CharInSet(AId[2], ['0'..'9']) then
    raise EParametroInvalido.CreateFmt('ID TLV inválido: "%s"', [AId]);
  if Length(AValor) > 99 then
    raise EParametroInvalido.CreateFmt('Campo %s excede 99 caracteres', [AId]);
  Result := AId + Format('%.2d', [Length(AValor)]) + AValor;
end;

class function TTlv.Decode(const ADados: string): TTlvItems;
var
  P, I, LTam, LCount: Integer;
begin
  Result := nil;
  LCount := 0;
  P := 1;
  while P <= Length(ADados) do
  begin
    if Length(ADados) - P < 3 then
      raise EParametroInvalido.CreateFmt('Cabeçalho TLV truncado na posição %d', [P]);
    for I := P to P + 3 do
      if not CharInSet(ADados[I], ['0'..'9']) then
        raise EParametroInvalido.CreateFmt('TLV malformado na posição %d', [P]);
    LTam := (Ord(ADados[P + 2]) - Ord('0')) * 10 + Ord(ADados[P + 3]) - Ord('0');
    if LTam > Length(ADados) - P - 3 then
      raise EParametroInvalido.CreateFmt('TLV truncado na posição %d', [P]);
    if LCount = Length(Result) then
      SetLength(Result, LCount * 2 + 8);
    Result[LCount].Id := Copy(ADados, P, 2);
    Result[LCount].Valor := Copy(ADados, P + 4, LTam);
    Inc(LCount);
    Inc(P, 4 + LTam);
  end;
  SetLength(Result, LCount);
end;

class function TTlv.Find(const AItems: TTlvItems; const AId: string): string;
var
  LItem: TTlvItem;
begin
  for LItem in AItems do
    if LItem.Id = AId then
      Exit(LItem.Valor);
  Result := '';
end;

end.
