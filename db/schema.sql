-- Modelo de dados do sistema de gestão de produção
-- PostgreSQL 15+
--
-- Princípios:
--   * IDs internos são UUID e nunca mudam.
--   * Nada é apagado: registros errados são cancelados com motivo.
--   * Campo vazio (NULL) significa "não informado" e nunca vira zero.
--   * Pesos em gramas, com 2 casas decimais.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------------------------------------------------------------
-- Usuários, setores e permissões
-- ---------------------------------------------------------------

CREATE TABLE setor (
    id    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    nome  text NOT NULL UNIQUE
);

CREATE TABLE usuario (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    login       text NOT NULL UNIQUE,
    nome        text NOT NULL,
    senha_hash  text NOT NULL,                 -- nunca a senha em texto puro
    setor_id    uuid NOT NULL REFERENCES setor(id),
    perfil      text NOT NULL CHECK (perfil IN ('leitor', 'leitor_editor', 'editor', 'administrador')),
    ativo       boolean NOT NULL DEFAULT true,
    criado_em   timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE modulo (
    codigo  text PRIMARY KEY,                  -- ex.: 'coletas', 'bod', 'financeiro'
    nome    text NOT NULL
);

-- Matriz setor x módulo, editável pelo administrador sem mexer no código
CREATE TABLE permissao_setor (
    setor_id       uuid NOT NULL REFERENCES setor(id),
    modulo_codigo  text NOT NULL REFERENCES modulo(codigo),
    acesso         text NOT NULL CHECK (acesso IN ('sem_acesso', 'ver', 'editar')),
    PRIMARY KEY (setor_id, modulo_codigo)
);

-- ---------------------------------------------------------------
-- Produção
-- ---------------------------------------------------------------

CREATE TABLE especie (
    id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    nome_comum       text NOT NULL,
    nome_cientifico  text,
    linhagem         text
);

CREATE TABLE lote (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    codigo      integer NOT NULL UNIQUE,       -- código nunca é reutilizado
    especie_id  uuid NOT NULL REFERENCES especie(id),
    inicio      date NOT NULL,
    fim         date,
    status      text NOT NULL DEFAULT 'ativo' CHECK (status IN ('ativo', 'encerrado', 'cancelado'))
);

-- A quantidade de caixas pode mudar; cada mudança vira um registro novo
CREATE TABLE historico_caixas (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    lote_id     uuid NOT NULL REFERENCES lote(id),
    quantidade  integer NOT NULL CHECK (quantidade > 0),
    valido_de   date NOT NULL,
    valido_ate  date,
    motivo      text NOT NULL
);

-- Todo material físico é uma unidade: coleta, tubete (batch diário), expedição ou amostra
CREATE TABLE unidade_material (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tipo           text NOT NULL CHECK (tipo IN ('coleta', 'tubete', 'expedicao', 'amostra')),
    codigo         text NOT NULL,
    data_hora      timestamptz NOT NULL,
    lote_id        uuid REFERENCES lote(id),
    cancelado      boolean NOT NULL DEFAULT false,
    motivo_cancel  text,
    CHECK (tipo <> 'coleta' OR lote_id IS NOT NULL),   -- coleta sempre pertence a um lote
    CHECK (NOT cancelado OR motivo_cancel IS NOT NULL)
);

CREATE TABLE coleta (
    unidade_id          uuid PRIMARY KEY REFERENCES unidade_material(id),
    ordinal_informado   integer,           -- "coleta nº" anotado
    ordinal_calculado   integer,           -- calculado pelo sistema; diferença gera alerta
    data_postura_ref    date,              -- data da coleta - 1 dia (calculada)
    destino             text NOT NULL DEFAULT 'bod' CHECK (destino IN ('bod', 'matrizes', 'dividido'))
);

-- Genealogia: "esta unidade veio daquela"
CREATE TABLE ligacao (
    id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    origem_id         uuid NOT NULL REFERENCES unidade_material(id),
    destino_id        uuid NOT NULL REFERENCES unidade_material(id),
    peso_transferido  numeric(10,2),       -- em branco quando não foi medido
    metodo            text,
    CHECK (origem_id <> destino_id)
);

CREATE TABLE medicao (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    unidade_id     uuid NOT NULL REFERENCES unidade_material(id),
    tipo           text NOT NULL,          -- peso, temperatura, eclosao...
    valor          numeric(12,2) NOT NULL,
    unidade        text NOT NULL,          -- g, °C, %
    instrumento    text,
    classificacao  text NOT NULL CHECK (classificacao IN ('observado', 'informado', 'calculado', 'estimado')),
    registrado_em  timestamptz NOT NULL DEFAULT now(),
    registrado_por uuid REFERENCES usuario(id)
);

CREATE TABLE bod (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    equipamento  text NOT NULL,
    local        text
);

CREATE TABLE evento (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tipo        text NOT NULL CHECK (tipo IN ('entrada', 'saida', 'leitura', 'movimentacao')),
    unidade_id  uuid NOT NULL REFERENCES unidade_material(id),
    bod_id      uuid REFERENCES bod(id),
    motivo      text CHECK (motivo IN ('venda', 'bonificacao', 'descarte')),
    data_hora   timestamptz NOT NULL,
    CHECK (tipo <> 'saida' OR motivo IS NOT NULL)      -- saída exige motivo
);

-- ---------------------------------------------------------------
-- Qualidade e ensaios
-- ---------------------------------------------------------------

CREATE TABLE tratamento (
    id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    nome               text NOT NULL,
    descricao          text,
    versao_protocolo   integer NOT NULL DEFAULT 1,
    UNIQUE (nome, versao_protocolo)
);

CREATE TABLE atribuicao_tratamento (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tratamento_id  uuid NOT NULL REFERENCES tratamento(id),
    lote_id        uuid NOT NULL REFERENCES lote(id),
    valido_de      date NOT NULL,
    valido_ate     date
);

CREATE TABLE ensaio (
    id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    objetivo             text NOT NULL,
    desenho              text,
    unidade_experimental text,
    controle             text,
    replicas             integer,
    responsavel_id       uuid REFERENCES usuario(id)
);

CREATE TABLE ensaio_lote (
    ensaio_id  uuid NOT NULL REFERENCES ensaio(id),
    lote_id    uuid NOT NULL REFERENCES lote(id),
    PRIMARY KEY (ensaio_id, lote_id)
);

-- ---------------------------------------------------------------
-- Vendas e preço
-- ---------------------------------------------------------------

CREATE TABLE cliente (
    id       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    nome     text NOT NULL,
    contato  text
);

CREATE TABLE preco_grama (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    valor       numeric(10,2) NOT NULL CHECK (valor >= 0),
    valido_de   date NOT NULL,
    valido_ate  date
);

CREATE TABLE pedido (
    id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    cliente_id    uuid NOT NULL REFERENCES cliente(id),
    expedicao_id  uuid REFERENCES unidade_material(id),
    data          date NOT NULL,
    peso_g        numeric(10,2) NOT NULL CHECK (peso_g > 0)
);

-- ---------------------------------------------------------------
-- Insumos
-- ---------------------------------------------------------------

CREATE TABLE insumo (
    id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    nome       text NOT NULL UNIQUE,
    categoria  text NOT NULL CHECK (categoria IN ('alimentacao', 'manutencao'))
);

CREATE TABLE movimento_insumo (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    insumo_id   uuid NOT NULL REFERENCES insumo(id),
    tipo        text NOT NULL CHECK (tipo IN ('entrada', 'saida')),
    gramas      numeric(10,2) NOT NULL CHECK (gramas > 0),
    custo       numeric(10,2),
    lote_id     uuid REFERENCES lote(id),          -- quando a saída é alimentação de um lote
    data        date NOT NULL
);

-- ---------------------------------------------------------------
-- Observações e auditoria
-- ---------------------------------------------------------------

CREATE TABLE observacao (
    id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tabela      text NOT NULL,
    registro_id uuid NOT NULL,
    categoria   text,
    texto       text NOT NULL,
    autor_id    uuid REFERENCES usuario(id),
    criado_em   timestamptz NOT NULL DEFAULT now()
);

-- Auditoria só aceita INSERT (ver trigger abaixo)
CREATE TABLE auditoria (
    id           bigserial PRIMARY KEY,
    usuario_id   uuid REFERENCES usuario(id),
    quando       timestamptz NOT NULL DEFAULT now(),
    tabela       text NOT NULL,
    registro_id  uuid NOT NULL,
    acao         text NOT NULL CHECK (acao IN ('criar', 'corrigir', 'cancelar')),
    antes        jsonb,
    depois       jsonb,
    motivo       text
);

CREATE FUNCTION bloquear_alteracao() RETURNS trigger AS $$
BEGIN
    RAISE EXCEPTION 'A auditoria não pode ser alterada nem apagada';
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER auditoria_imutavel
    BEFORE UPDATE OR DELETE ON auditoria
    FOR EACH ROW EXECUTE FUNCTION bloquear_alteracao();

-- ---------------------------------------------------------------
-- Índices e uma consulta de exemplo
-- ---------------------------------------------------------------

CREATE INDEX idx_unidade_lote   ON unidade_material(lote_id);
CREATE INDEX idx_ligacao_dest   ON ligacao(destino_id);
CREATE INDEX idx_medicao_unid   ON medicao(unidade_id);

-- Peso por caixa de cada coleta, usando a quantidade de caixas vigente na data
CREATE VIEW peso_por_caixa AS
SELECT
    l.codigo                    AS lote,
    um.data_hora::date          AS data_coleta,
    c.ordinal_calculado         AS coleta_no,
    m.valor                     AS peso_g,
    hc.quantidade               AS caixas,
    round(m.valor / hc.quantidade, 4) AS g_por_caixa
FROM unidade_material um
JOIN coleta c            ON c.unidade_id = um.id
JOIN lote l              ON l.id = um.lote_id
JOIN medicao m           ON m.unidade_id = um.id AND m.tipo = 'peso'
JOIN historico_caixas hc ON hc.lote_id = l.id
                        AND um.data_hora::date >= hc.valido_de
                        AND (hc.valido_ate IS NULL OR um.data_hora::date <= hc.valido_ate)
WHERE NOT um.cancelado;

-- Rastreio: de quais lotes vieram os ovos de uma expedição (segue as ligações para trás)
CREATE FUNCTION lotes_de_origem(p_unidade uuid)
RETURNS TABLE (lote_codigo integer) AS $$
    WITH RECURSIVE ancestrais AS (
        SELECT origem_id FROM ligacao WHERE destino_id = p_unidade
        UNION
        SELECT li.origem_id FROM ligacao li JOIN ancestrais a ON li.destino_id = a.origem_id
    )
    SELECT DISTINCT l.codigo
    FROM ancestrais a
    JOIN unidade_material um ON um.id = a.origem_id
    JOIN lote l ON l.id = um.lote_id
    ORDER BY l.codigo;
$$ LANGUAGE sql STABLE;
