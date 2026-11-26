program PascalBrasilTestsFpc;

{ Executa a suíte com Free Pascal usando o shim em tests/fpc. }

{$MODE DELPHI}{$H+}

uses
  DUnitX.TestFramework,
  Tests.Setup,
  Tests.Cpf,
  Tests.Cnpj,
  Tests.CnpjAlfanumerico,
  Tests.InscricaoEstadual,
  Tests.Mask,
  Tests.Pix.Crc16,
  Tests.Pix.Payload,
  Tests.Cep,
  Tests.Cnpj.Consulta;

begin
  if RunAllTests > 0 then
    Halt(1);
end.
