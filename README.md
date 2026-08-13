# MQ5-BOT — WyckoffPA

Expert Advisor para MetaTrader 5 que usa uma classificação heurística de
regime de mercado inspirada em Wyckoff (Acumulação / Distribuição / Markup /
Markdown / Indefinido) como **filtro de contexto**, combinada com um gatilho
de entrada por price action (rompimento de range com confirmação de
fechamento) e gestão de risco baseada em ATR.

> A lógica de regime é uma aproximação por regras, não uma implementação
> completa do esquema Wyckoff (sem detecção de Fases A-E, Spring, SOS/SOW,
> UTAD). Veja [`docs/VALIDATION.md`](docs/VALIDATION.md) antes de operar em
> conta real.

## Estrutura

```
MQL5/
├── Experts/WyckoffPA/WyckoffPA_EA.mq5   # EA principal (OnInit/OnTick/OnDeinit)
└── Include/WyckoffPA/
    ├── Enums.mqh          # enums e structs compartilhados
    ├── RangeDetector.mqh  # detecção de range (highest high/lowest low + largura em ATR)
    ├── WyckoffRegime.mqh  # classificação do regime de mercado
    ├── SignalEngine.mqh   # sinal de entrada por rompimento (price action)
    ├── RiskManager.mqh    # stop por ATR, position sizing por % de risco, TP em R-múltiplo
    ├── TradeExecutor.mqh  # wrapper sobre CTrade
    └── Utils.mqh          # helpers (detecção de nova barra, leitura de ATR)
docs/VALIDATION.md          # guia de backtest/validação no Strategy Tester
```

## Instalação

1. Copie a pasta `MQL5/` para dentro da pasta de dados do seu terminal
   MetaTrader 5 (`Arquivo > Abrir pasta de dados`), mesclando com a pasta
   `MQL5/` existente.
2. Abra o MetaEditor e compile `Experts/WyckoffPA/WyckoffPA_EA.mq5`.
3. Anexe o EA a um gráfico em **conta demo** e ajuste os parâmetros de
   entrada conforme necessário.

## Escopo do v1

- Um símbolo por instância do EA (sem varredura multi-ativo).
- Execução 100% automática (sem confirmação manual).
- Volume: sempre tick volume (funciona em qualquer ativo/corretora).
- Entrada: apenas rompimento (breakout) com confirmação de fechamento —
  entradas de pullback ficam para uma v1.1 futura.
- Parâmetros expressos em múltiplos de ATR e número de barras, não em pips
  fixos, para permitir uso em diferentes ativos/timeframes sem reescrever
  código (ativo/timeframe de validação inicial: índice CFD como US30/NAS100
  em M15/H1).

Todos os parâmetros são configuráveis via inputs do EA e devem ser validados
empiricamente para o ativo/timeframe/corretora usados — ver
[`docs/VALIDATION.md`](docs/VALIDATION.md).
