unit Tests.Cnpj;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$M+} // testes são métodos published (descobertos pelo shim no FPC)

interface

uses
  DUnitX.TestFramework;

type
  {$IFNDEF FPC}[TestFixture]{$ENDIF}
  TCnpjTests = class
  private
    procedure FormatarCurto;
    procedure ValidarInvalido;
  published
    procedure IsValid_AceitaValidos;
    procedure IsValid_RejeitaInvalidos;
    procedure CalcularDV_Conhecido;
    procedure Format_AplicaMascara;
    procedure Format_TamanhoErrado_Levanta;
    procedure Unformat_RemoveMascara;
    procedure Validate_Invalido_Levanta;
    procedure Generate_ProduzValidos;
  end;

implementation

uses
  PascalBrasil.Cnpj, PascalBrasil.Exceptions;

const
  VALIDOS: array[0..3] of string = ('11.222.333/0001-81', '11222333000181',
    ' 11.222.333/0001-81 ', '00.000.000/0001-91');
  INVALIDOS: array[0..7] of string = ('', '11.222.333/0001-80', '11222333000180',
    '00.000.000/0000-00', '11111111111111', '1122233300018', '112223330001810',
    '11.222.333/0001-8A');

procedure TCnpjTests.IsValid_AceitaValidos;
var
  S: string;
begin
  for S in VALIDOS do
    Assert.IsTrue(TCnpj.IsValid(S), S);
end;

procedure TCnpjTests.IsValid_RejeitaInvalidos;
var
  S: string;
begin
  for S in INVALIDOS do
    Assert.IsFalse(TCnpj.IsValid(S), S);
end;

procedure TCnpjTests.CalcularDV_Conhecido;
begin
  Assert.AreEqual('81', TCnpj.CalcularDV('112223330001'));
end;

procedure TCnpjTests.Format_AplicaMascara;
begin
  Assert.AreEqual('11.222.333/0001-81', TCnpj.Format('11222333000181'));
end;

procedure TCnpjTests.FormatarCurto;
begin
  TCnpj.Format('1122');
end;

procedure TCnpjTests.Format_TamanhoErrado_Levanta;
begin
  Assert.WillRaise(FormatarCurto, EDocumentoInvalido);
end;

procedure TCnpjTests.Unformat_RemoveMascara;
begin
  Assert.AreEqual('11222333000181', TCnpj.Unformat('11.222.333/0001-81'));
end;

procedure TCnpjTests.ValidarInvalido;
begin
  TCnpj.Validate('11.222.333/0001-80');
end;

procedure TCnpjTests.Validate_Invalido_Levanta;
begin
  Assert.WillRaise(ValidarInvalido, EDocumentoInvalido);
end;

procedure TCnpjTests.Generate_ProduzValidos;
var
  I: Integer;
  S: string;
begin
  for I := 1 to 200 do
  begin
    S := TCnpj.Generate;
    Assert.AreEqual(14, Length(S));
    Assert.IsFalse(TCnpj.IsAlfanumerico(S), S);
    Assert.IsTrue(TCnpj.IsValid(S), S);
  end;
  S := TCnpj.Generate(True);
  Assert.AreEqual(18, Length(S));
  Assert.IsTrue(TCnpj.IsValid(S), S);
end;

initialization
  TDUnitX.RegisterTestFixture(TCnpjTests);

end.
