#!/bin/bash

# Sistema de Backup Automatizado - Projeto Radar
# Este script realiza backup completo dos dados do sistema

set -euo pipefail

# Configurações
BACKUP_DIR="${BACKUP_DIR:-./backups}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RETENTION_DAYS="${RETENTION_DAYS:-7}"

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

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

# Criar diretório de backup
mkdir -p "$BACKUP_DIR"

log "Iniciando backup do sistema Radar - $TIMESTAMP"

# 1. Backup do MySQL
backup_mysql() {
    log "Fazendo backup do MySQL..."
    
    if docker compose ps mysql | grep -q "running"; then
        docker compose exec -T mysql mysqldump \
            -u root -p${MYSQL_ROOT_PASSWORD} \
            --single-transaction \
            --routines \
            --triggers \
            ${MYSQL_DATABASE} > "$BACKUP_DIR/mysql_${TIMESTAMP}.sql"
        
        gzip "$BACKUP_DIR/mysql_${TIMESTAMP}.sql"
        log "Backup MySQL concluído: mysql_${TIMESTAMP}.sql.gz"
    else
        warn "Container MySQL não está rodando, pulando backup"
    fi
}

# 2. Backup dos dados de webscrapping
backup_webscrapping_data() {
    log "Fazendo backup dos dados de webscrapping..."
    
    if docker volume ls | grep -q "radar-infra_scraping_data"; then
        docker run --rm \
            -v radar-infra_scraping_data:/data \
            -v "$PWD/$BACKUP_DIR":/backup \
            alpine tar czf "/backup/webscrapping_data_${TIMESTAMP}.tar.gz" -C /data .
        
        log "Backup dados webscrapping concluído: webscrapping_data_${TIMESTAMP}.tar.gz"
    else
        warn "Volume de dados webscrapping não encontrado"
    fi
}

# 3. Backup dos logs
backup_logs() {
    log "Fazendo backup dos logs..."
    
    if docker volume ls | grep -q "radar-infra_scraping_logs"; then
        docker run --rm \
            -v radar-infra_scraping_logs:/logs \
            -v "$PWD/$BACKUP_DIR":/backup \
            alpine tar czf "/backup/logs_${TIMESTAMP}.tar.gz" -C /logs .
        
        log "Backup logs concluído: logs_${TIMESTAMP}.tar.gz"
    else
        warn "Volume de logs não encontrado"
    fi
}

# 4. Backup das configurações
backup_configs() {
    log "Fazendo backup das configurações..."
    
    tar czf "$BACKUP_DIR/configs_${TIMESTAMP}.tar.gz" \
        docker-compose.yml \
        .env.example \
        monitoring/ \
        scripts/ \
        docs/ \
        2>/dev/null || warn "Alguns arquivos de configuração podem não existir"
    
    log "Backup configurações concluído: configs_${TIMESTAMP}.tar.gz"
}

# 5. Limpeza de backups antigos
cleanup_old_backups() {
    log "Removendo backups com mais de $RETENTION_DAYS dias..."
    
    find "$BACKUP_DIR" -name "*.gz" -mtime +$RETENTION_DAYS -delete 2>/dev/null || true
    find "$BACKUP_DIR" -name "*.sql" -mtime +$RETENTION_DAYS -delete 2>/dev/null || true
    
    log "Limpeza concluída"
}

# 6. Verificar integridade dos backups
verify_backups() {
    log "Verificando integridade dos backups..."
    
    for file in "$BACKUP_DIR"/*_${TIMESTAMP}.{sql.gz,tar.gz}; do
        if [[ -f "$file" ]]; then
            if gzip -t "$file" 2>/dev/null || tar -tzf "$file" >/dev/null 2>&1; then
                log "✓ $file: OK"
            else
                error "✗ $file: CORROMPIDO"
            fi
        fi
    done
}

# Executar backups
main() {
    # Verificar se docker compose está disponível
    if ! command -v docker &> /dev/null; then
        error "Docker não está instalado ou não está no PATH"
    fi
    
    # Carregar variáveis de ambiente se existir
    if [[ -f .env ]]; then
        source .env
    fi
    
    # Executar backups
    backup_mysql
    backup_webscrapping_data
    backup_logs
    backup_configs
    cleanup_old_backups
    verify_backups
    
    # Resumo
    total_size=$(du -sh "$BACKUP_DIR" | cut -f1)
    backup_count=$(ls -1 "$BACKUP_DIR"/*_${TIMESTAMP}.* 2>/dev/null | wc -l)
    
    log "Backup concluído com sucesso!"
    log "Total de arquivos: $backup_count"
    log "Tamanho total: $total_size"
    log "Localização: $BACKUP_DIR"
}

# Executar se chamado diretamente
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi