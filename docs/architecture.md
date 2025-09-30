# Arquitetura - Projeto Radar

## Visão Geral da Arquitetura

O **Radar** segue uma arquitetura de microserviços com separação clara de responsabilidades, onde cada componente tem uma função específica no processo de recomendação acadêmica.

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│  radar-webapp   │───▶│  radar-webapi   │───▶│     MySQL       │
│   (Frontend)    │    │   (Backend)     │    │   (Database)    │
│                 │    │                 │    │                 │
│ React + Vite    │    │ Spring Boot 3   │    │   MySQL 8.0     │
│ TypeScript      │    │ Java 21         │    │                 │
│ TailwindCSS     │    │ Spring Data JPA │    │                 │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                                 ▲
                                 │
                       ┌─────────────────┐
                       │radar-webscraping│
                       │   (Scrapers)    │
                       │                 │
                       │ Python 3        │
                       │ FastAPI         │
                       │ Playwright      │
                       └─────────────────┘
```

## Componentes da Arquitetura

### 1. Frontend (radar-webapp)

**Responsabilidades:**
- Interface de usuário para interação com estudantes
- Coleta de dados do usuário (disciplinas cursadas, restrições)
- Visualização de recomendações de grade curricular
- Autenticação e autorização via JWT

**Tecnologias:**
- **React 18**: Framework principal para criação da UI
- **Vite**: Build tool e dev server para desenvolvimento rápido
- **TypeScript**: Tipagem estática para maior robustez do código
- **TailwindCSS**: Framework CSS utilitário para estilização
- **React Query/SWR**: Cache e sincronização de estado do servidor
- **React Router**: Roteamento client-side

**Estrutura do projeto:**
```
src/
├── components/          # Componentes reutilizáveis
│   ├── ui/             # Componentes básicos (Button, Input, etc.)
│   ├── forms/          # Formulários específicos
│   └── charts/         # Gráficos e visualizações
├── pages/              # Páginas da aplicação
│   ├── Dashboard/      # Página principal
│   ├── Recommendations/ # Visualização de recomendações
│   └── Profile/        # Perfil do usuário
├── hooks/              # Custom hooks do React
├── services/           # Clientes para comunicação com APIs
│   └── api.ts          # Configuração e endpoints da API
├── types/              # Definições de tipos TypeScript
├── utils/              # Funções utilitárias
└── App.tsx             # Componente raiz
```

### 2. Backend (radar-webapi)

**Responsabilidades:**
- API REST para comunicação com frontend e scrapers
- Implementação das regras de negócio
- Gerenciamento de autenticação e autorização
- Algoritmos de recomendação de disciplinas
- Persistência de dados no MySQL

**Arquitetura:** Clean Architecture com separação em camadas

**Tecnologias:**
- **Spring Boot 3**: Framework principal
- **Java 21**: Linguagem com features modernas
- **Spring Data JPA**: ORM para acesso ao banco
- **Spring Security**: Autenticação e autorização
- **JWT**: Tokens para autenticação stateless
- **Spring Validation**: Validação de dados
- **Swagger/OpenAPI**: Documentação da API

**Estrutura do projeto:**
```
src/main/java/com/radar/
├── controller/          # Camada de apresentação (REST endpoints)
│   ├── AuthController.java
│   ├── CourseController.java
│   ├── DisciplineController.java
│   └── RecommendationController.java
├── service/            # Camada de regras de negócio
│   ├── AuthService.java
│   ├── RecommendationService.java
│   └── UserHistoryService.java
├── repository/         # Camada de acesso a dados
│   ├── CourseRepository.java
│   ├── DisciplineRepository.java
│   └── UserHistoryRepository.java
├── model/              # Entidades JPA
│   ├── Course.java
│   ├── Discipline.java
│   ├── ClassSection.java
│   └── UserHistory.java
├── dto/                # Data Transfer Objects
│   ├── request/        # DTOs para requisições
│   └── response/       # DTOs para respostas
├── config/             # Configurações do Spring
│   ├── SecurityConfig.java
│   └── DatabaseConfig.java
└── RadarApplication.java # Classe principal
```

**Principais Entidades:**

- **Course**: Representa um curso universitário
- **Discipline**: Disciplina do curso com pré-requisitos
- **ClassSection**: Turma específica com horários e professor
- **UserHistory**: Histórico acadêmico do estudante
- **Recommendation**: Recomendação gerada para o usuário

### 3. Scrapers (radar-webscrapping)

**Responsabilidades:**
- Coleta automatizada de dados do portal acadêmico
- Extração de informações de PDFs (ementas, matrizes)
- Envio de dados coletados para o backend via API
- Orquestração de diferentes tipos de scraping

**Tecnologias:**
- **Python 3.11+**: Linguagem principal
- **FastAPI**: Framework para criar API de orquestração
- **Playwright**: Automação de browser para páginas dinâmicas
- **BeautifulSoup4**: Parse de HTML estático
- **pdfplumber + PyMuPDF**: Extração de dados de PDFs
- **Requests**: Cliente HTTP para comunicação com backend

**Estrutura do projeto:**
```
src/
├── scrapers/           # Scripts de scraping especializados
│   ├── course_scraper.py      # Coleta dados de cursos
│   ├── syllabus_scraper.py    # Extrai ementas de PDFs
│   ├── schedule_scraper.py    # Coleta horários de turmas
│   └── base_scraper.py        # Classe base para scrapers
├── services/           # Serviços de comunicação
│   ├── api_client.py          # Cliente para radar-webapi
│   └── pdf_processor.py       # Processamento de PDFs
├── models/             # Modelos de dados
│   └── scraped_data.py        # Estruturas de dados coletados
├── utils/              # Utilitários
│   ├── browser_manager.py     # Gerenciamento do Playwright
│   └── data_validator.py      # Validação de dados coletados
└── main.py             # Orquestrador principal
```

### 4. Banco de Dados (MySQL)

**Estrutura principal das tabelas:**

```sql
-- Cursos universitários
CREATE TABLE courses (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    code VARCHAR(50) UNIQUE NOT NULL,
    department VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Disciplinas
CREATE TABLE disciplines (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    code VARCHAR(50) UNIQUE NOT NULL,
    credits INT NOT NULL,
    course_id BIGINT,
    syllabus TEXT,
    FOREIGN KEY (course_id) REFERENCES courses(id)
);

-- Pré-requisitos entre disciplinas
CREATE TABLE prerequisites (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    discipline_id BIGINT,
    prerequisite_id BIGINT,
    FOREIGN KEY (discipline_id) REFERENCES disciplines(id),
    FOREIGN KEY (prerequisite_id) REFERENCES disciplines(id)
);

-- Turmas/Seções de disciplinas
CREATE TABLE class_sections (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    discipline_id BIGINT,
    section_code VARCHAR(50) NOT NULL,
    professor VARCHAR(255),
    schedule JSON, -- Horários em formato JSON
    max_students INT,
    semester VARCHAR(20),
    FOREIGN KEY (discipline_id) REFERENCES disciplines(id)
);

-- Histórico acadêmico dos usuários
CREATE TABLE user_histories (
    id BIGINT PRIMARY KEY AUTO_INCREMENT,
    user_id VARCHAR(255) NOT NULL,
    discipline_id BIGINT,
    grade DECIMAL(4,2),
    semester VARCHAR(20),
    status ENUM('APPROVED', 'FAILED', 'IN_PROGRESS'),
    FOREIGN KEY (discipline_id) REFERENCES disciplines(id)
);
```

## Fluxo de Dados

### 1. Fluxo de Coleta de Dados (Webscraping → Backend)
```
Portal Acadêmico → Scrapers (Python) → API REST → Backend (Java) → MySQL
```

### 2. Fluxo de Recomendação (Frontend → Backend → Frontend)
```
Usuário → Frontend (React) → API REST → Backend (Java) → Algoritmo → MySQL → Response → Frontend
```

### 3. Fluxo de Autenticação
```
Login → Frontend → Backend (JWT) → Validação → Token → Frontend (Storage) → Headers das próximas requisições
```

## Algoritmo de Recomendação

O sistema implementa múltiplas estratégias de recomendação:

1. **Análise de Pré-requisitos**: Verifica quais disciplinas o aluno pode cursar
2. **Restrições Pessoais**: Considera tempo disponível, preferências de horário
3. **Carga Horária Otimizada**: Usa regressão linear para sugerir carga ideal
4. **Níveis de Dificuldade**: Gera grades Fácil, Moderada e Desafiadora

## Padrões e Boas Práticas

### Backend (Spring Boot):
- **Clean Architecture**: Separação clara entre camadas
- **DTOs**: Objetos específicos para transferência de dados
- **Repository Pattern**: Abstração do acesso a dados
- **Service Layer**: Concentração das regras de negócio
- **Exception Handling**: Tratamento centralizado de erros
- **Validation**: Validação automática com Bean Validation

### Frontend (React):
- **Component-Based Architecture**: Componentes reutilizáveis
- **Custom Hooks**: Lógica compartilhada entre componentes
- **Type Safety**: TypeScript para prevenir erros
- **State Management**: Context API ou Zustand para estado global
- **Error Boundaries**: Tratamento de erros em nível de componente

### Scrapers (Python):
- **Single Responsibility**: Cada scraper tem uma função específica
- **Error Handling**: Tratamento robusto de falhas de scraping
- **Rate Limiting**: Controle de frequência de requisições
- **Data Validation**: Validação antes de enviar para o backend

## Segurança

- **JWT Tokens**: Autenticação stateless
- **HTTPS**: Comunicação criptografada em produção
- **CORS**: Configuração adequada para cross-origin requests
- **Input Validation**: Validação rigorosa de todos os inputs
- **SQL Injection Prevention**: Uso de prepared statements
- **Rate Limiting**: Proteção contra ataques de força bruta

## Monitoramento e Logs

- **Application Logs**: Logs estruturados em JSON
- **Health Checks**: Endpoints para verificação de saúde
- **Metrics**: Métricas de performance e utilização
- **Error Tracking**: Rastreamento centralizado de erros
