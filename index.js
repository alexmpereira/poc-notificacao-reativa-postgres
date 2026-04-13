// Arquivo: index.js
import pkg from 'pg';
const { Client } = pkg;

// O host agora é o nome do container do banco no docker-compose
const client = new Client({
  user: 'root',
  password: 'rootpassword',
  host: 'postgres-db',
  port: 5432,
  database: 'cqn_db',
});

// Função para tentar conectar com intervalo (esperando o banco subir)
const delay = (ms) => new Promise(res => setTimeout(res, ms));

async function iniciarEscuta() {
  let conectado = false;

  while (!conectado) {
    try {
      await client.connect();
      conectado = true;
      console.log('✅ Conectado ao PostgreSQL com sucesso!');
    } catch (err) {
      console.log('⏳ Banco de dados ainda iniciando... tentando novamente em 2 segundos.');
      await delay(2000);
    }
  }

  // 1. Configura o ouvinte para qualquer notificação recebida
  client.on('notification', (msg) => {
    console.log('\n🔔 [NOVA NOTIFICAÇÃO RECEBIDA]');
    console.log('Canal:', msg.channel);

    const dados = JSON.parse(msg.payload);
    console.log(`O ativo ${dados.ticker} atualizou o preço para R$ ${dados.preco}`);
    console.log('Payload completo:', dados);
  });

  // 2. Inscreve-se no canal específico definido na Trigger
  await client.query('LISTEN canal_ativos_atualizados');
  console.log('🎧 Aguardando atualizações de preços em silêncio (Push Mode)...');
}

iniciarEscuta();