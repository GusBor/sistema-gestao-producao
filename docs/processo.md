# Processo de produção

Como o material anda dentro da empresa, e o que o sistema registra em cada etapa.

```mermaid
flowchart LR
    A[Lote de caixas] -->|coleta dia sim, dia não| B[Coleta]
    B -->|pesagem do lote inteiro| C{Destino}
    C -->|maior parte| D[Tubete do dia na BOD]
    C -->|parte| E[Novo lote - matrizes]
    D -->|até 20 dias| F{Saída}
    F --> G[Venda]
    F --> H[Bonificação]
    F --> I[Descarte]
    D -->|perto do vencimento| J[Amostra da Qualidade - eclosão]
```

## Etapas

1. **Lote.** Um lote reúne as caixas de criação. As caixas não têm número próprio: só a primeira e a última levam o código do lote. A quantidade de caixas pode mudar (duas caixas unidas, por exemplo), e cada mudança vira um registro com data e motivo.

2. **Coleta.** Acontece dia sim, dia não. Os ovos coletados foram postos no dia anterior, então o sistema calcula a data de postura de referência como coleta menos um dia e marca esse valor como calculado.

3. **Pesagem.** Soma os ovos de todas as caixas do lote, em gramas, com duas casas decimais. As coletas de todos os lotes são lançadas juntas no fim do dia, numa tela com uma linha por lote, e o sistema confere a soma com o total anotado na folha de papel.

4. **Tubete na BOD.** Os ovos de todos os lotes coletados no dia vão para um único tubete. A partir daqui não dá mais para separar por lote, então o sistema passa a rastrear pelo tubete e guarda de quais coletas ele foi formado.

5. **Saída.** Todo tubete sai por venda, bonificação ou descarte, sempre com peso e motivo. Uma venda registrada gera a saída automaticamente.

6. **Qualidade.** A amostra de eclosão é tirada do tubete mais próximo de vencer. O resultado fica no tubete e mostra os lotes que estavam nele.

## Indicadores

| Indicador | Cálculo | Cuidado |
|---|---|---|
| Peso por caixa | peso da coleta ÷ caixas vigentes na data | Só calcula se o número de caixas for conhecido |
| Média por coleta | peso acumulado ÷ coletas válidas | Não conta coletas que faltaram |
| Intervalo entre coletas | dias entre coletas seguidas do lote | Alerta se for diferente de 2 dias |
| Curva do lote | peso por caixa × número da coleta no ciclo | Compara lotes pela idade, não pela data |
| Estoque em BOD | entradas − saídas, por tubete | Só quando as duas pesagens existem |
| Eclosão por tubete | eclodidos ÷ avaliados × 100 | Vale para o tubete, nunca para um lote |

Cada indicador é definido uma única vez, num catálogo, e todas as telas leem dele. Assim dois dashboards nunca mostram números diferentes para a mesma coisa.
