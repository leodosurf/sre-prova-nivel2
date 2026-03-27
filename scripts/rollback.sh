#!/bin/bash
set -e

echo "=== Rollback ==="

# 1. Verificar histórico de releases
echo "1. Histórico de releases:"
helm history sre-app

# 2. Executar rollback
REVISION=${1:-""}
if [ -z "$REVISION" ]; then
    echo "2. Rollback para versão anterior..."
    helm rollback sre-app
else
    echo "2. Rollback para revisão $REVISION..."
    helm rollback sre-app $REVISION
fi

# 3. Verificar rollout
echo "3. Aguardando rollout do rollback..."
kubectl rollout status deployment/sre-api --timeout=120s

# 4. Verificar status
echo "4. Status dos Pods:"
kubectl get pods -l app=sre-api

echo "Rollback concluído!"

