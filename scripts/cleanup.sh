#!/usr/bin/env bash
# =============================================================================
# cleanup.sh - Remove toda a infraestrutura do LocalStack
# =============================================================================
# Uso: bash scripts/cleanup.sh
# =============================================================================

set -euo pipefail

ENDPOINT="--endpoint-url=http://localhost:4566"
REGION="--region us-east-1"

echo "=== Removendo função Lambda ==="
aws $ENDPOINT lambda delete-function --function-name processar-documentos $REGION 2>/dev/null || true

echo "=== Removendo bucket S3 (com versões) ==="
aws $ENDPOINT s3 rb s3://documentos-entrada --force $REGION 2>/dev/null || true

echo "=== Removendo tabela DynamoDB ==="
aws $ENDPOINT dynamodb delete-table --table-name DocumentosProcessados $REGION 2>/dev/null || true

echo "=== Removendo zip temporário ==="
rm -f "$(dirname "$0")/../function.zip" "$(dirname "$0")/../output.json"

echo ""
echo "=== Parando LocalStack ==="
localstack stop 2>/dev/null || true

echo ""
echo "Limpeza concluída!"