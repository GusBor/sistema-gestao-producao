# Sistema de Gestão de Produção

Sistema para controlar a produção de ovos de crisopídeos (inseto usado no controle biológico de pragas em lavouras), da coleta nas caixas de criação até a venda ao cliente.

Desenvolvido para uma empresa real de controle biológico. O nome da empresa, os nomes de pessoas e os dados de produção foram retirados deste repositório. Os dados em `db/dados_exemplo.sql` são fictícios.

## O problema

A empresa registrava tudo em papel e em planilhas. Isso trazia três dificuldades:

- Não dava para saber de quais lotes vieram os ovos de uma venda, porque na geladeira (BOD) os ovos de vários lotes se misturam num mesmo tubete.
- Os lotes têm tamanhos muito diferentes (de dezenas a mais de cem caixas), então comparar o peso total coletado não mostrava qual lote rendia mais.
- Correções nas planilhas apagavam o valor antigo, sem registro de quem mudou e por quê.

## O que o sistema faz

| Área | Funções |
|---|---|
| Produção | Cadastro de lotes e caixas, lançamento das coletas do dia com soma automática e conferência com o total anotado no papel |
| Geladeira (BOD) | Tubetes diários ordenados por validade, prazo de 20 dias configurável, alertas de vencimento, saída com motivo obrigatório (venda, bonificação ou descarte) |
| Rastreabilidade | Para qualquer venda, mostra de quais lotes vieram os ovos |
| Qualidade | Ensaios, eclosão medida por tubete, comparador de coletas e curvas de lotes sobrepostas |
| Vendas | Pedidos que geram a saída da BOD automaticamente, preço por grama com histórico de vigência |
| Insumos | Estoque do alimento das larvas, consumo por lote e por grama de ovo produzido |
| Dashboards | Indicadores com período e número de registros (n) sempre visíveis, e clique para ver os registros por trás de cada número |
| Acesso | Login individual, permissões por setor e por módulo, auditoria de toda alteração |

## Decisões de projeto

**Rastreio por genealogia, não por colunas fixas.** Todo material físico (coleta, tubete, expedição, amostra) é uma "unidade de material", e uma tabela de ligações guarda "esta unidade veio daquela". Assim uma mistura de lotes ou uma divisão de material não exige mudar o banco. Para rastrear uma expedição, uma consulta recursiva segue as ligações para trás até os lotes.

**Peso por caixa como indicador principal.** Ele divide o peso da coleta pela quantidade de caixas vigente naquela data. Quando o número de caixas muda, a mudança vira um registro novo com data e motivo, e as coletas antigas continuam usando a quantidade da época.

**Nada é apagado.** Registros errados são cancelados com justificativa. A tabela de auditoria guarda o valor anterior e o novo, e um trigger impede que ela seja alterada.

**Vazio não é zero.** Um dia sem coleta é diferente de um dia em que se coletou zero grama. O banco guarda `NULL` para "não informado" e os indicadores tratam os dois casos de forma diferente.

**Eclosão nunca é atribuída a um lote.** A amostra sai de um tubete que mistura vários lotes, então o resultado vale para o tubete e mostra quais lotes estavam nele.

**Funciona sem internet.** Um computador da empresa faz papel de servidor e os outros acessam pelo navegador na rede interna. Como o banco é PostgreSQL, a migração para a nuvem depois é uma cópia do mesmo banco.

## Modelo de dados

```mermaid
erDiagram
    LOTE ||--o{ HISTORICO_CAIXAS : "tem"
    LOTE ||--o{ UNIDADE_MATERIAL : "gera coletas"
    UNIDADE_MATERIAL ||--o| COLETA : "detalhe"
    UNIDADE_MATERIAL ||--o{ MEDICAO : "tem"
    UNIDADE_MATERIAL ||--o{ LIGACAO : "origem"
    UNIDADE_MATERIAL ||--o{ LIGACAO : "destino"
    UNIDADE_MATERIAL ||--o{ EVENTO : "entra e sai da BOD"
    BOD ||--o{ EVENTO : "registra"
    CLIENTE ||--o{ PEDIDO : "faz"
    PEDIDO }o--o| UNIDADE_MATERIAL : "expedição"
    ENSAIO }o--o{ LOTE : "usa"
    TRATAMENTO ||--o{ ATRIBUICAO_TRATAMENTO : "aplicado"
    LOTE ||--o{ ATRIBUICAO_TRATAMENTO : "recebe"
    SETOR ||--o{ USUARIO : "tem"
    SETOR ||--o{ PERMISSAO_SETOR : "acesso por módulo"
```

O esquema completo está em [`db/schema.sql`](db/schema.sql). Mais detalhes em [`docs/`](docs/).

## Tecnologias

| Camada | Escolha | Motivo |
|---|---|---|
| Linguagem | TypeScript | Mesma linguagem nas telas e no servidor |
| Interface | React | Componentes reaproveitáveis entre as telas |
| Banco | PostgreSQL (PGlite no modo local) | O mesmo banco roda local e na nuvem |
| Gráficos | ECharts | Zoom e clique para detalhar, no estilo de um BI |
| IDs | UUID | Não colidem quando os dados forem para a nuvem |

## Como testar o banco

Precisa de PostgreSQL 15 ou mais novo.

```bash
createdb gestao_teste
psql -d gestao_teste -f db/schema.sql
psql -d gestao_teste -f db/dados_exemplo.sql
psql -d gestao_teste -f db/testes.sql
```

Os testes conferem o cálculo do peso por caixa, o rastreio de uma expedição até os lotes e as regras que o banco precisa recusar (coleta sem lote, saída sem motivo, alteração na auditoria).

## Situação

- v1.0: núcleo, BOD, expedição, dashboards, importação de planilhas e qualidade
- v1.1: tubetes com validade, vendas e preço com histórico, insumos, lançamento diário e comparadores
- Próximos passos: QR code nas caixas e tubetes, sensores de temperatura e umidade, assistente que responde perguntas sobre os dados

## Autor
Gustavo · [LinkedIn](https://www.linkedin.com/in/gustavo-antunes-borges-159977264)
