unit Tests.Cpf;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$M+} // testes são métodos published (descobertos pelo shim no FPC)

interface

uses
  DUnitX.TestFramework;

type
  {$IFNDEF FPC}[TestFixture]{$ENDIF}
  TCpfTests = class
  private
    procedure FormatarCurto;
    procedure ValidarInvalido;
  published
    procedure Modulo11_PesosComCiclo;
    procedure IsValid_AceitaValidos;
    procedure IsValid_RejeitaInvalidos;
    procedure Format_AplicaMascara;
    procedure Format_TamanhoErrado_Levanta;
    procedure Unformat_RemoveMascara;
    procedure Validate_Invalido_Levanta;
    procedure Generate_ProduzValidos;
  end;

implementation

uses
  PascalBrasil.Cpf, PascalBrasil.Modulo11, PascalBrasil.Exceptions;

const
  VALIDOS: array[0..4] of string = ('529.982.247-25', '52998224725',
    '111.444.777-35', ' 11144477735 ', '000.000.001-91');
  INVALIDOS: array[0..9] of string = ('', '529.982.247-24', '52998224735',
    '111.111.111-11', '00000000000', '5299822472', '529982247250',
    '529.982.247-2X', 'abc', '529 982 247 25');

procedure TCpfTests.Modulo11_PesosComCiclo;
var
  V: TDigitos;
begin
  V := TModulo11.DeString('1111');
  // pesos 5,4,3,2 sem ciclo = 14; com ciclo em 3 → 3,2,3,2 = 10
  Assert.AreEqual(14, TModulo11.SomaPonderada(V, 99));
  Assert.AreEqual(10, TModulo11.SomaPonderada(V, 3));
end;

procedure TCpfTests.IsValid_AceitaValidos;
var
  S: string;
begin
  for S in VALIDOS do
    Assert.IsTrue(TCpf.IsValid(S), S);
end;

procedure TCpfTests.IsValid_RejeitaInvalidos;
var
  S: string;
begin
  for S in INVALIDOS do
    Assert.IsFalse(TCpf.IsValid(S), S);
end;

procedure TCpfTests.Format_AplicaMascara;
begin
  Assert.AreEqual('529.982.247-25', TCpf.Format('52998224725'));
  Assert.AreEqual('529.982.247-25', TCpf.Format('529.982.247-25'));
end;

procedure TCpfTests.FormatarCurto;
begin
  TCpf.Format('123');
end;

procedure TCpfTests.Format_TamanhoErrado_Levanta;
begin
  Assert.WillRaise(FormatarCurto, EDocumentoInvalido);
end;

procedure TCpfTests.Unformat_RemoveMascara;
begin
  Assert.AreEqual('52998224725', TCpf.Unformat('529.982.247-25'));
end;

procedure TCpfTests.ValidarInvalido;
begin
  TCpf.Validate('529.982.247-24');
end;

procedure TCpfTests.Validate_Invalido_Levanta;
begin
  Assert.WillRaise(ValidarInvalido, EDocumentoInvalido);
end;

procedure TCpfTests.Generate_ProduzValidos;
var
  I: Integer;
  S: string;
begin
  for I := 1 to 200 do
  begin
    S := TCpf.Generate;
    Assert.AreEqual(11, Length(S));
    Assert.IsTrue(TCpf.IsValid(S), S);
  end;
  S := TCpf.Generate(True);
  Assert.AreEqual(14, Length(S));
  Assert.IsTrue(TCpf.IsValid(S), S);
end;

initialization
  TDUnitX.RegisterTestFixture(TCpfTests);

end.
