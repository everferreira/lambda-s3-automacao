#!/usr/bin/env bash
# =============================================================================
# invoke.sh - Testa a função Lambda manualmente com payload simulado
# =============================================================================
# Uso: bash scripts/invoke.sh [--upload]
#   --upload: faz upload do teste.json no S3 (gatilho real)
#   Sem flag: invoca a Lambda diretamente com payload simulado
# =============================================================================

set -euo pipefail

ENDPOINT="--endpoint-url=http://localhost:4566"
REGION="--region us-east-1"

if [ "${1:-}" = "--upload" ]; then
  echo "=== Modo: Upload real no S3 ==="
  echo "Fazendo upload de teste.json para s3://documentos-entrada ..."

  aws $ENDPOINT s3 cp "$(dirname "$0")/../teste.json" s3://documentos-entrada/ $REGION

  echo "Upload concluído! A Lambda deve ser acionada automaticamente."
  echo ""
  echo "Verifique os logs com: docker logs localstack-main 2>&1 | grep -i processar"
  echo "Ou consulte o DynamoDB: aws $ENDPOINT dynamodb scan --table-name DocumentosProcessados $REGION"
else
  echo "=== Modo: Invocação direta (payload simulado) ==="

  PAYLOAD='{
    "Records": [
      {
        "s3": {
          "bucket": {"name": "documentos-entrada"},
          "object": {"key": "teste.json", "size": 500}
        }
      }
    ]
  }'

  echo "Payload: $PAYLOAD"
  echo ""

  aws $ENDPOINT lambda invoke \
    --function-name processar-documentos \
    --payload "$(echo "$PAYLOAD" | base64 -w0)" \
    --cli-binary-format raw-in-base64-out \
    output.json $REGION

  echo "Resposta salva em output.json"
  echo ""
  echo "Conteúdo do output:"
  cat output.json
  echo ""

  # Verificar DynamoDB
  echo ""
  echo "=== Registros no DynamoDB ==="
  aws $ENDPOINT dynamodb scan --table-name DocumentosProcessados $REGION
fi