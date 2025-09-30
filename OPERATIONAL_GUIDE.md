# Guia Operacional - Sistema Radar

## 🎯 Visão Geral

Este guia contém todos os procedimentos operacionais para manter o sistema **Radar** em produção de forma escalável e confiável.

## 📋 Checklist de Deploy

### Pré-Deploy
- [ ] ✅ Código commitado e testado
- [ ] ✅ Variáveis de ambiente configuradas
- [ ] ✅ Backup realizado
- [ ] ✅ Recursos disponíveis (CPU, memória, disco)
- [ ] ✅ Health check dos serviços atuais

### Deploy
- [ ] ✅ Deploy executado com sucesso
- [ ] ✅ Todos os serviços healthy
- [ ] ✅ Testes pós-deploy passando
- [ ] ✅ Logs sem erros críticos

### Pós-Deploy
- [ ] ✅ Monitoramento ativo
- [ ] ✅ Performance verificada
- [ ] ✅ Documentação atualizada

## 🚀 Comandos Principais

### Deploy e Manutenção

```bash
# Deploy completo
./scripts/maintenance/deploy.sh --full

# Deploy rápido para desenvolvimento
./scripts/maintenance/deploy.sh --dev

# Health check completo
./scripts/maintenance/health-check.sh --full

# Limpeza do sistema
./scripts/maintenance/cleanup.sh --full

# Backup manual
./scripts/backup/backup.sh

# Restore de backup
./scripts/backup/restore.sh --list
./scripts/backup/restore.sh 20241001_143000
```

### Docker Compose

```bash
# Iniciar todos os serviços
docker compose up -d

# Iniciar com monitoramento
docker compose --profile monitoring up -d

# Iniciar com PostgreSQL (produção)
docker compose --profile production up -d

# Ver logs em tempo real
docker compose logs -f radar-webscrapping

# Reiniciar serviço específico
docker compose restart radar-webscrapping

# Rebuild e restart
docker compose up -d --build radar-webscrapping
```

### Monitoramento

```bash
# Status rápido
./scripts/maintenance/health-check.sh

# Uso de recursos
docker stats

# Logs de erro
docker compose logs radar-webscrapping | grep -i error

# Métricas do sistema
curl http://localhost:9090/metrics
```

## 📊 Dashboards e URLs

### Aplicação
- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:8080
- **WebScrapping**: http://localhost:8000
- **Swagger UI**: http://localhost:8080/swagger-ui.html

### Monitoramento
- **Prometheus**: http://localhost:9090
- **Grafana**: http://localhost:3001 (admin/admin)
- **Health Checks**: http://localhost:8080/actuator/health

### Bancos de Dados
- **MySQL**: localhost:3306
- **Redis**: localhost:6379

## 🔧 Troubleshooting

### Problemas Comuns

#### 1. WebScrapping não consegue acessar SIGAA
```bash
# Verificar conectividade
curl -I https://sigaa.ufba.br

# Ver logs detalhados
docker compose logs radar-webscrapping | tail -50

# Reiniciar com configuração debug
BROWSER_HEADLESS=false docker compose up radar-webscrapping
```

#### 2. Alto uso de memória
```bash
# Ver uso atual
docker stats

# Limpar cache e dados temporários
./scripts/maintenance/cleanup.sh --full

# Ajustar limites no docker-compose.yml
# deploy.resources.limits.memory: 1G
```

#### 3. Banco de dados lento
```bash
# Otimizar tabelas
./scripts/maintenance/cleanup.sh --full
# (com OPTIMIZE_DB=true)

# Ver queries lentas
docker compose exec mysql mysql -u root -p -e "SHOW PROCESSLIST;"

# Verificar índices
docker compose exec mysql mysql -u root -p radar_db -e "SHOW INDEX FROM courses;"
```

#### 4. Serviços não ficam healthy
```bash
# Ver detalhes do health check
docker compose ps

# Logs específicos do health check
docker inspect radar-webscrapping | grep -A 10 -B 5 Health

# Executar health check manual
docker compose exec radar-webscrapping python -c "
import requests
print(requests.get('http://localhost:8000/health').json())
"
```

## 📈 Monitoramento e Alertas

### Métricas Importantes

#### Sistema
- CPU usage < 80%
- Memory usage < 85%
- Disk usage < 90%
- Load average < 2.0

#### Aplicação
- API response time < 500ms
- Error rate < 5%
- Scraping success rate > 95%
- Queue length < 100

#### Infraestrutura
- Container restart count
- Docker volume usage
- Network connectivity
- Log error patterns

