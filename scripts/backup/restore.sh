#!/bin/bash

# Sistema de Restore - Projeto Radar
# Este script restaura backups do sistema

set -euo pipefail

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[$(date '+%Y-%m-%d %H:%M:%S')] $1${NC}"
}

warn() {
    echo -e "${YELLOW}[$(date '+%Y-%m-%d %H:%M:%S')] WARNING: $1${NC}"
}

error() {
    echo -e "${RED}[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}"
    exit 1
}

info() {
    echo -e "${BLUE}[$(date '+%Y-%m-%d %H:%M:%S')] INFO: $1${NC}"
}

# Mostrar uso
show_usage() {
    cat << EOF
Uso: $0 [OPÇÕES] [TIMESTAMP]

OPÇÕES:
    -h, --help              Mostrar esta ajuda
    -l, --list              Listar backups disponíveis
    -m, --mysql            Restaurar apenas MySQL
    -d, --data             Restaurar apenas dados de webscrapping
    -g, --logs             Restaurar apenas logs
    -c, --configs          Restaurar apenas configurações
    -a, --all              Restaurar tudo (padrão)
    -f, --force            Forçar restore sem confirmação
    --backup-dir DIR       Diretório de backups (padrão: ./backups)

EXEMPLOS:
    $0 --list
    $0 20241001_143000
    $0 --mysql 20241001_143000
    $0 --force --all 20241001_143000

EOF
}

