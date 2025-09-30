#!/bin/bash

# Script de Health Check - Sistema Radar
# Verifica o status de todos os componentes do sistema

set -euo pipefail

# Cores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Status icons
CHECK="✅"
CROSS="❌"
WARNING="⚠️"
INFO="ℹ️"

log() {
    echo -e "${GREEN}$1${NC}"
}

error() {
    echo -e "${RED}$CROSS $1${NC}"
}

warn() {
    echo -e "${YELLOW}$WARNING $1${NC}"
}

info() {
    echo -e "${BLUE}$INFO $1${NC}"
}

success() {
    echo -e "${GREEN}$CHECK $1${NC}"
}

# Verificar status de um serviço Docker
check_service() {
    local service_name="$1"
    local expected_status="${2:-running}"
    
    if docker compose ps "$service_name" 2>/dev/null | grep -q "$expected_status"; then
        success "$service_name está $expected_status"
        return 0
    else
        error "$service_name não está $expected_status"
        return 1
    fi
}

# Verificar conectividade HTTP
check_http() {
    local name="$1"
    local url="$2"
    local expected_status="${3:-200}"
    
    if curl -s --max-time 10 -o /dev/null -w "%{http_code}" "$url" | grep -q "$expected_status"; then
        success "$name - HTTP OK ($url)"
        return 0
    else
        error "$name - HTTP FAIL ($url)"
        return 1
    fi
}

# Verificar conectividade de banco
check_database() {
    local db_name="$1"
    local service_name="$2"
    
    if docker compose exec -T "$service_name" mysqladmin ping -h localhost >/dev/null 2>&1; then
        success "$db_name - Database OK"
        return 0
    else
        error "$db_name - Database FAIL"
        return 1
    fi
}

# Verificar uso de recursos
check_resources() {
    info "Verificando uso de recursos..."
    echo
    
    # CPU e Memória por container
    docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.MemPerc}}" \
        $(docker compose ps -q 2>/dev/null) 2>/dev/null || warn "Erro ao obter estatísticas de containers"
    
    echo
    
    # Uso de disco dos volumes
    echo "📁 Uso de volumes Docker:"
    docker system df -v | grep -E "(radar-infra|VOLUME NAME)" || true
}

# Verificar logs recentes para erros
check_logs() {
    local service="$1"
    local lines="${2:-50}"
    
    info "Verificando logs recentes do $service..."
    
    local error_count=$(docker compose logs --tail="$lines" "$service" 2>/dev/null | \
        grep -i -E "(error|exception|failed|fatal)" | wc -l)
    
    if [[ $error_count -eq 0 ]]; then
        success "$service - Sem erros nos últimos $lines logs"
    elif [[ $error_count -lt 5 ]]; then
        warn "$service - $error_count erros encontrados (aceitável)"
    else
        error "$service - $error_count erros encontrados (investigar!)"
    fi
}

# Verificar conectividade externa
check_external_services() {
    info "Verificando conectividade externa..."
    
    # SIGAA UFBA
    if curl -s --max-time 10 "https://sigaa.ufba.br" >/dev/null; then
        success "SIGAA UFBA - Acessível"
    else
        error "SIGAA UFBA - Inacessível"
    fi
    
    # Docker Hub (para pulls de imagem)
    if curl -s --max-time 10 "https://registry-1.docker.io" >/dev/null; then
        success "Docker Hub - Acessível"
    else
        warn "Docker Hub - Pode afetar pulls de imagem"
    fi
}

# Verificar configurações críticas
check_configurations() {
    info "Verificando configurações críticas..."
    
    # Arquivo .env existe?
    if [[ -f .env ]]; then
        success "Arquivo .env encontrado"
        
        # Verificar variáveis críticas
        source .env
        
        [[ -n "${MYSQL_ROOT_PASSWORD:-}" ]] && success "MYSQL_ROOT_PASSWORD configurado" || error "MYSQL_ROOT_PASSWORD não configurado"
        [[ -n "${JWT_SECRET:-}" ]] && success "JWT_SECRET configurado" || error "JWT_SECRET não configurado"
        [[ -n "${RADAR_API_KEY:-}" ]] && success "RADAR_API_KEY configurado" || warn "RADAR_API_KEY não configurado"
        
    else
        error "Arquivo .env não encontrado!"
        info "Execute: cp .env.example .env"
    fi
}

