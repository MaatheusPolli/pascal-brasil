unit Tests.CnpjAlfanumerico;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$M+} // testes são métodos published (descobertos pelo shim no FPC)

interface

uses
  DUnitX.TestFramework;

type
  {$IFNDEF FPC}[TestFixture]{$ENDIF}
  TCnpjAlfanumericoTests = class
  published
    procedure ExemploReceita_Valido;
    procedure Minusculas_SaoNormalizadas;
    procedure DvComLetra_Invalido;
    procedure CaractereEspecial_Invalido;
    procedure CalcularDV_Alfanumerico;
    procedure Format_PreservaLetras;
    procedure Generate_Alfanumerico_ProduzValidos;
  end;

implementation

uses
  PascalBrasil.Cnpj;

// Exemplo publicado pela Receita Federal para o CNPJ alfanumérico.
const
  EXEMPLO = '12.ABC.345/01DE-35';

procedure TCnpjAlfanumericoTests.ExemploReceita_Valido;
begin
  Assert.IsTrue(TCnpj.IsValid(EXEMPLO));
  Assert.IsTrue(TCnpj.IsValid('12ABC34501DE35'));
  Assert.IsTrue(TCnpj.IsAlfanumerico(EXEMPLO));
  Assert.IsFalse(TCnpj.IsValid('12ABC34501DE36'));
  Assert.IsFalse(TCnpj.IsValid('12ABC34501DF35'));
end;

procedure TCnpjAlfanumericoTests.Minusculas_SaoNormalizadas;
begin
  Assert.IsTrue(TCnpj.IsValid('12.abc.345/01de-35'));
  Assert.AreEqual('12ABC34501DE35', TCnpj.Unformat('12.abc.345/01de-35'));
end;

procedure TCnpjAlfanumericoTests.DvComLetra_Invalido;
begin
  Assert.IsFalse(TCnpj.IsValid('12ABC34501DE3A'));
end;

procedure TCnpjAlfanumericoTests.CaractereEspecial_Invalido;
begin
  Assert.IsFalse(TCnpj.IsValid('12ABC3450*DE35'));
  Assert.IsFalse(TCnpj.IsValid('12ÁBC34501DE35'));
end;

procedure TCnpjAlfanumericoTests.CalcularDV_Alfanumerico;
begin
  Assert.AreEqual('35', TCnpj.CalcularDV('12ABC34501DE'));
end;

procedure TCnpjAlfanumericoTests.Format_PreservaLetras;
begin
  Assert.AreEqual(EXEMPLO, TCnpj.Format('12abc34501de35'));
end;

procedure TCnpjAlfanumericoTests.Generate_Alfanumerico_ProduzValidos;
var
  I: Integer;
  S: string;
begin
  for I := 1 to 200 do
  begin
    S := TCnpj.Generate(False, True);
    Assert.AreEqual(14, Length(S));
    Assert.IsTrue(TCnpj.IsValid(S), S);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TCnpjAlfanumericoTests);

end.
