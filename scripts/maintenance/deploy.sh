#!/bin/bash

# Script de Deploy Automatizado - Projeto Radar
# Automatiza o processo de deploy com verificações de segurança

set -euo pipefail

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[$(date '+%H:%M:%S')] $1${NC}"
}

warn() {
    echo -e "${YELLOW}[$(date '+%H:%M:%S')] $1${NC}"
}

error() {
    echo -e "${RED}[$(date '+%H:%M:%S')] $1${NC}"
    exit 1
}

info() {
    echo -e "${BLUE}[$(date '+%H:%M:%S')] $1${NC}"
}

# Verificar pré-requisitos
check_prerequisites() {
    log "Verificando pré-requisitos..."
    
    # Docker
    if ! command -v docker &> /dev/null; then
        error "Docker não está instalado"
    fi
    
    # Docker Compose
    if ! docker compose version &> /dev/null; then
        error "Docker Compose não está disponível"
    fi
    
    # Git
    if ! command -v git &> /dev/null; then
        error "Git não está instalado"
    fi
    
    # Arquivo .env
    if [[ ! -f .env ]]; then
        error "Arquivo .env não encontrado. Execute: cp .env.example .env"
    fi
    
    info "Pré-requisitos OK"
}

# Fazer backup antes do deploy
pre_deploy_backup() {
    log "Criando backup pré-deploy..."
    
    if [[ -f scripts/backup/backup.sh ]]; then
        chmod +x scripts/backup/backup.sh
        ./scripts/backup/backup.sh
        info "Backup pré-deploy concluído"
    else
        warn "Script de backup não encontrado, pulando..."
    fi
}

# Verificar se há mudanças não commitadas
check_git_status() {
    log "Verificando status do Git..."
    
    if [[ -n "$(git status --porcelain)" ]]; then
        warn "Há mudanças não commitadas:"
        git status --short
        echo
        
        read -p "Continuar mesmo assim? (y/N): " -n 1 -r
        echo
        
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            error "Deploy cancelado. Commit as mudanças primeiro."
        fi
    fi
    
    info "Status do Git OK"
}

# Atualizar código
update_code() {
    local branch="${1:-main}"
    
    log "Atualizando código da branch $branch..."
    
    # Fetch latest changes
    git fetch origin
    
    # Checkout para a branch
    git checkout "$branch"
    
    # Pull latest changes
    git pull origin "$branch"
    
    info "Código atualizado"
}

# Build das imagens
build_images() {
    log "Fazendo build das imagens Docker..."
    
    # Build com cache
    docker compose build --parallel
    
    info "Build das imagens concluído"
}

# Deploy dos serviços
deploy_services() {
    local strategy="${1:-rolling}"
    
    log "Executando deploy com estratégia: $strategy"
    
    case "$strategy" in
        "rolling")
            deploy_rolling
            ;;
        "blue-green")
            deploy_blue_green
            ;;
        "recreate")
            deploy_recreate
            ;;
        *)
            error "Estratégia de deploy inválida: $strategy"
            ;;
    esac
}

# Deploy rolling (padrão)
deploy_rolling() {
    log "Deploy rolling..."
    
    # Atualizar serviços um por um
    local services=("mysql" "redis" "radar-webapi" "radar-webscrapping" "radar-webapp")
    
    for service in "${services[@]}"; do
        if docker compose ps "$service" | grep -q "running"; then
            log "Atualizando $service..."
            docker compose up -d --no-deps "$service"
            
            # Aguardar ficar saudável
            wait_for_health "$service"
        else
            info "$service não estava rodando, iniciando..."
            docker compose up -d --no-deps "$service"
        fi
    done
}

# Deploy recreate (para desenvolvimento)
deploy_recreate() {
    log "Deploy recreate..."
    
    # Parar todos
    docker compose down
    
    # Subir todos
    docker compose up -d
    
    # Aguardar todos ficarem saudáveis
    wait_for_all_healthy
}

# Deploy blue-green (futuro)
deploy_blue_green() {
    warn "Deploy blue-green não implementado ainda"
    info "Usando deploy rolling como fallback"
    deploy_rolling
}

# Aguardar serviço ficar saudável
wait_for_health() {
    local service="$1"
    local max_attempts=30
    local attempt=1
    
    log "Aguardando $service ficar saudável..."
    
    while [[ $attempt -le $max_attempts ]]; do
        if docker compose ps "$service" | grep -q "healthy\|running"; then
            info "$service está saudável"
            return 0
        fi
        
        echo -n "."
        sleep 2
        ((attempt++))
    done
    
    error "$service não ficou saudável após $max_attempts tentativas"
}

# Aguardar todos os serviços
wait_for_all_healthy() {
    log "Aguardando todos os serviços ficarem saudáveis..."
    
    local services=("mysql" "radar-webapi" "radar-webscrapping" "radar-webapp")
    
    for service in "${services[@]}"; do
        wait_for_health "$service"
    done
    
    info "Todos os serviços estão saudáveis"
}

