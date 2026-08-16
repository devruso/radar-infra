# RADAR — execução local

Este repositório não mantém mais uma stack paralela. Ele apenas agrega os arquivos Docker
canônicos de `radar-webapi1` e `radar-webscrapping`, que devem estar em pastas irmãs:

```text
programming/
├── radar-infra/
├── radar-webapi1/
├── radar-webapp/
└── radar-webscrapping/
```

A arquitetura local deliberadamente pequena é:

```text
Ementas (somente leitura) ── catálogo/contextos ──┐
                                                  v
SIGAA público ── job ofertas-sync ──> API RADAR ──> PostgreSQL
                                      ^
                                      └── frontend Next.js/Vercel
```

Não há MySQL, Redis, Selenium, banco próprio do coletor, Prometheus ou Kubernetes no caminho
crítico. Esses artefatos antigos permanecem apenas como histórico e não definem a operação
atual.

## Subir a API local

```bash
cp .env.example .env
docker compose up -d postgres api
docker compose ps
```

A API fica em `http://localhost:9090`, com documentação em
`http://localhost:9090/swagger-ui.html`. O volume PostgreSQL pertence ao Compose da API e
preserva catálogo, usuários, ofertas e simulações entre rebuilds.

As credenciais de Ementas são usadas apenas em memória para consultas HTTP. O RADAR nunca
escreve no banco, nos arquivos ou nos repositórios de Ementas. Fontes local e publicada são
mescladas por código de componente; uma fonte parcial não apaga dados já conhecidos.

## Sincronizar ofertas do SIGAA

Depois que a API estiver saudável:

```bash
docker compose run --rm ofertas-sync
```

O job consulta as páginas públicas do período configurado e importa um snapshot idempotente.
Componentes ainda ausentes no Ementas ficam visíveis como descobertas do SIGAA, mas não entram
em recomendações sem contexto curricular ou equivalência explícita. Ofertas removidas do
snapshot são desativadas, não apagadas.

## Frontend

O frontend não precisa de container para o fluxo atual:

```bash
cd ../radar-webapp
npm install
NEXT_PUBLIC_API_URL=http://localhost:9090/api npm run dev
```

Na Vercel, configure `NEXT_PUBLIC_API_URL` com a URL HTTPS da API e inclua o domínio do
frontend em `RADAR_ALLOWED_ORIGINS` no Dokku.

## Fonte de verdade

- Banco/API/Docker: `radar-webapi1`
- Coleta de ofertas/Docker: `radar-webscrapping`
- Interface: `radar-webapp`
- Este repositório: atalho de orquestração local e documentação de integração

A legenda oficial do SIGAA (prioridades I-V, semestre acadêmico e CR como desempate entre
estudantes) é a fonte de verdade da recomendação e está implementada/documentada na API.
