# CI/CD Pipeline - Projeto Radar

## Visão Geral

O pipeline de CI/CD do projeto **Radar** automatiza o processo de build, teste e deploy dos três microserviços, garantindo qualidade de código e deploy seguro.

## Estratégia de Branching

### Git Flow Simplificado
- **main**: Branch de produção (sempre estável)
- **develop**: Branch de desenvolvimento (integração contínua)
- **feature/***: Branches para desenvolvimento de features
- **hotfix/***: Branches para correções urgentes em produção

### Proteção de Branches
- **main**: Requer pull request + review + CI passando
- **develop**: Requer CI passando
- Pull requests obrigatórios para merge

## Pipeline por Repositório

### 1. radar-webapi (Backend)

#### Ferramentas Utilizadas:
- **GitHub Actions**: Orquestração do pipeline
- **Maven**: Build e dependency management
- **JUnit 5**: Testes unitários
- **Testcontainers**: Testes integrados com MySQL
- **Docker**: Containerização
- **SonarQube**: Análise de qualidade de código

#### Pipeline Steps:

```yaml
# .github/workflows/ci-cd.yml
name: CI/CD Pipeline - Backend

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main, develop ]

jobs:
  test:
    runs-on: ubuntu-latest
    services:
      mysql:
        image: mysql:8.0
        env:
          MYSQL_ROOT_PASSWORD: root
          MYSQL_DATABASE: radar_test
        options: >-
          --health-cmd="mysqladmin ping"
          --health-interval=10s
          --health-timeout=5s
          --health-retries=3

    steps:
    - uses: actions/checkout@v3
    
    - name: Set up JDK 21
      uses: actions/setup-java@v3
      with:
        java-version: '21'
        distribution: 'temurin'
        
    - name: Cache Maven dependencies
      uses: actions/cache@v3
      with:
        path: ~/.m2
        key: ${{ runner.os }}-m2-${{ hashFiles('**/pom.xml') }}
        
    - name: Run unit tests
      run: ./mvnw test
      
    - name: Run integration tests
      run: ./mvnw verify -Pintegration-tests
      
    - name: Generate test report
      uses: dorny/test-reporter@v1
      if: success() || failure()
      with:
        name: Maven Tests
        path: target/surefire-reports/*.xml
        reporter: java-junit

  quality:
    needs: test
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v3
    
    - name: SonarQube Scan
      uses: sonarqube-quality-gate-action@master
      env:
        SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}

  build:
    needs: [test, quality]
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main' || github.ref == 'refs/heads/develop'
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Set up Docker Buildx
      uses: docker/setup-buildx-action@v2
      
    - name: Login to Docker Hub
      uses: docker/login-action@v2
      with:
        username: ${{ secrets.DOCKER_USERNAME }}
        password: ${{ secrets.DOCKER_TOKEN }}
        
    - name: Build and push Docker image
      uses: docker/build-push-action@v4
      with:
        context: .
        push: true
        tags: |
          radar/webapi:${{ github.sha }}
          radar/webapi:${{ github.ref_name }}
```

#### Dockerfile otimizado:
```dockerfile
# Dockerfile
FROM openjdk:21-jdk-slim as builder

WORKDIR /app
COPY pom.xml .
COPY src src/

RUN ./mvnw clean package -DskipTests

FROM openjdk:21-jre-slim

WORKDIR /app
COPY --from=builder /app/target/radar-webapi-*.jar app.jar

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
```

### 2. radar-webapp (Frontend)

#### Ferramentas Utilizadas:
- **GitHub Actions**: Orquestração do pipeline
- **Node.js**: Runtime para build
- **Vite**: Build tool
- **Vitest**: Testes unitários
- **Cypress**: Testes end-to-end
- **ESLint/Prettier**: Linting e formatação
- **Docker**: Containerização

#### Pipeline Steps:

```yaml
# .github/workflows/frontend-ci-cd.yml
name: CI/CD Pipeline - Frontend

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main, develop ]

jobs:
  test:
    runs-on: ubuntu-latest
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Setup Node.js
      uses: actions/setup-node@v3
      with:
        node-version: '18'
        cache: 'npm'
        
    - name: Install dependencies
      run: npm ci
      
    - name: Lint code
      run: npm run lint
      
    - name: Type check
      run: npm run type-check
      
    - name: Run unit tests
      run: npm run test:unit
      
    - name: Build application
      run: npm run build
      
    - name: Run E2E tests
      uses: cypress-io/github-action@v5
      with:
        start: npm run preview
        wait-on: 'http://localhost:4173'

  build:
    needs: test
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main' || github.ref == 'refs/heads/develop'
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Build and push Docker image
      uses: docker/build-push-action@v4
      with:
        context: .
        push: true
        tags: |
          radar/webapp:${{ github.sha }}
          radar/webapp:${{ github.ref_name }}
```

#### Dockerfile otimizado:
```dockerfile
# Multi-stage build para otimizar tamanho final
FROM node:18-alpine as builder

WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production

COPY . .
RUN npm run build

FROM nginx:alpine
COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/nginx.conf

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
```

### 3. radar-webscrapping (Scrapers)

#### Ferramentas Utilizadas:
- **GitHub Actions**: Orquestração do pipeline
- **Python**: Runtime
- **pytest**: Framework de testes
- **Black**: Formatação de código
- **flake8**: Linting
- **Docker**: Containerização

#### Pipeline Steps:

```yaml
# .github/workflows/scrapers-ci-cd.yml
name: CI/CD Pipeline - Scrapers

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main, develop ]

jobs:
  test:
    runs-on: ubuntu-latest
    strategy:
      matrix:
        python-version: [3.11, 3.12]
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Set up Python ${{ matrix.python-version }}
      uses: actions/setup-python@v4
      with:
        python-version: ${{ matrix.python-version }}
        
    - name: Cache pip dependencies
      uses: actions/cache@v3
      with:
        path: ~/.cache/pip
        key: ${{ runner.os }}-pip-${{ hashFiles('**/requirements.txt') }}
        
    - name: Install dependencies
      run: |
        pip install -r requirements.txt
        pip install -r requirements-dev.txt
        
    - name: Lint with flake8
      run: flake8 src/ tests/
      
    - name: Format check with black
      run: black --check src/ tests/
      
    - name: Type check with mypy
      run: mypy src/
      
    - name: Run tests
      run: pytest tests/ --cov=src/ --cov-report=xml
      
    - name: Upload coverage to Codecov
      uses: codecov/codecov-action@v3

  build:
    needs: test
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main' || github.ref == 'refs/heads/develop'
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Build and push Docker image
      uses: docker/build-push-action@v4
      with:
        context: .
        push: true
        tags: |
          radar/webscrapping:${{ github.sha }}
          radar/webscrapping:${{ github.ref_name }}
