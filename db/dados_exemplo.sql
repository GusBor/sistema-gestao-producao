-- Dados fictícios para testar o modelo.
-- Rode depois do schema.sql:  psql -f db/schema.sql -f db/dados_exemplo.sql

INSERT INTO especie (id, nome_comum) VALUES
    ('00000000-0000-0000-0000-000000000001', 'Crisopídeo');

INSERT INTO lote (id, codigo, especie_id, inicio) VALUES
    ('00000000-0000-0000-0000-0000000000a1', 101, '00000000-0000-0000-0000-000000000001', '2026-01-05'),
    ('00000000-0000-0000-0000-0000000000a2', 102, '00000000-0000-0000-0000-000000000001', '2026-01-12');

INSERT INTO historico_caixas (lote_id, quantidade, valido_de, valido_ate, motivo) VALUES
    ('00000000-0000-0000-0000-0000000000a1', 50, '2026-01-05', '2026-01-20', 'montagem do lote'),
    ('00000000-0000-0000-0000-0000000000a1', 48, '2026-01-21', NULL,         'duas caixas unidas'),
    ('00000000-0000-0000-0000-0000000000a2', 80, '2026-01-12', NULL,         'montagem do lote');

-- Duas coletas, um tubete (batch do dia) e uma expedição
INSERT INTO unidade_material (id, tipo, codigo, data_hora, lote_id) VALUES
    ('00000000-0000-0000-0000-0000000000c1', 'coleta',    'L101-C1', '2026-01-22 09:00-03', '00000000-0000-0000-0000-0000000000a1'),
    ('00000000-0000-0000-0000-0000000000c2', 'coleta',    'L102-C1', '2026-01-22 10:00-03', '00000000-0000-0000-0000-0000000000a2'),
    ('00000000-0000-0000-0000-0000000000b1', 'tubete',    'T-2026-01-22', '2026-01-22 17:00-03', NULL),
    ('00000000-0000-0000-0000-0000000000e1', 'expedicao', 'EXP-0001', '2026-02-02 08:00-03', NULL);

INSERT INTO coleta (unidade_id, ordinal_calculado, data_postura_ref) VALUES
    ('00000000-0000-0000-0000-0000000000c1', 9, '2026-01-21'),
    ('00000000-0000-0000-0000-0000000000c2', 5, '2026-01-21');

INSERT INTO medicao (unidade_id, tipo, valor, unidade, classificacao) VALUES
    ('00000000-0000-0000-0000-0000000000c1', 'peso', 12.00, 'g', 'observado'),
    ('00000000-0000-0000-0000-0000000000c2', 'peso', 20.00, 'g', 'observado');

INSERT INTO ligacao (origem_id, destino_id, peso_transferido) VALUES
    ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000b1', 12.00),
    ('00000000-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000b1', 20.00),
    ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000e1', 15.00);