# Executar testes pós-deploy
post_deploy_tests() {
    log "Executando testes pós-deploy..."
    
    # Health check básico
    if [[ -f scripts/maintenance/health-check.sh ]]; then
        chmod +x scripts/maintenance/health-check.sh
        ./scripts/maintenance/health-check.sh --quick
    fi
    
    # Testes de conectividade
    local endpoints=(
        "http://localhost:3000"
        "http://localhost:8080/actuator/health"
        "http://localhost:8000/health"
    )
    
    for endpoint in "${endpoints[@]}"; do
        if curl -s --max-time 10 "$endpoint" >/dev/null; then
            info "✅ $endpoint - OK"
        else
            warn "❌ $endpoint - FAIL"
        fi
    done
    
    info "Testes pós-deploy concluídos"
}

# Rollback em caso de falha
rollback_deploy() {
    local backup_timestamp="$1"
    
    error "Deploy falhou, executando rollback..."
    
    if [[ -n "$backup_timestamp" && -f scripts/backup/restore.sh ]]; then
        chmod +x scripts/backup/restore.sh
        ./scripts/backup/restore.sh --force "$backup_timestamp"
    else
        warn "Rollback automático não disponível"
        info "Execute manualmente: docker compose down && docker compose up -d"
    fi
}

# Deploy completo
full_deploy() {
    local branch="${1:-main}"
    local strategy="${2:-rolling}"
    local backup_timestamp=""
    
    info "🚀 INICIANDO DEPLOY COMPLETO"
    echo "============================"
    echo "📅 Data: $(date)"
    echo "🌿 Branch: $branch"
    echo "📋 Estratégia: $strategy"
    echo
    
    # Capturar timestamp para rollback
    backup_timestamp=$(date +%Y%m%d_%H%M%S)
    
    # Executar etapas
    check_prerequisites
    check_git_status
    pre_deploy_backup
    update_code "$branch"
    build_images
    deploy_services "$strategy"
    post_deploy_tests
    
    log "✅ Deploy concluído com sucesso!"
    info "🔍 Para monitorar: docker compose logs -f"
    info "🏥 Para health check: ./scripts/maintenance/health-check.sh"
}

# Deploy rápido (sem testes extensivos)
quick_deploy() {
    local branch="${1:-main}"
    
    info "⚡ DEPLOY RÁPIDO"
    echo "==============="
    
    check_prerequisites
    update_code "$branch"
    docker compose up -d --build
    
    log "✅ Deploy rápido concluído!"
}

# Deploy de desenvolvimento
dev_deploy() {
    info "🔧 DEPLOY DE DESENVOLVIMENTO"
    echo "============================"
    
    # Sem verificações rigorosas
    docker compose down
    docker compose up -d --build
    
    log "✅ Deploy de desenvolvimento concluído!"
}

# Mostrar status atual
show_status() {
    info "📊 STATUS ATUAL DO DEPLOY"
    echo "========================="
    
    echo "🐳 Containers:"
    docker compose ps
    echo
    
    echo "🌐 Endpoints:"
    echo "  Frontend:     http://localhost:3000"
    echo "  Backend API:  http://localhost:8080"
    echo "  WebScrapping: http://localhost:8000"
    echo "  Prometheus:   http://localhost:9090 (se monitoramento ativo)"
    echo "  Grafana:      http://localhost:3001 (se monitoramento ativo)"
    echo
    
    echo "📋 Logs recentes:"
    docker compose logs --tail=5 --timestamps
}

# Função principal
main() {
    case "${1:-help}" in
        --full|-f)
            full_deploy "${2:-main}" "${3:-rolling}"
            ;;
        --quick|-q)
            quick_deploy "${2:-main}"
            ;;
        --dev|-d)
            dev_deploy
            ;;
        --status|-s)
            show_status
            ;;
        --rollback|-r)
            if [[ -n "${2:-}" ]]; then
                rollback_deploy "$2"
            else
                error "Timestamp do backup é necessário para rollback"
            fi
            ;;
        --help|-h)
            cat << EOF
Uso: $0 [OPÇÃO] [ARGUMENTOS]

OPÇÕES:
    --full, -f [branch] [strategy]  Deploy completo com testes
                                   branch: branch git (padrão: main)
                                   strategy: rolling|recreate (padrão: rolling)
    
    --quick, -q [branch]           Deploy rápido sem testes extensivos
                                   branch: branch git (padrão: main)
    
    --dev, -d                      Deploy de desenvolvimento (recreate)
    
    --status, -s                   Mostrar status atual
    
    --rollback, -r [timestamp]     Rollback para backup específico
    
    --help, -h                     Mostrar esta ajuda

EXEMPLOS:
    $0 --full                      # Deploy completo da main
    $0 --full develop              # Deploy completo da develop
    $0 --quick                     # Deploy rápido
    $0 --dev                       # Deploy para desenvolvimento
    $0 --status                    # Ver status
    $0 --rollback 20241001_143000  # Rollback

ESTRATÉGIAS DE DEPLOY:
    rolling    - Atualiza serviços um por um (padrão)
    recreate   - Para todos e recria (mais rápido)

EOF
            ;;
        *)
            error "Opção inválida: $1. Use --help para ver opções disponíveis"
            ;;
    esac
}

# Executar
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi