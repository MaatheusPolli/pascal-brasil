unit Tests.Pix.Payload;

{$IFDEF FPC}{$MODE DELPHI}{$H+}{$ENDIF}
{$M+} // testes são métodos published (descobertos pelo shim no FPC)

interface

uses
  DUnitX.TestFramework, PascalBrasil.Pix.Payload;

type
  {$IFNDEF FPC}[TestFixture]{$ENDIF}
  TPixPayloadTests = class
  private
    FOpcoes: TPixOptions;
    procedure Gerar;
    procedure DecodificarTruncado;
  published
    {$IFNDEF FPC}[Setup]{$ENDIF}
    procedure Setup;
    procedure ExemploManualBacen;
    procedure ComValor;
    procedure ComDescricao;
    procedure RoundTrip_Decodifica;
    procedure Normaliza_AcentosETrunca;
    procedure ValidarCrc_DetectaAlteracao;
    procedure ChaveVazia_Levanta;
    procedure NomeVazio_Levanta;
    procedure CidadeVazia_Levanta;
    procedure ValorNegativo_Levanta;
    procedure TxidInvalido_Levanta;
    procedure ChaveLonga_Levanta;
    procedure Tlv_Truncado_Levanta;
    procedure PixelPix_EmailComValorETxid;
    procedure LerPayload_RoundTrip;
    procedure Valor_LimitesELeituraInteroperavel;
    procedure Chave_NormalizaTipos;
    procedure Chave_RejeitaSintaxeInvalida;
    procedure LerPayload_RecusaCrcECamposInvalidos;
    procedure Chave_TelefoneNacionalComTipoInformado;
    procedure Chave_TipoInformado_Rejeita;
    procedure PixelPix_VetoresDeLeitura;
  end;

implementation

uses
  SysUtils, PascalBrasil.Pix.Chave, PascalBrasil.Pix.Tlv, PascalBrasil.Pix.Crc16, PascalBrasil.Exceptions;

// Exemplo do Manual do BR Code (Bacen), chave aleatória, sem valor.
const
  EXEMPLO_BACEN = '00020126580014br.gov.bcb.pix0136123e4567-e12b-12d1-a456-426655440000' +
    '5204000053039865802BR5913Fulano de Tal6008BRASILIA62070503***63041D3D';

/// Monta uma string a partir de code points (independe da codificação do fonte).
function DeCodePoints(const ACodes: array of Word): string;
{$IFDEF FPC}
var
  I: Integer;
  R: RawByteString;
begin
  // Convenção Lazarus: string guarda bytes UTF-8 (aqui, só code points < $800).
  SetLength(R, Length(ACodes) * 2);
  for I := 0 to High(ACodes) do
  begin
    R[I * 2 + 1] := AnsiChar($C0 or (ACodes[I] shr 6));
    R[I * 2 + 2] := AnsiChar($80 or (ACodes[I] and $3F));
  end;
  SetCodePage(R, DefaultSystemCodePage, False);
  Result := R;
end;
{$ELSE}
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(ACodes) do
    Result := Result + Char(ACodes[I]);
end;
{$ENDIF}

procedure TPixPayloadTests.Setup;
begin
  FOpcoes := Default(TPixOptions);
  FOpcoes.Chave := '123e4567-e12b-12d1-a456-426655440000';
  FOpcoes.NomeRecebedor := 'Fulano de Tal';
  FOpcoes.Cidade := 'BRASILIA';
end;

procedure TPixPayloadTests.Gerar;
begin
  TPix.GerarPayload(FOpcoes);
end;

procedure TPixPayloadTests.ExemploManualBacen;
begin
  Assert.AreEqual(EXEMPLO_BACEN, TPix.GerarPayload(FOpcoes));
end;

procedure TPixPayloadTests.ComValor;
var
  P: string;
begin
  FOpcoes.Valor := 1;
  P := TPix.GerarPayload(FOpcoes);
  Assert.Contains(P, '54041.00');
  Assert.AreEqual('B836', Copy(P, Length(P) - 3, 4));
  FOpcoes.Valor := 1234.5;
  Assert.Contains(TPix.GerarPayload(FOpcoes), '54071234.50');
end;

procedure TPixPayloadTests.ComDescricao;
var
  LConta: TTlvItems;
