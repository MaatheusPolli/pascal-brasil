unit PascalBrasil.Pix.Crc16;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

type
  /// <summary>CRC16-CCITT (polinômio $1021, valor inicial $FFFF), exigido pelo BR Code.</summary>
  TCrc16 = record
  public
    /// <summary>Calcula o CRC sobre os bytes UTF-8 de AValue.</summary>
    class function Calcular(const AValue: string): Word; static;
    /// <summary>CRC em 4 dígitos hexadecimais maiúsculos (ex.: '29B1').</summary>
    class function CalcularHex(const AValue: string): string; static;
  end;

implementation

uses
  SysUtils;

class function TCrc16.Calcular(const AValue: string): Word;
var
  LBytes: {$IFDEF FPC}RawByteString{$ELSE}UTF8String{$ENDIF};
  I, J: Integer;
begin
  {$IFDEF FPC}
  LBytes := AValue;
  {$ELSE}
  LBytes := UTF8String(AValue);
  {$ENDIF}
  Result := $FFFF;
  for I := 1 to Length(LBytes) do
  begin
    Result := Result xor (Word(Ord(LBytes[I])) shl 8);
    for J := 1 to 8 do
      if (Result and $8000) <> 0 then
        Result := Word((Result shl 1) xor $1021)
      else
        Result := Word(Result shl 1);
  end;
end;

class function TCrc16.CalcularHex(const AValue: string): string;
begin
  Result := IntToHex(Calcular(AValue), 4);
end;

end.
