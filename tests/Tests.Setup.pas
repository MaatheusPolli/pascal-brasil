unit Tests.Setup;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$M+} // testes são métodos published (descobertos pelo shim no FPC)

interface

uses
  DUnitX.TestFramework;

type
  {$IFNDEF FPC}[TestFixture]{$ENDIF}
  TSetupTests = class
  published
    procedure TryStrToUF_ReconheceSigla;
    procedure OnlyDigits_RemoveNaoNumericos;
  end;

implementation

uses
  PascalBrasil.Types;

procedure TSetupTests.TryStrToUF_ReconheceSigla;
var
  LUF: TUF;
begin
  Assert.IsTrue(TryStrToUF(' sp ', LUF));
  Assert.AreEqual(Ord(ufSP), Ord(LUF));
  Assert.IsFalse(TryStrToUF('XX', LUF));
end;

procedure TSetupTests.OnlyDigits_RemoveNaoNumericos;
begin
  Assert.AreEqual('12345678909', OnlyDigits('123.456.789-09'));
end;

initialization
  TDUnitX.RegisterTestFixture(TSetupTests);

end.
