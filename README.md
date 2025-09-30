# 🎯 Radar - Sistema de Recomendação Acadêmica
### Infraestrutura Completa e Escalável

[![Docker](https://img.shields.io/badge/Docker-20.10+-blue.svg)](https://docker.com)
[![Docker Compose](https://img.shields.io/badge/Docker%20Compose-2.0+-blue.svg)](https://docs.docker.com/compose/)
[![MySQL](https://img.shields.io/badge/MySQL-8.0-orange.svg)](https://mysql.com)
[![Redis](https://img.shields.io/badge/Redis-7.2-red.svg)](https://redis.io)
[![Prometheus](https://img.shields.io/badge/Prometheus-Latest-orange.svg)](https://prometheus.io)
[![Grafana](https://img.shields.io/badge/Grafana-Latest-orange.svg)](https://grafana.com)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

## 📋 Visão Geral

O **Radar** é um sistema acadêmico de recomendação inteligente projetado para ajudar estudantes da UFBA a descobrir disciplinas relevantes baseadas em seu histórico e preferências. Este repositório contém toda a **infraestrutura enterprise** necessária para executar o sistema de forma escalável, confiável e monitorada.

### 🏗️ Arquitetura do Sistema

```mermaid
graph TB
    subgraph "Frontend"
        A[radar-webapp<br/>React + Vite + TypeScript]
    end
    
    subgraph "Backend"
        B[radar-webapi<br/>Spring Boot 3 + Java 21]
    end
    
    subgraph "Data Processing"
        C[radar-webscrapping<br/>Python + FastAPI<br/>Clean Architecture]
    end
    
    subgraph "Data Layer"
        D[(MySQL 8.0<br/>Dados Principais)]
        E[(Redis 7.2<br/>Cache + Filas)]
        F[(PostgreSQL 15<br/>Analytics)]
    end
    
    subgraph "Monitoring"
        G[Prometheus<br/>Métricas]
        H[Grafana<br/>Dashboards]
    end
    
    A --> B
    B --> D
    B --> E
    C --> D
    C --> E
    C --> F
    B --> G
    C --> G
    G --> H
```

### 🚀 Componentes Principais

| Componente | Tecnologia | Porta | Descrição |
|------------|------------|--------|-----------|
| **Frontend** | React + Vite + TypeScript + TailwindCSS | 3000 | Interface web responsiva |
| **Backend API** | Spring Boot 3 + Java 21 | 8080 | API REST com autenticação JWT |
| **WebScrapping** | Python + FastAPI + Clean Architecture | 8000 | Coleta e processamento de dados do SIGAA |
| **MySQL** | 8.0 | 3306 | Banco principal (usuários, cursos, recomendações) |
| **Redis** | 7.2 | 6379 | Cache de alta performance e filas |
| **PostgreSQL** | 15 | 5432 | Analytics e data warehouse |
| **Prometheus** | Latest | 9090 | Coleta de métricas |
| **Grafana** | Latest | 3001 | Dashboards e visualizações |

## ⚡ Setup Rápido

### Pré-requisitos
- Docker 20.10+
- Docker Compose 2.0+
- Git
- 4GB RAM disponível
- 10GB espaço em disco

### 🔧 Instalação Básica

```bash
# 1. Clone o repositório
git clone https://github.com/devruso/radar-infra.git
cd radar-infra

# 2. Configure as variáveis de ambiente
copy .env.example .env
# Edite o .env com suas configurações

# 3. Execute o sistema completo
docker compose up -d

# 4. Verifique se todos os serviços estão funcionando
./scripts/maintenance/health-check.sh
```

### 🌟 Setup com Monitoramento

```bash
# Executar com stack completa de monitoramento
docker compose --profile monitoring up -d

# Acessar dashboards
echo "Grafana: http://localhost:3001 (admin/admin)"
echo "Prometheus: http://localhost:9090"
```

### 🏭 Setup para Produção

```bash
# Configurar ambiente de produção
docker compose --profile production --profile monitoring up -d

# Deploy automatizado
./scripts/maintenance/deploy.sh --full
```

## 📊 URLs de Acesso

### 🖥️ Aplicações
- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:8080
- **WebScrapping**: http://localhost:8000
- **API Documentation**: http://localhost:8080/swagger-ui.html

### 📈 Monitoramento
- **Grafana**: http://localhost:3001 (admin/admin)
- **Prometheus**: http://localhost:9090
- **Health Checks**: http://localhost:8080/actuator/health

### 🗄️ Bancos de Dados
- **MySQL**: localhost:3306
- **Redis**: localhost:6379
- **PostgreSQL**: localhost:5432

## 🛠️ Comandos Úteis

### Docker Compose

```bash
# Iniciar todos os serviços
docker compose up -d

# Parar todos os serviços
docker compose down

# Ver logs em tempo real
docker compose logs -f radar-webscrapping

# Reiniciar serviço específico
docker compose restart radar-webscrapping

# Rebuild e restart
docker compose up -d --build
```

### Scripts de Automação

```bash
# Health check completo
./scripts/maintenance/health-check.sh --full

# Deploy para desenvolvimento
./scripts/maintenance/deploy.sh --dev

# Backup completo
./scripts/backup/backup.sh

# Limpeza do sistema
./scripts/maintenance/cleanup.sh --full

# Listar backups disponíveis
./scripts/backup/restore.sh --list
```

### Diagnóstico e Troubleshooting

```bash
# Status dos containers
docker compose ps

# Uso de recursos
docker stats

# Logs de erro
docker compose logs radar-webscrapping | grep -i error

# Métricas do sistema
curl http://localhost:9090/metrics
```

## 📚 Documentação Detalhada

### 📖 Guias Principais
- **[Setup Completo](docs/setup.md)** - Instalação detalhada e configuração
- **[Arquitetura](docs/architecture.md)** - Documentação técnica completa
- **[CI/CD](docs/ci-cd.md)** - Pipelines de deployment e automação
- **[Guia Operacional](OPERATIONAL_GUIDE.md)** - Procedimentos de produção

### 🔧 Configuração Avançada
- **[Variables de Ambiente](.env.example)** - Todas as configurações disponíveis
- **[Docker Compose](docker-compose.yml)** - Orquestração de serviços
- **[Monitoring](monitoring/)** - Configurações do Prometheus e Grafana

## 🏃‍♂️ Desenvolvimento

### Estrutura do Projeto

```
radar-infra/
├── 📁 docs/                     # Documentação
│   ├── setup.md                # Guia de instalação
│   ├── architecture.md         # Arquitetura técnica
│   └── ci-cd.md                # Pipelines e automação
├── 📁 scripts/                  # Scripts de automação
│   ├── backup/                 # Backup e restore
│   └── maintenance/            # Deploy e manutenção
├── 📁 monitoring/               # Configurações de monitoramento
│   ├── prometheus/             # Configuração do Prometheus
│   └── grafana/                # Dashboards do Grafana
├── 📁 .gitignores/             # Templates de .gitignore
├── 📁 licenses/                # Licenças para todos os repositórios
├── docker-compose.yml          # Orquestração principal
├── .env.example                # Template de variáveis
└── OPERATIONAL_GUIDE.md        # Manual operacional
```

### Perfis de Deployment

| Perfil | Comando | Descrição |
|--------|---------|-----------|
| **Padrão** | `docker compose up -d` | Desenvolvimento básico |
| **Monitoring** | `docker compose --profile monitoring up -d` | Com Prometheus + Grafana |
| **Production** | `docker compose --profile production up -d` | Com PostgreSQL para analytics |
| **Full** | `docker compose --profile monitoring --profile production up -d` | Stack completa |

### Variáveis de Ambiente Importantes

```bash
# Aplicação
ENVIRONMENT=development          # development/staging/production
DEBUG_MODE=false                # Debug logs

# Banco de Dados
MYSQL_ROOT_PASSWORD=radar123     # Senha do MySQL
REDIS_PASSWORD=redis123         # Senha do Redis

# Segurança
JWT_SECRET=seu-jwt-secret-aqui   # Chave JWT (64+ caracteres)
ENCRYPTION_KEY=sua-chave-encrypt # Chave de criptografia

# WebScrapping
BROWSER_HEADLESS=true           # Execução headless do browser
SCRAPING_DELAY=2000             # Delay entre requests (ms)
MAX_CONCURRENT_SCRAPERS=3       # Scrapers simultâneos
```

## 🔒 Segurança

### Checklist de Segurança

- ✅ Senhas fortes em todas as variáveis de ambiente
- ✅ JWT secrets únicos e complexos (64+ caracteres)
- ✅ Containers executando como usuário não-root
- ✅ Network isolation entre serviços
- ✅ Volumes com permissões adequadas
- ✅ Logs estruturados sem exposição de dados sensíveis
- ✅ Health checks para detecção de problemas
- ✅ Backup automático com retenção configurável

### Geração de Secrets Seguros

```bash
# JWT Secret (64 caracteres)
openssl rand -base64 64

# Database Password (32 caracteres)
openssl rand -base64 32

# Encryption Key (32 bytes em hex)
openssl rand -hex 32
```

## 📊 Monitoramento e Observabilidade

### Métricas Principais

#### 🖥️ Sistema
- CPU Usage < 80%
- Memory Usage < 85%
- Disk Usage < 90%
- Load Average < 2.0

#### 🚀 Aplicação
- API Response Time < 500ms
- Error Rate < 5%
- Scraping Success Rate > 95%
- Active Connections < 1000

#### 📈 Negócio
- Recomendações geradas por hora
- Usuários ativos
- Taxa de satisfação
- Cobertura de disciplinas

### Dashboards Grafana

- **System Overview** - Métricas de infraestrutura
- **Application Performance** - Performance das aplicações
- **WebScrapping Metrics** - Status do web scraping
- **Database Performance** - Performance dos bancos de dados
- **User Activity** - Atividade dos usuários

## 🔄 Backup e Recovery

### Estratégia de Backup

| Tipo | Frequência | Retenção | Conteúdo |
|------|------------|----------|----------|
| **Incremental** | Diário | 7 dias | Dados modificados |
| **Completo** | Semanal | 4 semanas | Todos os dados |
| **Arquival** | Mensal | 12 meses | Backup completo |

### Comandos de Backup

```bash
# Backup manual completo
./scripts/backup/backup.sh

# Backup apenas do banco de dados
DATABASE_ONLY=true ./scripts/backup/backup.sh

# Listar backups disponíveis
./scripts/backup/restore.sh --list

# Restaurar backup específico
./scripts/backup/restore.sh 20241001_143000
```

## 🚨 Troubleshooting

### Problemas Comuns

#### WebScrapping não consegue acessar SIGAA
```bash
# Verificar conectividade
curl -I https://sigaa.ufba.br

# Ver logs detalhados
docker compose logs radar-webscrapping | tail -50

# Executar em modo debug
BROWSER_HEADLESS=false docker compose up radar-webscrapping
```

#### Alto uso de memória
```bash
# Ver uso atual
docker stats

# Limpar cache
./scripts/maintenance/cleanup.sh --full

# Ajustar limites no docker-compose.yml
```

#### Banco de dados lento
```bash
# Otimizar tabelas
./scripts/maintenance/cleanup.sh --db-optimize

# Ver queries ativas
docker compose exec mysql mysql -u root -p -e "SHOW PROCESSLIST;"
```

### Logs Importantes

```bash
# Logs da aplicação
docker compose logs -f radar-webscrapping

# Logs do sistema
docker compose logs -f

# Logs de erro específicos
docker compose logs radar-webscrapping 2>&1 | grep -i "error\|exception\|fail"
```

## 🤝 Contribuição

### Repositórios Relacionados

- **[radar-webapp](https://github.com/devruso/radar-webapp)** - Frontend React
- **[radar-webapi](https://github.com/devruso/radar-webapi)** - Backend Spring Boot
- **[radar-webscrapping](https://github.com/devruso/radar-webscrapping)** - WebScrapping Python

### Como Contribuir

1. Fork o projeto
2. Crie uma branch para sua feature (`git checkout -b feature/nova-feature`)
3. Commit suas mudanças (`git commit -m 'Adiciona nova feature'`)
4. Push para a branch (`git push origin feature/nova-feature`)
5. Abra um Pull Request

### Padrões de Código

- **Docker**: Siga as melhores práticas de containerização
- **Scripts**: Use bash com error handling adequado
- **Documentação**: Mantenha README e docs atualizados
- **Commits**: Use conventional commits

## 📞 Suporte

### Contatos

- **Issues**: [GitHub Issues](https://github.com/devruso/radar-infra/issues)
- **Documentação**: Consulte a pasta `docs/`
- **Emergências**: Siga o [Guia Operacional](OPERATIONAL_GUIDE.md)

### Níveis de Suporte

1. **Nível 1** - Operação básica (restart, health checks)
2. **Nível 2** - Desenvolvimento (bugs, performance)
3. **Nível 3** - Infraestrutura (rede, hardware, disaster recovery)

## 📄 Licença

Este projeto está licenciado sob a **MIT License** - veja o arquivo [LICENSE](LICENSE) para detalhes.

### Licenças dos Componentes
- **radar-infra**: [MIT License](LICENSE)
- **radar-webapp**: [MIT License](licenses/LICENSE.radar-webapp)
- **radar-webapi**: [MIT License](licenses/LICENSE.radar-webapi)
- **radar-webscrapping**: [MIT License](licenses/LICENSE.radar-webscrapping)

## 🎯 Roadmap

### ✅ Versão 1.0 (Atual)
- [x] Infraestrutura básica com Docker Compose
- [x] Sistema de monitoramento completo
- [x] Scripts de automação e manutenção
- [x] Backup e recovery automatizado
- [x] Documentação completa

### 🚀 Versão 1.1 (Próxima)
- [ ] Kubernetes manifests
- [ ] CI/CD com GitHub Actions
- [ ] SSL/TLS automatizado
- [ ] Load balancing
- [ ] Auto-scaling

### 🌟 Versão 2.0 (Futuro)
- [ ] Microservices architecture
- [ ] Event-driven architecture
- [ ] Machine Learning pipeline
- [ ] Multi-region deployment
- [ ] Advanced analytics

---

<div align="center">

**🎯 Radar - Sistema de Recomendação Acadêmica**

[![GitHub Stars](https://img.shields.io/github/stars/devruso/radar-infra?style=social)](https://github.com/devruso/radar-infra)
[![GitHub Forks](https://img.shields.io/github/forks/devruso/radar-infra?style=social)](https://github.com/devruso/radar-infra)
[![GitHub Issues](https://img.shields.io/github/issues/devruso/radar-infra)](https://github.com/devruso/radar-infra/issues)

**Desenvolvido com ❤️ para a comunidade acadêmica da UFBA**

</div>