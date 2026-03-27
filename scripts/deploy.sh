#!/bin/bash
set -e

VERSION=$1

if [ -z "$VERSION" ]; then
    echo "Uso: ./deploy.sh <versão>"
    echo "Exemplo: ./deploy.sh 1.1.0"
    exit 1
fi

echo "=== Deploy da versão $VERSION ==="

# 1. Build e scan de segurança
echo "1. Construindo e analisando imagem..."
docker build -t sre-app:$VERSION app/
trivy image --severity CRITICAL,HIGH --exit-code 1 sre-app:$VERSION

# 2. Atualizar Chart
echo "2. Atualizando Helm Chart..."
helm upgrade sre-app helm-chart/sre-app/ \
    --set app.tag=$VERSION \
    --set app.image=sre-app

# 3. Verificar rollout
echo "3. Aguardando rollout..."
kubectl rollout status deployment/sre-api --timeout=120s

# 4. Verificar Pods
echo "4. Verificando Pods..."
kubectl get pods -l app=sre-api

# 5. Health check
echo "5. Testando saúde da aplicação..."
sleep 10
SVC_URL=$(minikube service sre-api-service --url 2>/dev/null || echo "http://localhost:80")
HEALTH=$(curl -sf "$SVC_URL/health" 2>/dev/null)

if [ $? -eq 0 ]; then
    echo "Deploy da versão $VERSION concluído com sucesso!"
    echo "$HEALTH" | python3 -m json.tool
else
    echo "Health check falhou! Executando rollback..."
    helm rollback sre-app
    echo "Rollback executado."
    exit 1
fi

