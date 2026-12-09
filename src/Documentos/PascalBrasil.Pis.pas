unit PascalBrasil.Pis;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

type
  /// <summary>Validacao local do digito verificador de PIS/PASEP.</summary>
  TPis = record
  public
    /// <summary>Aceita 11 digitos ou a mascara 000.00000.00-0.</summary>
    class function IsValid(const AValue: string): Boolean; static;
    /// <summary>Levanta EDocumentoInvalido se IsValid retornar False.</summary>
    class procedure Validate(const AValue: string); static;
  end;

implementation

uses
  SysUtils, PascalBrasil.Types, PascalBrasil.Modulo11, PascalBrasil.Exceptions;

class function TPis.IsValid(const AValue: string): Boolean;
var
  LValor, LDigitos: string;
  LDv: Integer;
begin
  LValor := Trim(AValue);
  LDigitos := OnlyDigits(LValor);
  if Length(LDigitos) <> 11 then
    Exit(False);
  if LValor <> LDigitos then
    if LValor <> Copy(LDigitos, 1, 3) + '.' + Copy(LDigitos, 4, 5) + '.' +
      Copy(LDigitos, 9, 2) + '-' + LDigitos[11] then
      Exit(False);
  if LDigitos = StringOfChar(LDigitos[1], 11) then
    Exit(False);
  LDv := TModulo11.Digito(TModulo11.DeString(Copy(LDigitos, 1, 10)), 9);
  Result := LDv = Ord(LDigitos[11]) - Ord('0');
end;

class procedure TPis.Validate(const AValue: string);
begin
  if not IsValid(AValue) then
    raise EDocumentoInvalido.Create('PIS/PASEP invalido');
end;

end.
