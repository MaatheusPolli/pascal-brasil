unit DUnitX.TestFramework;

{ Shim mínimo de DUnitX para Free Pascal.
  Permite compilar e executar a mesma suíte de testes no FPC (que não suporta
  atributos): os testes são os métodos published de cada fixture. Métodos
  published chamados Setup/TearDown são tratados como ganchos. }

{$MODE DELPHI}{$H+}

interface

uses
  SysUtils;

type
  ETestFailure = class(Exception);
  TTestMethod = procedure of object;
  TFixtureClass = class of TObject;

  Assert = class
  public
    class procedure Fail(const AMsg: string = ''); static;
    class procedure IsTrue(ACondition: Boolean; const AMsg: string = ''); static;
    class procedure IsFalse(ACondition: Boolean; const AMsg: string = ''); static;
    class procedure AreEqual(const AExpected, AActual: string; const AMsg: string = ''); overload; static;
    class procedure AreEqual(AExpected, AActual: Int64; const AMsg: string = ''); overload; static;
    class procedure AreEqual(AExpected, AActual: Currency; const AMsg: string = ''); overload; static;
    class procedure IsEmpty(const AValue: string; const AMsg: string = ''); static;
    class procedure IsNotEmpty(const AValue: string; const AMsg: string = ''); static;
    class procedure StartsWith(const APrefix, AValue: string; const AMsg: string = ''); static;
    class procedure Contains(const AValue, ASubStr: string; const AMsg: string = ''); static;
    class procedure WillRaise(const AMethod: TTestMethod; AExceptionClass: ExceptClass; const AMsg: string = ''); static;
    class procedure WillNotRaise(const AMethod: TTestMethod; const AMsg: string = ''); static;
  end;

  TDUnitX = class
  public
    class procedure RegisterTestFixture(AClass: TFixtureClass); static;
  end;

/// <summary>Executa todas as fixtures registradas. Retorna o nº de falhas.</summary>
function RunAllTests: Integer;

implementation

var
  GFixtures: array of TFixtureClass;

class procedure Assert.Fail(const AMsg: string);
begin
  raise ETestFailure.Create(AMsg);
end;

class procedure Assert.IsTrue(ACondition: Boolean; const AMsg: string);
begin
  if not ACondition then Fail('Esperado True. ' + AMsg);
end;

class procedure Assert.IsFalse(ACondition: Boolean; const AMsg: string);
begin
  if ACondition then Fail('Esperado False. ' + AMsg);
end;

class procedure Assert.AreEqual(const AExpected, AActual: string; const AMsg: string);
begin
  if AExpected <> AActual then
    Fail(Format('Esperado "%s", obtido "%s". %s', [AExpected, AActual, AMsg]));
end;

class procedure Assert.AreEqual(AExpected, AActual: Int64; const AMsg: string);
begin
  if AExpected <> AActual then
    Fail(Format('Esperado %d, obtido %d. %s', [AExpected, AActual, AMsg]));
end;

class procedure Assert.AreEqual(AExpected, AActual: Currency; const AMsg: string);
begin
  if AExpected <> AActual then
    Fail(Format('Esperado %s, obtido %s. %s', [CurrToStr(AExpected), CurrToStr(AActual), AMsg]));
end;

class procedure Assert.IsEmpty(const AValue: string; const AMsg: string);
begin
  if AValue <> '' then Fail(Format('Esperado vazio, obtido "%s". %s', [AValue, AMsg]));
end;

class procedure Assert.IsNotEmpty(const AValue: string; const AMsg: string);
begin
  if AValue = '' then Fail('Esperado não vazio. ' + AMsg);
end;

class procedure Assert.StartsWith(const APrefix, AValue: string; const AMsg: string);
begin
  if Copy(AValue, 1, Length(APrefix)) <> APrefix then
    Fail(Format('"%s" não começa com "%s". %s', [AValue, APrefix, AMsg]));
end;

class procedure Assert.Contains(const AValue, ASubStr: string; const AMsg: string);
begin
  if Pos(ASubStr, AValue) = 0 then
    Fail(Format('"%s" não contém "%s". %s', [AValue, ASubStr, AMsg]));
end;

class procedure Assert.WillRaise(const AMethod: TTestMethod; AExceptionClass: ExceptClass; const AMsg: string);
begin
  try
    AMethod();
  except
    on E: Exception do
    begin
      if not E.InheritsFrom(AExceptionClass) then
        Fail(Format('Esperado %s, obtido %s: %s. %s', [AExceptionClass.ClassName, E.ClassName, E.Message, AMsg]));
      Exit;
    end;
  end;
  Fail(Format('Esperado %s, nenhuma exceção. %s', [AExceptionClass.ClassName, AMsg]));
end;

class procedure Assert.WillNotRaise(const AMethod: TTestMethod; const AMsg: string);
begin
  try
    AMethod();
  except
    on E: Exception do
      Fail(Format('Exceção inesperada %s: %s. %s', [E.ClassName, E.Message, AMsg]));
  end;
end;

class procedure TDUnitX.RegisterTestFixture(AClass: TFixtureClass);
begin
  SetLength(GFixtures, Length(GFixtures) + 1);
  GFixtures[High(GFixtures)] := AClass;
end;

type
  TMethodNameRec = packed record
    Name: PShortString;
    Addr: CodePointer;
  end;
  TMethodNameTable = packed record
    Count: DWord;
    Entries: array[0..0] of TMethodNameRec;
  end;
  PMethodNameTable = ^TMethodNameTable;

procedure CallByName(AInstance: TObject; const AName: string);
var
  LMethod: TMethod;
begin
  LMethod.Code := AInstance.MethodAddress(AName);
  if LMethod.Code = nil then Exit;
  LMethod.Data := AInstance;
  TTestMethod(LMethod)();
end;

function RunAllTests: Integer;
var
  I, J: Integer;
  LTable: PMethodNameTable;
  LName: string;
  LInstance: TObject;
  LMethod: TMethod;
  LTotal: Integer;
begin
  Result := 0;
  LTotal := 0;
  for I := 0 to High(GFixtures) do
  begin
    LTable := PMethodNameTable(PPointer(PByte(GFixtures[I]) + vmtMethodTable)^);
    if LTable = nil then Continue;
    for J := 0 to Integer(LTable^.Count) - 1 do
    begin
      LName := string(LTable^.Entries[J].Name^);
      if SameText(LName, 'Setup') or SameText(LName, 'TearDown') then Continue;
      Inc(LTotal);
      LInstance := GFixtures[I].Create;
      try
        try
          CallByName(LInstance, 'Setup');
          try
            LMethod.Code := LTable^.Entries[J].Addr;
            LMethod.Data := LInstance;
            TTestMethod(LMethod)();
          finally
            CallByName(LInstance, 'TearDown');
          end;
        except
          on E: Exception do
          begin
            Inc(Result);
            Writeln('FALHOU ', GFixtures[I].ClassName, '.', LName, ': ', E.ClassName, ': ', E.Message);
          end;
        end;
      finally
        LInstance.Free;
      end;
    end;
  end;
  Writeln(Format('%d testes, %d falhas', [LTotal, Result]));
end;

end.
