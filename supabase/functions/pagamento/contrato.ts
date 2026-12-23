// CONTRATO DOS MEIOS DE PAGAMENTO. Cada provedor é um arquivo nesta pasta que cumpre `Meio`.
// Para plugar outro: criar o arquivo e pôr uma linha em MEIOS (index.ts). Para desplugar: tirar a linha.
// O meio só conversa com o provedor. Quem abre pedido, credita e registra é o index.ts, pelo banco.

export const env = (n: string, padrao = "") => Deno.env.get(n) ?? padrao;

export type Ambiente = "sandbox" | "producao";

export type Pedido = { pedido: string; centavos: number; gold: number };

// O que o provedor confirmou, já consultado direto nele. "nada" = só registra.
// "restituido" = uma contestação que tinha tirado o Gold foi ganha: ele volta para o jogador.
export type Resultado = {
  situacao: "pago" | "estornado" | "restituido" | "nada";
  pedido?: string;
  pagamento?: string; // número do pagamento no provedor
  centavos?: number;
  ordem?: string;
  evento?: string; // número do aviso, para não registrar duas vezes
};

export interface Meio {
  ambiente(): Ambiente;
  /** As credenciais estão no servidor? Sem elas nada é chamado. */
  pronto(): boolean;
  /** Cria a cobrança e devolve o endereço onde o jogador paga. */
  criar(p: Pedido, volta: string): Promise<{ ordem: string; link: string }>;
  /** O jogador voltou do provedor depois de aprovar. `ligado` falso = não cobrar. */
  voltou(url: URL, ligado: boolean): Promise<Resultado>;
  /** Consulta uma cobrança antiga: paga e sem crédito, ou aprovada e não cobrada. */
  conferir(ordem: string, ligado: boolean): Promise<Resultado>;
  /** Aviso do provedor. Assinatura que não confere = null. `ligado` falso = não cobrar. */
  aviso(req: Request, corpo: string, ligado: boolean): Promise<Resultado | null>;
}

// "19.90" -> 1990, sem conta com vírgula flutuante. Qualquer outra coisa = -1, que nunca bate com o pedido.
export function centavos(valor: unknown): number {
  const m = /^(\d{1,7})(?:\.(\d{1,2}))?$/.exec(String(valor ?? ""));
  return m ? Number(m[1]) * 100 + Number((m[2] ?? "0").padEnd(2, "0")) : -1;
}
