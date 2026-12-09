program PascalBrasilTests;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.Xml.NUnit,
  PascalBrasil.Version in '..\src\PascalBrasil.Version.pas',
  PascalBrasil.Types in '..\src\PascalBrasil.Types.pas',
  PascalBrasil.Exceptions in '..\src\PascalBrasil.Exceptions.pas',
  PascalBrasil.Modulo11 in '..\src\Documentos\PascalBrasil.Modulo11.pas',
  PascalBrasil.Pis in '..\src\Documentos\PascalBrasil.Pis.pas',
  PascalBrasil.Cpf in '..\src\Documentos\PascalBrasil.Cpf.pas',
  PascalBrasil.Cnpj in '..\src\Documentos\PascalBrasil.Cnpj.pas',
  PascalBrasil.InscricaoEstadual in '..\src\Documentos\PascalBrasil.InscricaoEstadual.pas',
  PascalBrasil.Mask in '..\src\Mascaras\PascalBrasil.Mask.pas',
  PascalBrasil.Pix.Chave in '..\src\Pix\PascalBrasil.Pix.Chave.pas',
  PascalBrasil.Pix.Crc16 in '..\src\Pix\PascalBrasil.Pix.Crc16.pas',
  PascalBrasil.Pix.Tlv in '..\src\Pix\PascalBrasil.Pix.Tlv.pas',
  PascalBrasil.Pix.Payload in '..\src\Pix\PascalBrasil.Pix.Payload.pas',
  PascalBrasil.Http in '..\src\Consultas\PascalBrasil.Http.pas',
  PascalBrasil.Json in '..\src\Consultas\PascalBrasil.Json.pas',
  PascalBrasil.Cep in '..\src\Consultas\PascalBrasil.Cep.pas',
  PascalBrasil.Cnpj.Consulta in '..\src\Consultas\PascalBrasil.Cnpj.Consulta.pas',
  Mocks.HttpClient in 'Mocks.HttpClient.pas',
  Tests.Setup in 'Tests.Setup.pas',
  Tests.Cpf in 'Tests.Cpf.pas',
  Tests.Cnpj in 'Tests.Cnpj.pas',
  Tests.CnpjAlfanumerico in 'Tests.CnpjAlfanumerico.pas',
  Tests.InscricaoEstadual in 'Tests.InscricaoEstadual.pas',
  Tests.Mask in 'Tests.Mask.pas',
  Tests.Pix.Crc16 in 'Tests.Pix.Crc16.pas',
  Tests.Pix.Payload in 'Tests.Pix.Payload.pas',
  Tests.Cep in 'Tests.Cep.pas',
  Tests.Cnpj.Consulta in 'Tests.Cnpj.Consulta.pas';

var
  LRunner: ITestRunner;
  LResults: IRunResults;
begin
  ReportMemoryLeaksOnShutdown := True;
  try
    TDUnitX.CheckCommandLine;
    LRunner := TDUnitX.CreateRunner;
    LRunner.UseRTTI := True;
    LRunner.FailsOnNoAsserts := True;
    LRunner.AddLogger(TDUnitXConsoleLogger.Create(True));
    LRunner.AddLogger(TDUnitXXMLNUnitFileLogger.Create(TDUnitX.Options.XMLOutputFile));
    LResults := LRunner.Execute;
    if not LResults.AllPassed then
      System.ExitCode := EXIT_ERRORS;
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      System.ExitCode := EXIT_ERRORS;
    end;
  end;
end.