begin
  FOpcoes.Descricao := 'Pedido 42';
  LConta := TTlv.Decode(TTlv.Find(TTlv.Decode(TPix.GerarPayload(FOpcoes)), '26'));
  Assert.AreEqual('Pedido 42', TTlv.Find(LConta, '02'));
end;

procedure TPixPayloadTests.RoundTrip_Decodifica;
var
  LItens, LConta, LAdicional: TTlvItems;
begin
  FOpcoes.Valor := 10.5;
  FOpcoes.Txid := 'PEDIDO123';
  LItens := TTlv.Decode(TPix.GerarPayload(FOpcoes));
  Assert.AreEqual('01', TTlv.Find(LItens, '00'));
  Assert.AreEqual('0000', TTlv.Find(LItens, '52'));
  Assert.AreEqual('986', TTlv.Find(LItens, '53'));
  Assert.AreEqual('10.50', TTlv.Find(LItens, '54'));
  Assert.AreEqual('BR', TTlv.Find(LItens, '58'));
  Assert.AreEqual('Fulano de Tal', TTlv.Find(LItens, '59'));
  Assert.AreEqual('BRASILIA', TTlv.Find(LItens, '60'));
  LConta := TTlv.Decode(TTlv.Find(LItens, '26'));
  Assert.AreEqual('br.gov.bcb.pix', TTlv.Find(LConta, '00'));
  Assert.AreEqual(FOpcoes.Chave, TTlv.Find(LConta, '01'));
  LAdicional := TTlv.Decode(TTlv.Find(LItens, '62'));
  Assert.AreEqual('PEDIDO123', TTlv.Find(LAdicional, '05'));
  Assert.AreEqual(4, Length(TTlv.Find(LItens, '63')));
end;

procedure TPixPayloadTests.Normaliza_AcentosETrunca;
var
  LItens: TTlvItems;
begin
  // 'José Conceição da Silva Sauro Júnior' / 'São João del Rei'
  FOpcoes.NomeRecebedor := 'Jos' + DeCodePoints([$E9]) + ' Concei' + DeCodePoints([$E7, $E3]) +
    'o da Silva Sauro J' + DeCodePoints([$FA]) + 'nior';
  FOpcoes.Cidade := 'S' + DeCodePoints([$E3]) + 'o Jo' + DeCodePoints([$E3]) + 'o del Rei';
  LItens := TTlv.Decode(TPix.GerarPayload(FOpcoes));
  Assert.AreEqual('Jose Conceicao da Silva S', TTlv.Find(LItens, '59'));
  Assert.AreEqual('Sao Joao del Re', TTlv.Find(LItens, '60'));
end;

procedure TPixPayloadTests.ValidarCrc_DetectaAlteracao;
begin
  Assert.IsTrue(TPix.ValidarCrc(EXEMPLO_BACEN));
  Assert.IsFalse(TPix.ValidarCrc(StringReplace(EXEMPLO_BACEN, 'Fulano', 'Fulana', [])));
  Assert.IsFalse(TPix.ValidarCrc('abc'));
end;

procedure TPixPayloadTests.ChaveVazia_Levanta;
begin
  FOpcoes.Chave := '  ';
  Assert.WillRaise(Gerar, EParametroInvalido);
end;

procedure TPixPayloadTests.NomeVazio_Levanta;
begin
  FOpcoes.NomeRecebedor := '';
  Assert.WillRaise(Gerar, EParametroInvalido);
end;

procedure TPixPayloadTests.CidadeVazia_Levanta;
begin
  FOpcoes.Cidade := '';
  Assert.WillRaise(Gerar, EParametroInvalido);
end;

procedure TPixPayloadTests.ValorNegativo_Levanta;
begin
  FOpcoes.Valor := -1;
  Assert.WillRaise(Gerar, EParametroInvalido);
end;

procedure TPixPayloadTests.TxidInvalido_Levanta;
begin
  FOpcoes.Txid := 'com espaco';
  Assert.WillRaise(Gerar, EParametroInvalido);
  FOpcoes.Txid := StringOfChar('A', 26);
  Assert.WillRaise(Gerar, EParametroInvalido);
end;

procedure TPixPayloadTests.ChaveLonga_Levanta;
begin
  FOpcoes.Chave := StringOfChar('x', 70);
  FOpcoes.Descricao := StringOfChar('y', 20);
  Assert.WillRaise(Gerar, EParametroInvalido);
end;

procedure TPixPayloadTests.DecodificarTruncado;
begin
  TTlv.Decode('000201260');
end;

procedure TPixPayloadTests.Tlv_Truncado_Levanta;
begin
  Assert.WillRaise(DecodificarTruncado, EParametroInvalido);
  try
    TTlv.Decode('0101');
    Assert.Fail('Esperava erro para valor ausente');
  except
    on E: EParametroInvalido do
      Assert.IsNotEmpty(E.Message);
  end;
  try
    TTlv.Decode('XX+1A');
    Assert.Fail('Esperava erro para cabecalho invalido');
  except
    on E: EParametroInvalido do
      Assert.IsNotEmpty(E.Message);
  end;
end;

procedure TPixPayloadTests.PixelPix_EmailComValorETxid;
begin
  FOpcoes.Chave := 'loja@exemplo.com';
  FOpcoes.NomeRecebedor := 'Loja Exemplo';
  FOpcoes.Cidade := 'SAO PAULO';
  FOpcoes.Valor := 99.90;
  FOpcoes.Txid := 'PEDIDO123';
  Assert.AreEqual('00020126380014br.gov.bcb.pix0116loja@exemplo.com' +
    '520400005303986540599.905802BR5912Loja Exemplo6009SAO PAULO62130509PEDIDO1236304F849',
    TPix.GerarPayload(FOpcoes));
end;

procedure TPixPayloadTests.LerPayload_RoundTrip;
var
  LResultado: TPixOptions;
begin
  LResultado := TPix.LerPayload(EXEMPLO_BACEN);
  Assert.AreEqual('***', LResultado.Txid);
  Assert.AreEqual(Currency(0), LResultado.Valor);
  FOpcoes.Valor := 1234.56;
  FOpcoes.Txid := 'PEDIDO42';
  FOpcoes.Descricao := 'Pedido de teste';
  LResultado := TPix.LerPayload(TPix.GerarPayload(FOpcoes));
  Assert.AreEqual(FOpcoes.Chave, LResultado.Chave);
  Assert.AreEqual(FOpcoes.NomeRecebedor, LResultado.NomeRecebedor);
  Assert.AreEqual(FOpcoes.Cidade, LResultado.Cidade);
  Assert.AreEqual(FOpcoes.Valor, LResultado.Valor);
  Assert.AreEqual(FOpcoes.Txid, LResultado.Txid);
  Assert.AreEqual(FOpcoes.Descricao, LResultado.Descricao);
end;

procedure TPixPayloadTests.LerPayload_RecusaCrcECamposInvalidos;
  procedure EsperarErro(const APayload: string);
  begin
    try
      TPix.LerPayload(APayload);
      Assert.Fail('Esperava payload invalido');
    except
      on E: EParametroInvalido do Assert.IsNotEmpty(E.Message);
    end;
  end;
  procedure ComCrcValido(const ADe, APara: string);
  var
    LBase: string;
  begin
    LBase := StringReplace(Copy(EXEMPLO_BACEN, 1, Length(EXEMPLO_BACEN) - 4),
      ADe, APara, []);
    EsperarErro(LBase + TCrc16.CalcularHex(LBase));
  end;
begin
  EsperarErro(EXEMPLO_BACEN + '0');
  ComCrcValido('5802BR', '5802US');
  ComCrcValido('5802BR', '5405-1.005802BR');
  ComCrcValido('5802BR', '5802BR5802BR');
  ComCrcValido('6008BRASILIA', '');
  ComCrcValido('5802BR', '6101A6101B5802BR');
  ComCrcValido('000201', '010211000201');
  ComCrcValido('5802BR', '54040.005802BR');
end;

procedure TPixPayloadTests.Valor_LimitesELeituraInteroperavel;
var
  LBase: string;
  LResultado: TPixOptions;