# Relatório de saúde completo
health_report() {
    local total_checks=0
    local failed_checks=0
    
    echo "🏥 RADAR SYSTEM HEALTH CHECK"
    echo "=============================="
    echo "📅 $(date)"
    echo

    # 1. Verificar serviços Docker
    info "1. Verificando serviços Docker..."
    services=("mysql" "radar-webapi" "radar-webapp" "radar-webscrapping")
    
    for service in "${services[@]}"; do
        if ! check_service "$service"; then
            ((failed_checks++))
        fi
        ((total_checks++))
    done
    echo

    # 2. Verificar conectividade HTTP
    info "2. Verificando conectividade HTTP..."
    
    # Aguardar um pouco para os serviços iniciarem
    sleep 2
    
    if ! check_http "Frontend" "http://localhost:3000" "200"; then
        ((failed_checks++))
    fi
    ((total_checks++))
    
    if ! check_http "Backend API" "http://localhost:8080/actuator/health" "200"; then
        ((failed_checks++))
    fi
    ((total_checks++))
    
    if ! check_http "WebScrapping API" "http://localhost:8000/health" "200"; then
        ((failed_checks++))
    fi
    ((total_checks++))
    echo

    # 3. Verificar bancos de dados
    info "3. Verificando bancos de dados..."
    if ! check_database "MySQL" "mysql"; then
        ((failed_checks++))
    fi
    ((total_checks++))
    echo

    # 4. Verificar logs recentes
    info "4. Verificando logs recentes..."
    for service in "${services[@]}"; do
        check_logs "$service" 20
    done
    echo

    # 5. Verificar recursos
    check_resources
    echo

    # 6. Verificar conectividade externa
    check_external_services
    echo

    # 7. Verificar configurações
    check_configurations
    echo

    # Resumo final
    echo "📊 RESUMO DO HEALTH CHECK"
    echo "========================"
    
    local success_rate=$(( (total_checks - failed_checks) * 100 / total_checks ))
    
    if [[ $failed_checks -eq 0 ]]; then
        success "Todos os $total_checks checks passaram! Sistema saudável 🎉"
    elif [[ $success_rate -ge 80 ]]; then
        warn "$failed_checks de $total_checks checks falharam (${success_rate}% sucesso)"
        info "Sistema operacional com pequenos problemas"
    else
        error "$failed_checks de $total_checks checks falharam (${success_rate}% sucesso)"
        error "Sistema com problemas sérios - investigar imediatamente!"
    fi
    
    echo
    info "Para mais detalhes, execute:"
    info "  docker compose logs [serviço]"
    info "  docker compose ps"
    info "  docker stats"
}

# Quick check (versão rápida)
quick_check() {
    echo "⚡ RADAR QUICK HEALTH CHECK"
    echo "=========================="
    
    local services=("mysql" "radar-webapi" "radar-webapp" "radar-webscrapping")
    local all_ok=true
    
    for service in "${services[@]}"; do
        if check_service "$service" >/dev/null 2>&1; then
            echo -ne "${GREEN}$CHECK${NC}"
        else
            echo -ne "${RED}$CROSS${NC}"
            all_ok=false
        fi
        echo -n " $service "
    done
    
    echo
    
    if [[ "$all_ok" == "true" ]]; then
        success "Todos os serviços estão rodando!"
    else
        error "Alguns serviços estão com problema"
        info "Execute '$0 --full' para análise completa"
    fi
}

# Função principal
main() {
    case "${1:-quick}" in
        --full|-f)
            health_report
            ;;
        --quick|-q)
            quick_check
            ;;
        --help|-h)
            cat << EOF
Uso: $0 [OPÇÃO]

OPÇÕES:
    --quick, -q     Check rápido dos serviços (padrão)
    --full, -f      Relatório completo de saúde
    --help, -h      Mostrar esta ajuda

EXEMPLOS:
    $0              # Quick check
    $0 --full       # Relatório completo
    $0 --quick      # Quick check explícito

EOF
            ;;
        *)
            quick_check
            ;;
    esac
}

# Executar
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi