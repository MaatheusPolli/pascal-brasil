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
    procedure Pis_ValidaFormatoEDigito;
  end;

implementation

uses
  PascalBrasil.Types, PascalBrasil.Pis;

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

procedure TSetupTests.Pis_ValidaFormatoEDigito;
begin
  Assert.IsTrue(TPis.IsValid('12000000004'));
  Assert.IsTrue(TPis.IsValid('120.00000.00-4'));
  Assert.IsTrue(TPis.IsValid('10000000040'));
  Assert.IsFalse(TPis.IsValid('12000000003'));
  Assert.IsFalse(TPis.IsValid('120x00000003'));
  Assert.IsFalse(TPis.IsValid('00000000000'));
  TPis.Validate('12000000004');
end;

initialization
  TDUnitX.RegisterTestFixture(TSetupTests);

end.