begin
  FOpcoes.Valor := 9999999999.99;
  LResultado := TPix.LerPayload(TPix.GerarPayload(FOpcoes));
  Assert.AreEqual(FOpcoes.Valor, LResultado.Valor);
  FOpcoes.Valor := 10000000000.00;
  Assert.WillRaise(Gerar, EParametroInvalido);
  FOpcoes.Valor := 0.0001;
  Assert.WillRaise(Gerar, EParametroInvalido);

  LBase := StringReplace(Copy(EXEMPLO_BACEN, 1, Length(EXEMPLO_BACEN) - 4),
    '5802BR', '540498.75802BR', []);
  LResultado := TPix.LerPayload(LBase + TCrc16.CalcularHex(LBase));
  Assert.AreEqual(Currency(98.70), LResultado.Valor);
  LBase := StringReplace(LBase, '540498.7', '540398.', []);
  LResultado := TPix.LerPayload(LBase + TCrc16.CalcularHex(LBase));
  FOpcoes.Valor := 98;
  Assert.AreEqual(FOpcoes.Valor, LResultado.Valor);
end;

procedure TPixPayloadTests.Chave_NormalizaTipos;
  procedure Conferir(const AEntrada, AEsperado: string; ATipo: TPixTipoChave);
  var
    LChave: TPixChave;
  begin
    Assert.IsTrue(TPixChave.TryIdentificar(AEntrada, LChave));
    Assert.AreEqual(Ord(ATipo), Ord(LChave.Tipo));
    Assert.AreEqual(AEsperado, LChave.Valor);
    FOpcoes.Chave := LChave.Valor;
    Assert.AreEqual(AEsperado, TPix.LerPayload(TPix.GerarPayload(FOpcoes)).Chave);
  end;
begin
  Conferir(' 529.982.247-25 ', '52998224725', pcCpf);
  Conferir('11.222.333/0001-81', '11222333000181', pcCnpj);
  Conferir('12.abc.345/01de-35', '12ABC34501DE35', pcCnpj);
  Conferir('+Loja@Exemplo.COM', '+loja@exemplo.com', pcEmail);
  Conferir('+5511987654321', '+5511987654321', pcTelefone);
  Conferir('123E4567-E12B-12D1-A456-426655440000', '123e4567-e12b-12d1-a456-426655440000', pcEvp);
end;

procedure TPixPayloadTests.Chave_RejeitaSintaxeInvalida;
var
  LChave: TPixChave;
begin
  Assert.IsTrue(TPixChave.TryIdentificar('loja@exemplo.com', LChave));
  Assert.IsFalse(TPixChave.TryIdentificar('x52998224725', LChave));
  Assert.AreEqual('', LChave.Valor);
  Assert.AreEqual(Ord(pcDesconhecida), Ord(LChave.Tipo));
  Assert.IsFalse(TPixChave.TryIdentificar('12.ABC.345/01DE-36', LChave));
  Assert.IsFalse(TPixChave.TryIdentificar('a@-exemplo.com', LChave));
  Assert.IsFalse(TPixChave.TryIdentificar('a@exemplo..com', LChave));
  Assert.IsFalse(TPixChave.TryIdentificar('a@' + StringOfChar('x', 64), LChave));
  Assert.IsFalse(TPixChave.TryIdentificar('a+b&c@exemplo.com', LChave));
  Assert.IsFalse(TPixChave.TryIdentificar('+05511987654321', LChave));
  Assert.IsFalse(TPixChave.TryIdentificar('+55 11 98765-4321', LChave));
  Assert.IsFalse(TPixChave.TryIdentificar('123g4567-e12b-12d1-a456-426655440000', LChave));
end;

procedure TPixPayloadTests.Chave_TelefoneNacionalComTipoInformado;
  procedure Conferir(const AEntrada, AEsperado: string);
  var
    LChave: TPixChave;
  begin
    Assert.IsTrue(TPixChave.TryIdentificar(AEntrada, pcTelefone, LChave));
    Assert.AreEqual(Ord(pcTelefone), Ord(LChave.Tipo));
    Assert.AreEqual(AEsperado, LChave.Valor);
  end;
var
  LChave: TPixChave;
begin
  Conferir('(11) 98765-4321', '+5511987654321');
  Conferir(' 11987654321 ', '+5511987654321');
  Conferir('(11) 3265-4321', '+551132654321');
  Conferir('55987654321', '+5555987654321'); // DDD 55, nao e o DDI
  Conferir('+5511987654321', '+5511987654321');
  // Mesmos digitos de um CPF valido: o tipo informado desfaz a ambiguidade.
  Conferir('52998224725', '+5552998224725');
  Assert.IsTrue(TPixChave.TryIdentificar('52998224725', LChave));
  Assert.AreEqual(Ord(pcCpf), Ord(LChave.Tipo));
end;

procedure TPixPayloadTests.Chave_TipoInformado_Rejeita;
  procedure Recusar(const AEntrada: string; ATipo: TPixTipoChave);
  var
    LChave: TPixChave;
  begin
    LChave.Valor := 'lixo';
    Assert.IsFalse(TPixChave.TryIdentificar(AEntrada, ATipo, LChave));
    Assert.AreEqual('', LChave.Valor);
    Assert.AreEqual(Ord(pcDesconhecida), Ord(LChave.Tipo));
  end;
var
  LChave: TPixChave;
begin
  Recusar('', pcTelefone);
  Recusar('98765-4321', pcTelefone);      // sem DDD
  Recusar('01987654321', pcTelefone);     // DDD com zero
  Recusar('10987654321', pcTelefone);
  Recusar('11887654321', pcTelefone);     // celular sem o 9
  Recusar('1198765432', pcTelefone);      // fixo comecando em 9
  Recusar('5511987654321', pcTelefone);   // DDI sem '+'
  Recusar('11 98765 4321', pcTelefone);
  Recusar('x11987654321', pcTelefone);
  Recusar('loja@exemplo.com', pcTelefone);
  Recusar('loja@exemplo.com', pcCpf);
  Recusar('52998224725', pcCnpj);
  Recusar('52998224725', pcDesconhecida);
  Assert.IsTrue(TPixChave.TryIdentificar('529.982.247-25', pcCpf, LChave));
  Assert.AreEqual('52998224725', LChave.Valor);
end;

// Vetores gerados por buildPixPayload do PixelPix (implementacao TypeScript
// independente), incluindo o campo 01 opcional, que esta lib nao emite.
procedure TPixPayloadTests.PixelPix_VetoresDeLeitura;
const
  CPF_COM_01 = '00020101021126330014br.gov.bcb.pix0111529982247255204000053039865404' +
    '1.005802BR5912Loja Exemplo6006Recife62060502A163049C20';
  CNPJ_COM_DESCRICAO = '00020126490014br.gov.bcb.pix0114112223330001810209Pedido 42' +
    '5204000053039865802BR5912Loja Exemplo6006Recife62070503***63047109';
  TELEFONE = '00020126360014br.gov.bcb.pix0114+55119876543215204000053039865407' +
    '1234.565802BR5912Loja Exemplo6006Recife62120508PEDIDO426304F7F9';
  EVP_COM_01 = '00020101021126730014br.gov.bcb.pix0136123e4567-e12b-12d1-a456-426655440000' +
    '0211Mensalidade5204000053039865802BR5912Loja Exemplo6006Recife62070503***63045A41';
var
  LLido: TPixOptions;
  LChave: TPixChave;
begin
  LLido := TPix.LerPayload(CPF_COM_01);
  Assert.AreEqual('52998224725', LLido.Chave);
  Assert.AreEqual(Currency(1.00), LLido.Valor);
  Assert.AreEqual('A1', LLido.Txid);

  LLido := TPix.LerPayload(CNPJ_COM_DESCRICAO);
  Assert.AreEqual('Pedido 42', LLido.Descricao);
  Assert.AreEqual(CNPJ_COM_DESCRICAO, TPix.GerarPayload(LLido));

  LLido := TPix.LerPayload(EVP_COM_01);
  Assert.AreEqual('123e4567-e12b-12d1-a456-426655440000', LLido.Chave);
  Assert.AreEqual('Mensalidade', LLido.Descricao);

  Assert.IsTrue(TPixChave.TryIdentificar('(11) 98765-4321', pcTelefone, LChave));
  FOpcoes := Default(TPixOptions);
  FOpcoes.Chave := LChave.Valor;
  FOpcoes.NomeRecebedor := 'Loja Exemplo';
  FOpcoes.Cidade := 'Recife';
  FOpcoes.Valor := 1234.56;
  FOpcoes.Txid := 'PEDIDO42';
  Assert.AreEqual(TELEFONE, TPix.GerarPayload(FOpcoes));
end;

initialization
  TDUnitX.RegisterTestFixture(TPixPayloadTests);

end.
