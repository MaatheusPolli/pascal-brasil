unit Tests.Pix.Crc16;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$M+} // testes são métodos published (descobertos pelo shim no FPC)

interface

uses
  DUnitX.TestFramework;

type
  {$IFNDEF FPC}[TestFixture]{$ENDIF}
  TCrc16Tests = class
  published
    procedure VetorCanonico;
    procedure Utf8_UsaBytesOriginais;
    procedure Vazio_ValorInicial;
    procedure Hex_QuatroDigitosMaiusculos;
  end;

implementation

uses
  PascalBrasil.Pix.Crc16;

procedure TCrc16Tests.VetorCanonico;
begin
  Assert.AreEqual('29B1', TCrc16.CalcularHex('123456789'));
  Assert.AreEqual($29B1, Integer(TCrc16.Calcular('123456789')));
end;

procedure TCrc16Tests.Vazio_ValorInicial;
begin
  Assert.AreEqual('FFFF', TCrc16.CalcularHex(''));
end;

procedure TCrc16Tests.Hex_QuatroDigitosMaiusculos;
begin
  Assert.AreEqual(4, Length(TCrc16.CalcularHex('A')));
end;

procedure TCrc16Tests.Utf8_UsaBytesOriginais;
var
  S: string;
begin
  S := {$IFDEF FPC}#$C3#$A9{$ELSE}#$00E9{$ENDIF};
  Assert.AreEqual('7ACB', TCrc16.CalcularHex(S));
end;

initialization
  TDUnitX.RegisterTestFixture(TCrc16Tests);

end.
