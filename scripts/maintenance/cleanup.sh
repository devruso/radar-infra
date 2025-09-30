#!/bin/bash

# Script de Limpeza do Sistema Radar
# Remove logs antigos, cache, imagens não utilizadas, etc.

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
}

info() {
    echo -e "${BLUE}[$(date '+%H:%M:%S')] $1${NC}"
}

# Converter bytes para formato legível
format_size() {
    local bytes=$1
    local sizes=("B" "KB" "MB" "GB" "TB")
    local i=0
    
    while [[ $bytes -gt 1024 && $i -lt 4 ]]; do
        bytes=$((bytes / 1024))
        ((i++))
    done
    
    echo "${bytes}${sizes[$i]}"
}

# Obter espaço em disco usado
get_disk_usage() {
    df -h . | awk 'NR==2 {print $3, $4, $5}'
}

# Limpar logs antigos
cleanup_logs() {
    local days_to_keep="${1:-7}"
    
    log "Limpando logs com mais de $days_to_keep dias..."
    
    # Logs do sistema
    local cleaned=0
    
    if [[ -d "logs" ]]; then
        find logs/ -name "*.log" -mtime +$days_to_keep -exec rm -f {} \; 2>/dev/null || true
        cleaned=$((cleaned + $(find logs/ -name "*.log.gz" -mtime +$days_to_keep -exec rm -f {} \; | wc -l)))
    fi
    
    # Logs do Docker
    docker system prune -f --filter "until=$((days_to_keep * 24))h" >/dev/null 2>&1 || true
    
    info "Logs antigos removidos: $cleaned arquivos"
}

# Limpar cache de browsers
cleanup_browser_cache() {
    log "Limpando cache de browsers..."
    
    local cache_size_before=0
    local cache_size_after=0
    
    # Obter tamanho antes
    if docker volume ls | grep -q "browser_cache"; then
        cache_size_before=$(docker run --rm -v radar-infra_browser_cache:/cache alpine du -sb /cache | cut -f1)
    fi
    
    # Limpar cache
    docker run --rm -v radar-infra_browser_cache:/cache alpine sh -c "rm -rf /cache/* /cache/.*" 2>/dev/null || true
    
    # Obter tamanho depois
    if docker volume ls | grep -q "browser_cache"; then
        cache_size_after=$(docker run --rm -v radar-infra_browser_cache:/cache alpine du -sb /cache | cut -f1)
    fi
    
    local saved=$((cache_size_before - cache_size_after))
    info "Cache de browser limpo: $(format_size $saved) liberados"
}

# Limpar imagens Docker não utilizadas
cleanup_docker_images() {
    log "Limpando imagens Docker não utilizadas..."
    
    # Imagens órfãs
    local dangling=$(docker images -f "dangling=true" -q | wc -l)
    docker image prune -f >/dev/null 2>&1 || true
    
    # Imagens não utilizadas (cuidado!)
    local unused=$(docker images --filter "reference=*/<none>*" -q | wc -l)
    
    info "Imagens órfãs removidas: $dangling"
    info "Imagens não marcadas encontradas: $unused (não removidas automaticamente)"
}

# Limpar volumes não utilizados
cleanup_docker_volumes() {
    log "Verificando volumes não utilizados..."
    
    local unused_volumes=$(docker volume ls -f dangling=true -q | wc -l)
    
    if [[ $unused_volumes -gt 0 ]]; then
        warn "$unused_volumes volumes órfãos encontrados"
        info "Execute manualmente se necessário: docker volume prune"
    else
        info "Nenhum volume órfão encontrado"
    fi
}

# Limpar dados temporários de webscrapping
cleanup_scraping_temp() {
    local days_to_keep="${1:-3}"
    
    log "Limpando dados temporários de webscrapping..."
    
    # Arquivos temporários no volume
    local temp_files=$(docker run --rm -v radar-infra_scraping_data:/data alpine find /data -name "*.tmp" -o -name "temp_*" -mtime +$days_to_keep | wc -l)
    
    if [[ $temp_files -gt 0 ]]; then
        docker run --rm -v radar-infra_scraping_data:/data alpine find /data -name "*.tmp" -o -name "temp_*" -mtime +$days_to_keep -delete
        info "Arquivos temporários removidos: $temp_files"
    else
        info "Nenhum arquivo temporário antigo encontrado"
    fi
}

