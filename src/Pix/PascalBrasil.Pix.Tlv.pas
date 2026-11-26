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
  P, LTam: Integer;
  LItem: TTlvItem;
begin
  SetLength(Result, 0);
  P := 1;
  while P <= Length(ADados) do
  begin
    if (P + 3 > Length(ADados)) or not TryStrToInt(Copy(ADados, P + 2, 2), LTam) then
      raise EParametroInvalido.CreateFmt('TLV malformado na posição %d', [P]);
    if P + 3 + LTam > Length(ADados) + 1 then
      raise EParametroInvalido.CreateFmt('TLV truncado na posição %d', [P]);
    LItem.Id := Copy(ADados, P, 2);
    LItem.Valor := Copy(ADados, P + 4, LTam);
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := LItem;
    Inc(P, 4 + LTam);
  end;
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
