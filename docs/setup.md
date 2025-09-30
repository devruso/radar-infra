# Setup - Projeto Radar

## Visão Geral
O **Radar** é um sistema de recomendação acadêmica que auxilia estudantes universitários na escolha de disciplinas, considerando restrições pessoais e regras acadêmicas.

## Pré-requisitos
- Docker e Docker Compose instalados
- Git instalado
- Portas disponíveis: 3000 (frontend), 8080 (backend), 3306 (MySQL)

## Estrutura dos Repositórios

O projeto é dividido em 3 repositórios principais:

### 1. radar-webapp (Frontend)
- **Tecnologias**: React + Vite + TypeScript + TailwindCSS
- **Função**: Interface de usuário para recomendação de disciplinas
- **Repositório**: `https://github.com/devruso/radar-webapp`

### 2. radar-webapi (Backend)
- **Tecnologias**: Spring Boot 3 + Java 21 + MySQL + JWT
- **Função**: API REST, regras de negócio e persistência
- **Repositório**: `https://github.com/devruso/radar-webapi`

### 3. radar-webscrapping (Scrapers)
- **Tecnologias**: Python 3 + FastAPI + Playwright + BeautifulSoup
- **Função**: Coleta de dados do portal acadêmico
- **Repositório**: `https://github.com/devruso/radar-webscrapping`

## Como rodar localmente

### 1. Clone o repositório de infraestrutura
```bash
git clone https://github.com/devruso/radar-infra.git
cd radar-infra
```

### 2. Clone os repositórios dos microserviços
```bash
# Clone todos os repositórios na mesma pasta
git clone https://github.com/devruso/radar-webapp.git
git clone https://github.com/devruso/radar-webapi.git
git clone https://github.com/devruso/radar-webscrapping.git
```

### 3. Configure as variáveis de ambiente
```bash
# Copie o arquivo de exemplo
cp .env.example .env

# Edite as variáveis conforme necessário
# Importante: Nunca commite o arquivo .env real!
```

### 4. Execute o sistema completo
```bash
# Constrói e sobe todos os containers
docker compose up --build

# Para rodar em background
docker compose up --build -d
```

### 5. Acesse as aplicações
- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:8080
- **Documentação da API**: http://localhost:8080/swagger-ui.html
- **MySQL**: localhost:3306

## Comandos úteis

### Parar todos os serviços
```bash
docker compose down
```

### Ver logs dos serviços
```bash
# Todos os logs
docker compose logs -f

# Log específico
docker compose logs -f radar-webapi
docker compose logs -f radar-webapp
docker compose logs -f mysql
```

### Executar comandos dentro dos containers
```bash
# Acessar o MySQL
docker compose exec mysql mysql -u radar_user -p radar_db

# Acessar o container do backend
docker compose exec radar-webapi bash

# Acessar o container do frontend
docker compose exec radar-webapp sh
```

### Rebuild de um serviço específico
```bash
docker compose up --build radar-webapi
docker compose up --build radar-webapp
```

## Desenvolvimento

### Para desenvolver localmente sem Docker:

#### Backend (radar-webapi)
```bash
cd radar-webapi
# Certifique-se que o MySQL está rodando (via Docker)
docker compose up mysql -d
./mvnw spring-boot:run
```

#### Frontend (radar-webapp)
```bash
cd radar-webapp
npm install
npm run dev
```

## Troubleshooting

### Problemas comuns:

1. **Porta já em uso**
   - Verifique se as portas 3000, 8080 ou 3306 estão sendo usadas
   - Use `netstat -tulpn | grep :PORTA` no Linux/Mac ou `netstat -an | findstr :PORTA` no Windows

2. **Container não conecta ao MySQL**
   - Aguarde alguns segundos para o MySQL inicializar completamente
   - Verifique os logs: `docker compose logs mysql`

3. **Frontend não consegue acessar a API**
   - Verifique se o backend está rodando na porta 8080
   - Confirme as variáveis de ambiente da API no frontend

4. **Erro de permissão no Docker**
   - No Linux/Mac, pode ser necessário usar `sudo` ou adicionar seu usuário ao grupo docker

### Reset completo do ambiente
```bash
# Para e remove todos os containers, redes e volumes
docker compose down -v
docker system prune -f

# Rebuild completo
docker compose up --build
```

## Próximos passos após setup

1. Verifique se todos os serviços estão funcionando
2. Acesse a documentação da API (Swagger) para entender os endpoints
3. Consulte `docs/architecture.md` para entender a arquitetura do sistema
4. Consulte `docs/ci-cd.md` para configurar o pipeline de deploy