```

## Estratégias de Deploy

### 1. Ambiente de Desenvolvimento
- **Trigger**: Push para branch `develop`
- **Deploy**: Automático para ambiente de dev
- **Validação**: Testes automatizados + smoke tests

### 2. Ambiente de Staging
- **Trigger**: Pull request para `main`
- **Deploy**: Automático após aprovação nos testes
- **Validação**: Testes de integração completos

### 3. Ambiente de Produção
- **Trigger**: Merge para `main`
- **Deploy**: Manual (aprovação requerida)
- **Estratégia**: Blue-Green deployment
- **Rollback**: Automático em caso de falha

## Configuração de Ambientes

### Variáveis de Ambiente por Stage:

#### Development:
```yaml
environment:
  name: development
  url: https://dev.radar.com.br
variables:
  DATABASE_URL: jdbc:mysql://dev-mysql:3306/radar_dev
  JWT_SECRET: ${{ secrets.JWT_SECRET_DEV }}
  LOG_LEVEL: DEBUG
```

#### Staging:
```yaml
environment:
  name: staging
  url: https://staging.radar.com.br
variables:
  DATABASE_URL: jdbc:mysql://staging-mysql:3306/radar_staging
  JWT_SECRET: ${{ secrets.JWT_SECRET_STAGING }}
  LOG_LEVEL: INFO
```

#### Production:
```yaml
environment:
  name: production
  url: https://radar.com.br
variables:
  DATABASE_URL: ${{ secrets.DATABASE_URL_PROD }}
  JWT_SECRET: ${{ secrets.JWT_SECRET_PROD }}
  LOG_LEVEL: WARN
```

## Monitoramento do Pipeline

### Métricas Acompanhadas:
- **Lead Time**: Tempo do commit ao deploy
- **Deployment Frequency**: Frequência de deploys
- **Mean Time to Recovery**: Tempo para recuperação de falhas
- **Change Failure Rate**: Taxa de falha em mudanças

### Notificações:
- **Slack**: Notificações de build/deploy
- **Email**: Alertas de falha em produção
- **GitHub**: Status checks automáticos

## Qualidade e Segurança

### Gates de Qualidade:
- **Cobertura de testes**: Mínimo 80%
- **Duplicação de código**: Máximo 3%
- **Vulnerabilidades**: Zero critical/high
- **Performance**: Tempo de resposta < 200ms

### Scanning de Segurança:
- **SAST**: Análise estática de código
- **Dependency Check**: Verificação de vulnerabilidades em dependências
- **Container Scanning**: Análise de imagens Docker
- **Secrets Detection**: Detecção de secrets no código

## Backup e Disaster Recovery

### Estratégia de Backup:
- **Database**: Backup diário automático
- **Code**: Git como backup principal
- **Artifacts**: Retenção de 30 dias no registry
- **Logs**: Backup semanal

### Plano de Recuperação:
- **RTO** (Recovery Time Objective): 1 hora
- **RPO** (Recovery Point Objective): 1 hora
- **Rollback**: Automático via tags de imagem Docker

## Scripts Úteis

### Deploy Manual:
```bash
# Deploy de uma versão específica
./scripts/deploy.sh --environment production --version v1.2.3

# Rollback
./scripts/rollback.sh --environment production --previous-version v1.2.2
```

### Monitoramento:
```bash
# Verificar saúde dos serviços
./scripts/health-check.sh --environment production

# Logs em tempo real
./scripts/logs.sh --service radar-webapi --environment production
```
