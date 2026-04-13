# Arquivo: Dockerfile
FROM node:18-alpine

# Define o diretório de trabalho dentro do container
WORKDIR /usr/src/app

# Copia os arquivos de dependência e instala
COPY package.json ./
RUN npm install

# Copia o restante do código
COPY index.js ./

# Comando para iniciar a aplicação
CMD ["node", "index.js"]