# Listar backups disponíveis
list_backups() {
    local backup_dir="${1:-./backups}"
    
    if [[ ! -d "$backup_dir" ]]; then
        error "Diretório de backup não encontrado: $backup_dir"
    fi
    
    info "Backups disponíveis em $backup_dir:"
    echo
    
    # Agrupar por timestamp
    local timestamps=$(ls "$backup_dir"/*.gz 2>/dev/null | sed 's/.*_\([0-9]*_[0-9]*\)\..*/\1/' | sort -u)
    
    if [[ -z "$timestamps" ]]; then
        warn "Nenhum backup encontrado"
        return
    fi
    
    for ts in $timestamps; do
        echo -e "${BLUE}📅 Backup: $ts${NC}"
        
        for file in "$backup_dir"/*_${ts}.*; do
            if [[ -f "$file" ]]; then
                local size=$(du -h "$file" | cut -f1)
                local name=$(basename "$file")
                local type=""
                
                case "$name" in
                    mysql_*) type="🗄️  MySQL Database" ;;
                    webscrapping_data_*) type="📊 Webscrapping Data" ;;
                    logs_*) type="📋 Application Logs" ;;
                    configs_*) type="⚙️  Configurations" ;;
                    *) type="📁 Unknown" ;;
                esac
                
                echo "  $type: $name ($size)"
            fi
        done
        echo
    done
}

# Confirmar ação destrutiva
confirm_action() {
    local message="$1"
    
    if [[ "$FORCE" == "true" ]]; then
        return 0
    fi
    
    echo -e "${YELLOW}⚠️  $message${NC}"
    read -p "Tem certeza? (y/N): " -n 1 -r
    echo
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        info "Operação cancelada"
        exit 0
    fi
}

# Restaurar MySQL
restore_mysql() {
    local timestamp="$1"
    local backup_dir="$2"
    local backup_file="$backup_dir/mysql_${timestamp}.sql.gz"
    
    if [[ ! -f "$backup_file" ]]; then
        error "Backup MySQL não encontrado: $backup_file"
    fi
    
    confirm_action "Isso irá SUBSTITUIR todos os dados do MySQL!"
    
    log "Restaurando MySQL do backup: $backup_file"
    
    # Verificar se MySQL está rodando
    if ! docker compose ps mysql | grep -q "running"; then
        error "Container MySQL não está rodando. Execute: docker compose up mysql -d"
    fi
    
    # Restaurar backup
    zcat "$backup_file" | docker compose exec -T mysql mysql \
        -u root -p${MYSQL_ROOT_PASSWORD} \
        ${MYSQL_DATABASE}
    
    log "MySQL restaurado com sucesso"
}

# Restaurar dados de webscrapping
restore_webscrapping_data() {
    local timestamp="$1"
    local backup_dir="$2"
    local backup_file="$backup_dir/webscrapping_data_${timestamp}.tar.gz"
    
    if [[ ! -f "$backup_file" ]]; then
        error "Backup de dados não encontrado: $backup_file"
    fi
    
    confirm_action "Isso irá SUBSTITUIR todos os dados de webscrapping!"
    
    log "Restaurando dados de webscrapping: $backup_file"
    
    # Parar webscrapping se estiver rodando
    if docker compose ps radar-webscrapping | grep -q "running"; then
        warn "Parando webscrapping para restore..."
        docker compose stop radar-webscrapping
    fi
    
    # Restaurar dados
    docker run --rm \
        -v radar-infra_scraping_data:/data \
        -v "$PWD/$backup_dir":/backup \
        alpine sh -c "rm -rf /data/* && tar xzf /backup/webscrapping_data_${timestamp}.tar.gz -C /data"
    
    log "Dados webscrapping restaurados com sucesso"
}

# Restaurar logs
restore_logs() {
    local timestamp="$1"
    local backup_dir="$2"
    local backup_file="$backup_dir/logs_${timestamp}.tar.gz"
    
    if [[ ! -f "$backup_file" ]]; then
        error "Backup de logs não encontrado: $backup_file"
    fi
    
    log "Restaurando logs: $backup_file"
    
    # Restaurar logs
    docker run --rm \
        -v radar-infra_scraping_logs:/logs \
        -v "$PWD/$backup_dir":/backup \
        alpine sh -c "rm -rf /logs/* && tar xzf /backup/logs_${timestamp}.tar.gz -C /logs"
    
    log "Logs restaurados com sucesso"
}

# Restaurar configurações
restore_configs() {
    local timestamp="$1"
    local backup_dir="$2"
    local backup_file="$backup_dir/configs_${timestamp}.tar.gz"
    
    if [[ ! -f "$backup_file" ]]; then
        error "Backup de configurações não encontrado: $backup_file"
    fi
    
    confirm_action "Isso irá SUBSTITUIR as configurações atuais!"
    
    log "Restaurando configurações: $backup_file"
    
    # Backup das configs atuais
    local current_backup="configs_current_$(date +%Y%m%d_%H%M%S).tar.gz"
    tar czf "$backup_dir/$current_backup" \
        docker-compose.yml \
        .env.example \
        monitoring/ \
        scripts/ \
        docs/ \
        2>/dev/null || true
    
    info "Backup das configurações atuais salvo em: $current_backup"
    
    # Restaurar configurações
    tar xzf "$backup_file"
    
    log "Configurações restauradas com sucesso"
}

# Função principal
main() {
    local timestamp=""
    local backup_dir="./backups"
    local restore_mysql=false
    local restore_data=false
    local restore_logs=false
    local restore_configs=false
    local restore_all=true
    local list_only=false
    FORCE=false
    
    # Parse argumentos
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_usage
                exit 0
                ;;
            -l|--list)
                list_only=true
                shift
                ;;
            -m|--mysql)
                restore_mysql=true
                restore_all=false
                shift
                ;;
            -d|--data)
                restore_data=true
                restore_all=false
                shift
                ;;
            -g|--logs)
                restore_logs=true
                restore_all=false
                shift
                ;;
            -c|--configs)
                restore_configs=true
                restore_all=false
                shift
                ;;
            -a|--all)
                restore_all=true
                shift
                ;;
            -f|--force)
                FORCE=true
                shift
                ;;
            --backup-dir)
                backup_dir="$2"
                shift 2
                ;;
            *)
                if [[ -z "$timestamp" ]]; then
                    timestamp="$1"
                else
                    error "Argumento inválido: $1"
                fi
                shift
                ;;
        esac
    done
    
    # Listar backups se solicitado
    if [[ "$list_only" == "true" ]]; then
        list_backups "$backup_dir"
        exit 0
    fi
    
    # Validar timestamp
    if [[ -z "$timestamp" ]]; then
        error "Timestamp é obrigatório. Use --list para ver backups disponíveis"
    fi
    
    # Validar formato do timestamp
    if [[ ! "$timestamp" =~ ^[0-9]{8}_[0-9]{6}$ ]]; then
        error "Formato de timestamp inválido. Use: YYYYMMDD_HHMMSS"
    fi
    
    # Carregar variáveis de ambiente
    if [[ -f .env ]]; then
        source .env
    fi
    
    # Executar restores
    if [[ "$restore_all" == "true" ]]; then
        restore_mysql "$timestamp" "$backup_dir"
        restore_webscrapping_data "$timestamp" "$backup_dir"
        restore_logs "$timestamp" "$backup_dir"
        restore_configs "$timestamp" "$backup_dir"
    else
        [[ "$restore_mysql" == "true" ]] && restore_mysql "$timestamp" "$backup_dir"
        [[ "$restore_data" == "true" ]] && restore_webscrapping_data "$timestamp" "$backup_dir"
        [[ "$restore_logs" == "true" ]] && restore_logs "$timestamp" "$backup_dir"
        [[ "$restore_configs" == "true" ]] && restore_configs "$timestamp" "$backup_dir"
    fi
    
    log "Restore concluído com sucesso!"
    info "Reinicie os serviços se necessário: docker compose restart"
}

# Executar se chamado diretamente
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi