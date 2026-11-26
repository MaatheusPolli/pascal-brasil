unit Tests.InscricaoEstadual;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$M+} // testes são métodos published (descobertos pelo shim no FPC)

interface

uses
  DUnitX.TestFramework;

type
  {$IFNDEF FPC}[TestFixture]{$ENDIF}
  TInscricaoEstadualTests = class
  private
    procedure ValidarInvalida;
  published
    procedure Validos_TodasAsUFs;
    procedure UltimoDigitoAlterado_Invalido;
    procedure CobreAs27UFs;
    procedure Prefixo_Errado_Invalido;
    procedure TamanhoErrado_Invalido;
    procedure Letras_Invalido;
    procedure UFDesconhecida_Invalido;
    procedure Isento;
    procedure Validate_Invalida_Levanta;
  end;

implementation

uses
  SysUtils, PascalBrasil.Types, PascalBrasil.InscricaoEstadual, PascalBrasil.Exceptions;

type
  TCaso = record
    UF: string;
    IE: string;
  end;

// Fixture: exemplos dos roteiros de conferência do SINTEGRA (mesma tabela do DocGuard).
const
  VALIDAS: array[0..33] of TCaso = (
    (UF: 'AC'; IE: '01.004.823/001-12'),
    (UF: 'AL'; IE: '240000048'),
    (UF: 'AP'; IE: '030123459'),
    (UF: 'AM'; IE: '99.999.999-0'),
    (UF: 'BA'; IE: '123456-63'),        // 8 dígitos, módulo 10
    (UF: 'BA'; IE: '612345-57'),        // 8 dígitos, módulo 11
    (UF: 'BA'; IE: '1000003-06'),       // 9 dígitos
    (UF: 'CE'; IE: '06000001-5'),
    (UF: 'DF'; IE: '07300001001-09'),
    (UF: 'ES'; IE: '999999990'),
    (UF: 'GO'; IE: '10.987.654-7'),
    (UF: 'MA'; IE: '120000385'),
    (UF: 'MT'; IE: '0013000001-9'),
    (UF: 'MS'; IE: '283331232'),
    (UF: 'MG'; IE: '062.307.904/0081'),
    (UF: 'PA'; IE: '15-999999-5'),
    (UF: 'PB'; IE: '06000001-5'),
    (UF: 'PR'; IE: '123.45678-50'),
    (UF: 'PE'; IE: '0321418-40'),       // e-Fisco
    (UF: 'PE'; IE: '18.1.001.0000004-9'), // CACEPE (antigo)
    (UF: 'PI'; IE: '012345679'),
    (UF: 'RJ'; IE: '99.999.99-3'),
    (UF: 'RN'; IE: '20.040.040-1'),
    (UF: 'RN'; IE: '20.0.040.040-0'),   // 10 dígitos
    (UF: 'RS'; IE: '224/3658792'),
    (UF: 'RO'; IE: '0000000062521-3'),
    (UF: 'RR'; IE: '24006628-1'),
    (UF: 'SC'; IE: '251.040.852'),
    (UF: 'SP'; IE: '110.042.490.114'),
    (UF: 'SP'; IE: 'P-01100424.3/002'), // produtor rural
    (UF: 'SE'; IE: '27123456-3'),
    (UF: 'TO'; IE: '29010227836'),      // 11 dígitos (antigo)
    (UF: 'TO'; IE: '290227836'),        // 9 dígitos
    (UF: 'mt'; IE: '130000019')         // sigla minúscula, sem zeros à esquerda
  );

procedure TInscricaoEstadualTests.Validos_TodasAsUFs;
var
  C: TCaso;
begin
  for C in VALIDAS do
    Assert.IsTrue(TInscricaoEstadual.IsValid(C.UF, C.IE), C.UF + ' ' + C.IE);
end;

function TrocaUltimoDigito(const S: string): string;
var
  I: Integer;
begin
  Result := S;
  for I := Length(Result) downto 1 do
    if CharInSet(Result[I], ['0'..'9']) then
    begin
      Result[I] := Chr(Ord('0') + (Ord(Result[I]) - Ord('0') + 1) mod 10);
      Exit;
    end;
end;

procedure TInscricaoEstadualTests.UltimoDigitoAlterado_Invalido;
var
  C: TCaso;
  S: string;
begin
  for C in VALIDAS do
  begin
    S := TrocaUltimoDigito(C.IE);
    if SameText(C.UF, 'SP') and (Pos('P', C.IE) = 1) then
      Continue; // produtor rural: os 3 últimos dígitos não entram no DV
    Assert.IsFalse(TInscricaoEstadual.IsValid(C.UF, S), C.UF + ' ' + S);
  end;
end;

procedure TInscricaoEstadualTests.CobreAs27UFs;
var
  LUF: TUF;
  C: TCaso;
  LAchou: Boolean;
begin
  for LUF := Low(TUF) to High(TUF) do
  begin
    LAchou := False;
    for C in VALIDAS do
      if C.UF = UF_SIGLAS[LUF] then
        LAchou := True;
    Assert.IsTrue(LAchou, 'Sem fixture para ' + UF_SIGLAS[LUF]);
  end;
end;

procedure TInscricaoEstadualTests.Prefixo_Errado_Invalido;
begin
  Assert.IsFalse(TInscricaoEstadual.IsValid('AL', '250000048'));
  Assert.IsFalse(TInscricaoEstadual.IsValid('AC', '0200482300112'));
  Assert.IsFalse(TInscricaoEstadual.IsValid('RR', '25006628-1'));
end;

procedure TInscricaoEstadualTests.TamanhoErrado_Invalido;
begin
  Assert.IsFalse(TInscricaoEstadual.IsValid('SP', '11004249011'));
  Assert.IsFalse(TInscricaoEstadual.IsValid('RJ', '999999993'));
  Assert.IsFalse(TInscricaoEstadual.IsValid('CE', ''));
end;

procedure TInscricaoEstadualTests.Letras_Invalido;
begin
  Assert.IsFalse(TInscricaoEstadual.IsValid('CE', '06000001A'));
  Assert.IsFalse(TInscricaoEstadual.IsValid('SP', 'X01100424.3/002'));
end;

procedure TInscricaoEstadualTests.UFDesconhecida_Invalido;
begin
  Assert.IsFalse(TInscricaoEstadual.IsValid('XX', '240000048'));
end;

procedure TInscricaoEstadualTests.Isento;
begin
  Assert.IsTrue(TInscricaoEstadual.IsIsento(' isento '));
  Assert.IsFalse(TInscricaoEstadual.IsValid('SP', 'ISENTO'));
end;

procedure TInscricaoEstadualTests.ValidarInvalida;
begin
  TInscricaoEstadual.Validate('SP', '110.042.490.115');
end;

procedure TInscricaoEstadualTests.Validate_Invalida_Levanta;
begin
  Assert.WillRaise(ValidarInvalida, EDocumentoInvalido);
end;

initialization
  TDUnitX.RegisterTestFixture(TInscricaoEstadualTests);

end.