### Configurar Alertas

```bash
# Exemplo de script para alertas (cron job)
#!/bin/bash
# Executar a cada 5 minutos

if ! ./scripts/maintenance/health-check.sh --quick; then
    echo "Sistema com problemas!" | mail -s "Radar Alert" admin@exemplo.com
fi
```

## 🔄 Procedimentos de Backup

### Backup Automático (Cron)

```bash
# Editar crontab
crontab -e

# Adicionar backup diário às 2h
0 2 * * * cd /caminho/para/radar-infra && ./scripts/backup/backup.sh

# Backup semanal completo aos domingos
0 1 * * 0 cd /caminho/para/radar-infra && RETENTION_DAYS=30 ./scripts/backup/backup.sh
```

### Estratégia de Backup

- **Diário**: Banco de dados + logs
- **Semanal**: Backup completo + dados de scraping
- **Mensal**: Arquival para storage externo
- **Retenção**: 7 dias (diário), 4 semanas (semanal), 12 meses (mensal)

## 🔐 Segurança

### Checklist de Segurança

- [ ] ✅ Senhas fortes em todas as variáveis
- [ ] ✅ JWT secrets únicos e complexos
- [ ] ✅ Portas expostas apenas as necessárias
- [ ] ✅ Containers rodando como non-root
- [ ] ✅ Volumes com permissões adequadas
- [ ] ✅ Logs não expõem informações sensíveis
- [ ] ✅ HTTPS habilitado (produção)
- [ ] ✅ Firewall configurado
- [ ] ✅ Backups criptografados
- [ ] ✅ Acesso SSH restrito

### Rotação de Senhas

```bash
# Gerar nova senha JWT
openssl rand -base64 64

# Gerar nova senha MySQL
openssl rand -base64 32

# Atualizar .env e restart
docker compose restart
```

## 📱 Procedimentos de Emergência

### Sistema Fora do Ar

1. **Verificação inicial**:
   ```bash
   ./scripts/maintenance/health-check.sh --full
   docker compose ps
   ```

2. **Restart rápido**:
   ```bash
   docker compose restart
   ```

3. **Restart completo**:
   ```bash
   docker compose down
   docker compose up -d
   ```

4. **Rollback se necessário**:
   ```bash
   ./scripts/backup/restore.sh --list
   ./scripts/backup/restore.sh TIMESTAMP
   ```

### Performance Degradada

1. **Identificar gargalo**:
   ```bash
   docker stats
   ./scripts/maintenance/cleanup.sh --usage
   ```

2. **Limpeza agressiva**:
   ```bash
   ./scripts/maintenance/cleanup.sh --aggressive
   ```

3. **Escalar recursos** (se necessário):
   - Aumentar limites no docker-compose.yml
   - Adicionar mais instâncias do webscrapping

### Corrupção de Dados

1. **Parar serviços**:
   ```bash
   docker compose stop radar-webscrapping
   ```

2. **Verificar integridade**:
   ```bash
   docker compose exec mysql mysqlcheck --all-databases
   ```

3. **Restore do último backup**:
   ```bash
   ./scripts/backup/restore.sh --mysql TIMESTAMP
   ```

## 📞 Contatos e Escalação

### Níveis de Suporte

#### Nível 1 - Operação
- Restart de serviços
- Health checks básicos
- Limpeza de logs

#### Nível 2 - Desenvolvimento
- Problemas de aplicação
- Bugs no webscrapping
- Performance tuning

#### Nível 3 - Infraestrutura
- Problemas de rede
- Falhas de hardware
- Disaster recovery

### Informações de Contato

```bash
# Logs de emergência
tail -f logs/radar_webscrapping.log | grep -i "critical\|fatal\|emergency"

# Informações do sistema
uname -a
docker version
docker compose version
free -h
df -h
```

## 📚 Documentação de Referência

### Links Importantes
- [Docker Compose Reference](https://docs.docker.com/compose/)
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/)
- [MySQL Documentation](https://dev.mysql.com/doc/)

### Comandos de Diagnóstico

```bash
# Informações do container
docker inspect radar-webscrapping

# Logs estruturados
docker compose logs --timestamps radar-webscrapping | jq '.'

# Métricas em tempo real
watch -n 2 'docker stats --no-stream'

# Conectividade de rede
docker network ls
docker network inspect radar-infra_radar-network
```

---

**Sistema Radar - Guia Operacional v1.0**  
**Atualizado em:** $(date)  
**Mantenha este documento sempre atualizado!**