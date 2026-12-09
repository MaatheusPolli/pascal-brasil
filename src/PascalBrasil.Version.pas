unit PascalBrasil.Version;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}

interface

const
  /// <summary>Versao semantica da biblioteca, sem metadados.</summary>
  PascalBrasilVersion = '0.3.0';
  /// <summary>Numero crescente para cada conjunto de alteracoes entregue.</summary>
  PascalBrasilBuild = 4;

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
