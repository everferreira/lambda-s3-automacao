#!/usr/bin/env bash
# =============================================================================
# setup.sh - Provisiona a infraestrutura no LocalStack
# =============================================================================
# Uso: bash scripts/setup.sh
# Pré-requisitos: Docker, LocalStack CLI, awslocal (ou aws com endpoint)
# =============================================================================

set -euo pipefail

echo "=== 1. Iniciando LocalStack ==="
localstack start -d || true
echo "Aguardando LocalStack ficar pronto..."
localstack wait -t 30

echo ""
echo "=== 2. Criando tabela DynamoDB ==="
aws --endpoint-url=http://localhost:4566 dynamodb create-table \
  --table-name DocumentosProcessados \
  --attribute-definitions \
    AttributeName=id,AttributeType=S \
    AttributeName=tipo,AttributeType=S \
  --key-schema AttributeName=id,KeyType=HASH \
  --global-secondary-indexes \
    "[{\"IndexName\": \"TipoIndex\", \"KeySchema\": [{\"AttributeName\":\"tipo\",\"KeyType\":\"HASH\"}], \
      \"Projection\": {\"ProjectionType\":\"ALL\"}}]" \
  --billing-mode PAY_PER_REQUEST \
  --region us-east-1

echo "Tabela criada com sucesso!"

echo ""
echo "=== 3. Criando bucket S3 ==="
aws --endpoint-url=http://localhost:4566 s3 mb s3://documentos-entrada --region us-east-1
echo "Bucket criado: s3://documentos-entrada"

echo ""
echo "=== 4. Empacotando e criando a função Lambda ==="
cd "$(dirname "$0")/.."

# Zipar a função
zip -r function.zip lambda_function.py teste.json

aws --endpoint-url=http://localhost:4566 lambda create-function \
  --function-name processar-documentos \
  --runtime python3.13 \
  --handler lambda_function.lambda_handler \
  --role arn:aws:iam::000000000000:role/lambda-exec-role \
  --zip-file fileb://function.zip \
  --environment "Variables={DYNAMODB_TABLE=DocumentosProcessados,BUCKET_NAME=documentos-entrada,LOG_LEVEL=INFO}" \
  --timeout 30 \
  --memory-size 128 \
  --region us-east-1

echo "Função Lambda criada com sucesso!"

echo ""
echo "=== 5. Adicionando permissão para o S3 invocar a Lambda ==="
aws --endpoint-url=http://localhost:4566 lambda add-permission \
  --function-name processar-documentos \
  --statement-id s3-invoke \
  --action lambda:InvokeFunction \
  --principal s3.amazonaws.com \
  --source-arn arn:aws:s3:::documentos-entrada \
  --region us-east-1

echo ""
echo "=== 6. Configurando gatilho de notificação S3 -> Lambda ==="
aws --endpoint-url=http://localhost:4566 s3api put-bucket-notification-configuration \
  --bucket documentos-entrada \
  --notification-configuration file://notification.json \
  --region us-east-1

echo "Gatilho configurado!"

echo ""
echo "========================================"
echo "Infraestrutura provisionada com sucesso!"
echo "Bucket: s3://documentos-entrada"
echo "Lambda: processar-documentos"
echo "DynamoDB: DocumentosProcessados"
echo "========================================"