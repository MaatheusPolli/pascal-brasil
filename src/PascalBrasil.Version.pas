unit PascalBrasil.Version;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

const
  /// <summary>Versao semantica da biblioteca, sem metadados.</summary>
  PascalBrasilVersion = '0.2.0';
  /// <summary>Numero crescente para cada conjunto de alteracoes entregue.</summary>
  PascalBrasilBuild = 2;

/// <summary>Identifica a versao e o build conforme SemVer.</summary>
function PascalBrasilFullVersion: string;

implementation

uses
  SysUtils;

function PascalBrasilFullVersion: string;
begin
  Result := PascalBrasilVersion + '+build.' + IntToStr(PascalBrasilBuild);
end;

end.
