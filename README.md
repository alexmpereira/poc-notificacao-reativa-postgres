# PoC: Notificação Reativa (Push) com PostgreSQL 🚀

Esta Prova de Conceito (PoC) demonstra como implementar uma arquitetura orientada a eventos utilizando recursos nativos do PostgreSQL (`LISTEN` / `NOTIFY` e `Triggers`).

O objetivo é substituir o clássico e custoso modelo de "Polling" (onde a aplicação pergunta repetidamente ao banco se há novos dados) por um modelo "Push" (onde o banco notifica proativamente a aplicação apenas quando um dado é alterado).

## 🧠 O Conceito

1. **Trigger & Notify:** Uma trigger no banco de dados observa a tabela `ativos`. Quando ocorre um `UPDATE` na coluna `preco`, ela dispara a função `pg_notify()`, enviando a nova linha em formato JSON para um canal chamado `canal_ativos_atualizados`.
2. **Listen:** A aplicação Node.js mantém uma conexão aberta com o banco e utiliza o comando `LISTEN canal_ativos_atualizados`.
3. **Reatividade:** A aplicação fica em silêncio absoluto (zero consumo de CPU com queries de leitura). Assim que o banco processa um `UPDATE`, ele "empurra" a notificação via TCP para o Node.js, que reage em tempo real.

## 📁 Estrutura do Projeto

* `docker-compose.yml`: Orquestra a subida do Banco de Dados e da Aplicação Node.js na mesma rede.
* `Dockerfile`: Prepara a imagem do backend Node.js.
* `init.sql`: Script de DDL que cria a tabela, a trigger, a função emissora e popula o banco com dados de teste no primeiro *up* do container.
* `package.json` / `index.js`: Backend minimalista usando a biblioteca `pg` para escutar as notificações passivamente.

---

## 🛠️ Como Rodar o Ambiente

### Pré-requisitos
* [Docker](https://www.docker.com/) e Docker Compose instalados na máquina.

### Passo a Passo de Execução

1. **Suba toda a infraestrutura:**
   Abra o terminal na raiz do projeto (onde está o `docker-compose.yml`) e execute o comando abaixo. Ele fará o build do Node.js e subirá o banco de dados em segundo plano.
   ```bash
   docker-compose up --build -d
   ```
2. Acessar o pgAdmin

    - Abra no seu navegador: http://localhost:5050

        - Faça login com as credenciais que definimos:

            - E-mail: admin@admin.com

            - Senha: admin
3. Conectar o painel ao nosso Banco

    Como o pgAdmin está rodando "zerado", precisamos apontar ele para o nosso banco:

    1. No menu esquerdo, clique em Add New Server.

    2. Na aba General, dê um nome (ex: Meu Banco PoC).

    3. Na aba Connection, preencha exatamente assim (isso é muito importante pois estão na mesma rede Docker):

        - Host name/address: postgres-db (tem que ser o nome do container, não use localhost)

        - Port: 5432

        - Maintenance database: cqn_db

        - Username: root

        - Password: rootpassword

        - Clique em Save.

### Como Simular (O Teste Prático)

Para ver a mágica acontecer, precisamos simular um sistema externo (como uma bolsa de valores) alterando o preço do ativo diretamente no banco de dados, e observar o Node.js reagindo instantaneamente.

**Passo 1: Abra os logs do Backend (Ouvinte)**

Em um terminal, execute o comando abaixo para "assistir" o que o Node.js está fazendo. Deixe este terminal visível na sua tela.

```bash
docker logs -f poc-node-app
```

_Você verá a mensagem informando que ele está conectado e aguardando em silêncio._

**Passo 2: Conecte-se ao Banco de Dados (Emissor)**

Abra uma nova janela de terminal (lado a lado com a anterior) e acesse o terminal do Postgres dentro do Docker:

```bash
docker exec -it poc-postgres-db psql -U root -d cqn_db
```

**Passo 3: Dispare o Evento (O UPDATE)**

Dentro do painel do Postgres (cqn_db=#), execute o comando SQL abaixo simulando uma variação de preço no mercado:

```bash
UPDATE ativos SET preco = 115.75, ultima_atualizacao = CURRENT_TIMESTAMP WHERE ticker = 'BTLG11';
```

**O Resultado:**

Assim que você pressionar Enter no SQL, olhe imediatamente para o terminal do Passo 1 (onde estão os logs do Node.js). O backend receberá o Push instantaneamente, exibindo:

```
🔔 [NOVA NOTIFICAÇÃO RECEBIDA]
Canal: canal_ativos_atualizados
O ativo BTLG11 atualizou o preço para R$ 115.75
Payload completo: { id: 1, ticker: 'BTLG11', preco: 115.75, ... }
```

Experimente fazer atualizações em outros tickers (HGBS11, MXRF11) e veja o backend reagindo em milissegundos, comprovando a eficiência da arquitetura reativa sem nenhuma repetição de SELECT.