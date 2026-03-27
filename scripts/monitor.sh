#!/bin/bash

echo "=========================================="
echo "  Monitor SRE Nível 2 - Status Completo"
echo "=========================================="
echo ""

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 1. Status dos Pods
echo "1. STATUS DOS PODS:"
echo "-------------------"
kubectl get pods -l app=sre-api -o wide
echo ""

# 2. HPA
echo "2. AUTO-SCALING (HPA):"
echo "----------------------"
kubectl get hpa
echo ""

# 3. Helm Release
echo "3. HELM RELEASE:"
echo "-----------------"
helm list
echo ""

# 4. CronJobs
echo "4. BACKUPS (CronJobs):"
echo "----------------------"
kubectl get cronjobs
echo ""

# 5. Health da aplicação
echo "5. SAÚDE DA APLICAÇÃO:"
echo "----------------------"
SVC_URL=$(minikube service sre-api-service --url 2>/dev/null || echo "http://localhost:80")

HEALTH=$(curl -sf "$SVC_URL/health" 2>/dev/null)
if [ $? -eq 0 ]; then
    echo -e "${GREEN}Aplicação saudável${NC}"
    echo "$HEALTH" | python3 -m json.tool
else
    echo -e "${RED}Aplicação não está respondendo${NC}"
fi

echo ""

# 6. Métricas
echo "6. MÉTRICAS:"
echo "------------"
METRICS=$(curl -sf "$SVC_URL/metrics" 2>/dev/null)
if [ $? -eq 0 ]; then
    echo "$METRICS" | python3 -m json.tool

    SUCCESS_RATE=$(echo "$METRICS" | python3 -c "import sys, json; print(json.load(sys.stdin)['success_rate_percent'])")
    if (( $(echo "$SUCCESS_RATE >= 99.0" | bc -l) )); then
        echo -e "${GREEN}Taxa de sucesso: ${SUCCESS_RATE}% (EXCELENTE)${NC}"
    elif (( $(echo "$SUCCESS_RATE >= 95.0" | bc -l) )); then
        echo -e "${YELLOW}Taxa de sucesso: ${SUCCESS_RATE}% (ATENÇÃO)${NC}"
    else
        echo -e "${RED}Taxa de sucesso: ${SUCCESS_RATE}% (CRÍTICO)${NC}"
    fi
else
    echo -e "${RED}Não foi possível obter métricas${NC}"
fi

echo ""
echo "7. EVENTOS RECENTES:"
echo "--------------------"
kubectl get events --sort-by='.lastTimestamp' --field-selector type!=Normal | tail -10 2>/dev/null || echo "Nenhum evento de alerta"

