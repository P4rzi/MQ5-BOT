# Validação do WyckoffPA EA

Este EA usa uma classificação de regime de mercado **heurística**, inspirada em
conceitos de Wyckoff (acumulação, distribuição, markup, markdown), como filtro
de contexto — não é uma implementação completa do esquema clássico (Fases
A-E, Spring, Sign of Strength/Weakness, UTAD). Trate a lógica de regime como
uma aproximação a ser validada empiricamente, não como uma verdade teórica.

## Passo a passo de validação

1. **Compilar** todos os arquivos `.mq5`/`.mqh` no MetaEditor sem erros/warnings.
2. **Anexar o EA em conta demo** a um gráfico de índice CFD (ex.: US30 ou
   NAS100) no timeframe M15. No log do `OnInit`, confira os valores impressos
   de `tick_value`, `tick_value_loss`, `tick_size` e `stops_level` contra a
   especificação real do símbolo na corretora usada — o dimensionamento de
   posição depende desses valores estarem corretos.
3. **Strategy Tester**: rodar em modo "Every tick based on real ticks" (não
   "Open prices only"), já que a lógica depende de confirmação por
   fechamento de barra e de preenchimento de SL/TP intrabar.
4. **Amostra mínima**: buscar pelo menos ~100-150 trades fechados no período
   testado. Menos de ~30 trades é estatisticamente inconclusivo.
5. **Walk-forward / out-of-sample**: dividir o histórico disponível em ~70%
   in-sample (para otimizar `InpRangeLookbackBars`, `InpATRStopMult`,
   `InpVolClimaxMult`, `InpTestTolerancePct` via otimizador genético do MT5) e
   ~30% out-of-sample (validar sem reotimizar). Repetir em 2-3 janelas
   históricas não sobrepostas quando possível, para reduzir risco de
   overfitting — os parâmetros heurísticos não têm uma âncora teórica rígida,
   então prefira regiões "de platô" de bom desempenho a um único pico
   otimizado.
6. **Métricas de aceite**:
   - Profit Factor > 1.3 como referência inicial.
   - Max Drawdown compatível com o risco configurado (ex.: com 1% de risco
     por trade, um DD > 20-25% já é sinal de alerta).
   - Frequência de trades/mês suficiente para não invalidar a amostra mínima
     do passo 4.
7. **Conta demo ao vivo**: só depois de validado em backtest, rodar em conta
   demo por um período antes de considerar conta real.

## Pontos de atenção conhecidos

- **Volume**: o EA sempre usa tick volume (nunca volume real), para
  funcionar em qualquer ativo/corretora. Em símbolos pouco líquidos ou fora
  do horário principal de negociação, o tick volume pode ser um proxy mais
  ruidoso do que em ativos líquidos como índices CFD ou pares majors.
- **Tick value por CFD**: especificações de contrato variam bastante entre
  corretoras para índices. Sempre confirme `SYMBOL_TRADE_TICK_VALUE_LOSS` /
  `SYMBOL_TRADE_TICK_VALUE` contra a especificação real antes de operar em
  conta real.
- **v1 é breakout puro**: entradas de pullback (reentrada após rompimento)
  ficaram fora do escopo do v1 e são um candidato natural para v1.1, após o
  breakout puro estar validado.