# Otimizar banco de dados
optimize_database() {
    log "Otimizando banco de dados MySQL..."
    
    if docker compose ps mysql | grep -q "running"; then
        # Verificar tabelas que precisam de otimização
        local tables_to_optimize=$(docker compose exec -T mysql mysql -u root -p${MYSQL_ROOT_PASSWORD} -e "
            SELECT CONCAT(table_schema,'.',table_name) as table_name 
            FROM information_schema.tables 
            WHERE table_schema = '${MYSQL_DATABASE}' 
            AND engine = 'InnoDB';" --skip-column-names | wc -l)
        
        if [[ $tables_to_optimize -gt 0 ]]; then
            # Executar OPTIMIZE TABLE em tabelas InnoDB
            docker compose exec -T mysql mysql -u root -p${MYSQL_ROOT_PASSWORD} -e "
                USE ${MYSQL_DATABASE};
                SET SESSION old_alter_table = 1;
                SELECT CONCAT('OPTIMIZE TABLE ', table_name, ';') 
                FROM information_schema.tables 
                WHERE table_schema = '${MYSQL_DATABASE}' 
                AND engine = 'InnoDB';" --skip-column-names | \
            docker compose exec -T mysql mysql -u root -p${MYSQL_ROOT_PASSWORD} ${MYSQL_DATABASE}
            
            info "Otimização de $tables_to_optimize tabelas concluída"
        else
            info "Nenhuma tabela requer otimização"
        fi
    else
        warn "MySQL não está rodando, pulando otimização"
    fi
}

# Gerar relatório de limpeza
generate_report() {
    local disk_before="$1"
    local disk_after="$2"
    
    echo
    info "📊 RELATÓRIO DE LIMPEZA"
    echo "======================="
    echo "🕐 Data/Hora: $(date)"
    echo "💾 Espaço antes: $disk_before"
    echo "💾 Espaço depois: $disk_after"
    echo
    
    # Tamanhos dos volumes principais
    info "📁 Tamanhos dos volumes principais:"
    docker system df -v | grep -E "(radar-infra|VOLUME)" | head -10
    echo
    
    # Status dos serviços
    info "🐳 Status dos serviços:"
    docker compose ps
}

# Limpeza completa
full_cleanup() {
    local logs_retention="${1:-7}"
    local temp_retention="${2:-3}"
    
    info "🧹 Iniciando limpeza completa do sistema..."
    
    # Capturar uso de disco antes
    local disk_before=$(get_disk_usage)
    
    # Executar limpezas
    cleanup_logs "$logs_retention"
    cleanup_browser_cache
    cleanup_scraping_temp "$temp_retention"
    cleanup_docker_images
    cleanup_docker_volumes
    
    # Otimizar BD (se solicitado)
    if [[ "${OPTIMIZE_DB:-false}" == "true" ]]; then
        optimize_database
    fi
    
    # Capturar uso de disco depois
    local disk_after=$(get_disk_usage)
    
    # Gerar relatório
    generate_report "$disk_before" "$disk_after"
    
    log "✨ Limpeza completa concluída!"
}

# Limpeza rápida
quick_cleanup() {
    info "⚡ Limpeza rápida..."
    
    cleanup_logs "3"
    cleanup_docker_images
    
    log "✨ Limpeza rápida concluída!"
}

# Limpeza agressiva (cuidado!)
aggressive_cleanup() {
    warn "⚠️  LIMPEZA AGRESSIVA - Use com cuidado!"
    
    read -p "Tem certeza? Isso pode remover dados importantes (y/N): " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        info "Operação cancelada"
        return
    fi
    
    # Parar todos os serviços
    warn "Parando todos os serviços..."
    docker compose down
    
    # Limpeza agressiva
    cleanup_logs "1"
    cleanup_browser_cache
    cleanup_scraping_temp "1"
    
    # Remover volumes órfãos
    docker volume prune -f
    
    # Remover imagens não utilizadas
    docker image prune -a -f
    
    # Remover build cache
    docker builder prune -f
    
    # Reiniciar serviços
    warn "Reiniciando serviços..."
    docker compose up -d
    
    log "✨ Limpeza agressiva concluída!"
}

# Mostrar uso atual
show_usage() {
    info "💾 USO ATUAL DO SISTEMA"
    echo "======================"
    
    # Uso de disco geral
    echo "📁 Uso de disco:"
    get_disk_usage | awk '{print "   Usado: " $1 ", Disponível: " $2 ", Percentual: " $3}'
    echo
    
    # Uso do Docker
    echo "🐳 Uso do Docker:"
    docker system df
    echo
    
    # Volumes principais
    echo "📦 Volumes principais:"
    docker volume ls | grep radar-infra
    echo
    
    # Containers rodando
    echo "🏃 Containers rodando:"
    docker compose ps
}

# Função principal
main() {
    # Carregar variáveis de ambiente
    if [[ -f .env ]]; then
        source .env
    fi
    
    case "${1:-quick}" in
        --full|-f)
            full_cleanup "${2:-7}" "${3:-3}"
            ;;
        --quick|-q)
            quick_cleanup
            ;;
        --aggressive|-a)
            aggressive_cleanup
            ;;
        --usage|-u)
            show_usage
            ;;
        --help|-h)
            cat << EOF
Uso: $0 [OPÇÃO] [ARGUMENTOS]

OPÇÕES:
    --quick, -q              Limpeza rápida (padrão)
    --full, -f [dias] [temp] Limpeza completa 
                            dias: retenção de logs (padrão: 7)
                            temp: retenção de temp (padrão: 3)
    --aggressive, -a         Limpeza agressiva (CUIDADO!)
    --usage, -u              Mostrar uso atual
    --help, -h               Mostrar esta ajuda

VARIÁVEIS DE AMBIENTE:
    OPTIMIZE_DB=true         Otimizar banco durante limpeza completa

EXEMPLOS:
    $0                       # Limpeza rápida
    $0 --full                # Limpeza completa (7 dias logs, 3 dias temp)
    $0 --full 14 7           # Limpeza completa (14 dias logs, 7 dias temp)
    $0 --usage               # Ver uso atual
    OPTIMIZE_DB=true $0 --full  # Limpeza + otimização de BD

EOF
            ;;
        *)
            quick_cleanup
            ;;
    esac
}

# Executar
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi