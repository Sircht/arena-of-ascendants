# Economia de Prata

Prata é a moeda ganha jogando. No código e nos dados ela continua com o nome antigo (`gold`, `ouro`),
para o saldo das contas não se perder. A moeda paga com dinheiro é o Gold: `docs/LOJA_GOLD.md`.

Valores em `data/colecao.json` (`ouro_partida` e `raridades`). Lógica em `nucleo/colecao.gd`
(`ouro_partida`, `pagar_partida`), chamada por `nucleo/accounts.gd` `record_match` só nos modos
Caos e Ascensão (FFA). Os outros modos mantêm a fórmula antiga.

## Quanto paga uma partida

| Parcela | Valor | Teto |
|---|---|---|
| Participação | 20 (proporcional abaixo de 150 s) | 20 |
| Vitória (1º lugar) | 40 | — |
| Top 3 (2º ou 3º) | 15 | — |
| Abate | 4 cada | 12 abates (48) |
| Assistência | 2 cada | 10 assistências (20) |
| Tempo de partida | 1 por cada 30 s | 15 |
| **Teto total da partida** | | **140** |

## Anti-farm

- Partida com menos de 45 s não paga nada; entre 45 s e 150 s a participação é proporcional.
- Desistência (sair antes do fim) não paga.
- AFK (sem dano, abate nem assistência) não paga.
- Rendimento decrescente por dia: a partir da 16ª partida paga do dia o total vale 50 %;
  a partir da 31ª vale 20 %.
- Pagamento único: cada partida tem uma `id_partida` gerada pelo anfitrião; o perfil guarda as
  últimas 60 pagas (`ouro_pagas`). Reconexão, fim duplicado ou fechar e reabrir não pagam de novo.
- Validação no anfitrião: em LAN, abates, assistências, dano, colocação, vitória e duração vêm do
  anfitrião (`net.host_finish` → `ouro_val`); o cliente não consegue inventar esses números.

## Preços da Loja

| Raridade | Preço |
|---|---|
| Comum | 150 |
| Raro | 300 |
| Épico | 600 |
| Lendário | 1000 |

## Calibração (pela fórmula, partidas típicas)

| Partida | Prata |
|---|---|
| Ascensão 6 min, vitória, 5 abates, 3 assistências | 98 |
| Ascensão 6 min, 2º/3º lugar, 3 abates, 3 assistências | 65 |
| Ascensão 6 min, derrota, 2 abates, 2 assistências | 44 |
| Caos 4 min, vitória, 4 abates, 2 assistências | 88 |
| Caos 4 min, derrota, 1 abate, 2 assistências | 36 |

Média realista ≈ 55–60 por partida. Isso dá: item comum ≈ 3 partidas, raro ≈ 5–6,
épico ≈ 10–11, lendário ≈ 17–18. O jogador começa com 150 de Prata (dá para um comum logo).
