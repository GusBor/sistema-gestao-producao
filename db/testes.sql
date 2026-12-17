-- Testes das regras do banco. Rode depois de schema.sql e dados_exemplo.sql.
-- Cada bloco mostra OK ou FALHOU.

\echo '1. Peso por caixa usa a quantidade de caixas vigente na data'
SELECT CASE WHEN g_por_caixa = 0.25 THEN 'OK' ELSE 'FALHOU' END
FROM peso_por_caixa WHERE lote = 101;          -- 12 g / 48 caixas

\echo '2. Rastreio da expedição chega aos dois lotes'
SELECT CASE WHEN array_agg(lote_codigo) = ARRAY[101, 102] THEN 'OK' ELSE 'FALHOU' END
FROM lotes_de_origem('00000000-0000-0000-0000-0000000000e1');

\echo '3. Coleta sem lote é recusada'
DO $$ BEGIN
    INSERT INTO unidade_material (tipo, codigo, data_hora) VALUES ('coleta', 'X', now());
    RAISE NOTICE 'FALHOU';
EXCEPTION WHEN check_violation THEN RAISE NOTICE 'OK';
END $$;

\echo '4. Saída da BOD sem motivo é recusada'
DO $$ BEGIN
    INSERT INTO evento (tipo, unidade_id, data_hora)
    VALUES ('saida', '00000000-0000-0000-0000-0000000000b1', now());
    RAISE NOTICE 'FALHOU';
EXCEPTION WHEN check_violation THEN RAISE NOTICE 'OK';
END $$;

\echo '5. Auditoria não pode ser apagada'
INSERT INTO auditoria (tabela, registro_id, acao, motivo)
VALUES ('lote', '00000000-0000-0000-0000-0000000000a1', 'corrigir', 'teste');
DO $$ BEGIN
    DELETE FROM auditoria;
    RAISE NOTICE 'FALHOU';
EXCEPTION WHEN raise_exception THEN RAISE NOTICE 'OK';
END $$;
