unit Tests.Mask;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$M+} // testes são métodos published (descobertos pelo shim no FPC)

interface

uses
  DUnitX.TestFramework;

type
  {$IFNDEF FPC}[TestFixture]{$ENDIF}
  TMaskTests = class
  published
    procedure Apply_Completo;
    procedure Apply_Parcial_SemLiteraisSobrando;
    procedure Apply_ValorMaiorQueMascara_Trunca;
    procedure Apply_IgnoraNaoAlfanumericos;
    procedure Apply_Vazio;
    procedure Remove_DeixaAlfanumericos;
    procedure Telefone_Formatos;
    procedure Cep_Formata;
    procedure Moeda_Formata;
  end;

implementation

uses
  PascalBrasil.Mask;

procedure TMaskTests.Apply_Completo;
begin
  Assert.AreEqual('529.982.247-25', TMask.Apply('###.###.###-##', '52998224725'));
  Assert.AreEqual('12.ABC.345/01DE-35', TMask.Apply('##.###.###/####-##', '12ABC34501DE35'));
end;

procedure TMaskTests.Apply_Parcial_SemLiteraisSobrando;
begin
  Assert.AreEqual('529.98', TMask.Apply('###.###.###-##', '52998'));
  Assert.AreEqual('529', TMask.Apply('###.###.###-##', '529'));
end;

procedure TMaskTests.Apply_ValorMaiorQueMascara_Trunca;
begin
  Assert.AreEqual('12345-678', TMask.Apply('#####-###', '1234567899'));
end;

procedure TMaskTests.Apply_IgnoraNaoAlfanumericos;
begin
  Assert.AreEqual('529.982.247-25', TMask.Apply('###.###.###-##', '529 982/247.25'));
end;

procedure TMaskTests.Apply_Vazio;
begin
  Assert.AreEqual('', TMask.Apply('###', ''));
  Assert.AreEqual('', TMask.Apply('', '123'));
end;

procedure TMaskTests.Remove_DeixaAlfanumericos;
begin
  Assert.AreEqual('12ABC34501DE35', TMask.Remove('12.ABC.345/01DE-35'));
end;

procedure TMaskTests.Telefone_Formatos;
begin
  Assert.AreEqual('(11) 91234-5678', TMask.Telefone('11912345678'));
  Assert.AreEqual('(11) 3456-7890', TMask.Telefone('1134567890'));
  Assert.AreEqual('91234-5678', TMask.Telefone('912345678'));
  Assert.AreEqual('3456-7890', TMask.Telefone('34567890'));
  Assert.AreEqual('(11) 91234-5678', TMask.Telefone('+55 11 91234-5678'));
  Assert.AreEqual('123', TMask.Telefone('123'));
end;

procedure TMaskTests.Cep_Formata;
begin
  Assert.AreEqual('01310-100', TMask.Cep('01310100'));
  Assert.AreEqual('01310-100', TMask.Cep('01.310-100'));
end;

procedure TMaskTests.Moeda_Formata;
begin
  Assert.AreEqual('R$ 0,00', TMask.Moeda(0));
  Assert.AreEqual('R$ 1.234,56', TMask.Moeda(1234.56));
  Assert.AreEqual('R$ 1.000.000,10', TMask.Moeda(1000000.1));
  Assert.AreEqual('-R$ 0,50', TMask.Moeda(-0.5));
end;

initialization
  TDUnitX.RegisterTestFixture(TMaskTests);

end.
