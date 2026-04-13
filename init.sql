-- Arquivo: init.sql

-- 1. Criação da Tabela
CREATE TABLE ativos (
    id SERIAL PRIMARY KEY,
    ticker VARCHAR(10) UNIQUE NOT NULL,
    preco NUMERIC(10, 2) NOT NULL,
    ultima_atualizacao TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Função que formata os dados e dispara a notificação
CREATE OR REPLACE FUNCTION notificar_mudanca_preco()
RETURNS trigger AS $$
BEGIN
  -- O pg_notify recebe o 'canal' e o 'payload' (a linha alterada em formato JSON)
  PERFORM pg_notify(
    'canal_ativos_atualizados',
    row_to_json(NEW)::text
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 3. Trigger que observa o UPDATE na tabela e chama a função
CREATE TRIGGER trigger_notifica_preco
AFTER UPDATE OF preco ON ativos
FOR EACH ROW
EXECUTE FUNCTION notificar_mudanca_preco();

-- 4. Carga inicial de dados para a simulação
INSERT INTO ativos (ticker, preco) VALUES
('BTLG11', 100.50),
('HGBS11', 215.20),
('MXRF11', 10.45);