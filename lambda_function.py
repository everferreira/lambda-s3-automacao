"""
Função Lambda para processamento automatizado de arquivos JSON enviados ao S3.

Trigger: evento ObjectCreated:* no bucket S3
Função: ler o JSON, validar campos obrigatórios, processar e armazenar no DynamoDB
"""

import json
import os
import uuid
from datetime import datetime, timezone

import boto3

# Configuração
DYNAMODB_TABLE = os.environ.get("DYNAMODB_TABLE", "DocumentosProcessados")
BUCKET_NAME = os.environ.get("BUCKET_NAME", "documentos-entrada")

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table(DYNAMODB_TABLE)
s3 = boto3.client("s3")


def lambda_handler(event: dict, context) -> dict:
    """
    Handler principal acionado pelo evento S3 ObjectCreated.

    Formato do evento S3 (Records):
    {
        "Records": [
            {
                "s3": {
                    "bucket": {"name": "..."},
                    "object": {"key": "...", "size": ...}
                }
            }
        ]
    }
    """
    print(f"Evento recebido: {json.dumps(event, indent=2, default=str)}")

    records = event.get("Records", [])
    resultados = []

    for record in records:
        try:
            resultado = processar_registro(record)
            resultados.append(resultado)
        except Exception as e:
            print(f"Erro ao processar registro: {str(e)}")
            resultados.append({"status": "erro", "erro": str(e)})

    return {"statusCode": 200, "body": json.dumps(resultados, default=str)}


def processar_registro(record: dict) -> dict:
    """Processa um único registro do evento S3."""
    bucket = record["s3"]["bucket"]["name"]
    key = record["s3"]["object"]["key"]

    print(f"Processando: s3://{bucket}/{key}")

    # Baixar o arquivo do S3
    response = s3.get_object(Bucket=bucket, Key=key)
    conteudo = response["Body"].read().decode("utf-8")
    dados = json.loads(conteudo)

    # Validar campos obrigatórios
    campos_obrigatorios = ["id", "tipo", "valor", "data"]
    campos_ausentes = [c for c in campos_obrigatorios if c not in dados]
    if campos_ausentes:
        raise ValueError(f"Campos obrigatórios ausentes: {campos_ausentes}")

    # Enriquecer dados com metadados de processamento
    registro = {
        "id": str(dados["id"]),
        "tipo": dados["tipo"],
        "valor": str(dados["valor"]),
        "data": dados["data"],
        "bucket_origem": bucket,
        "arquivo_origem": key,
        "processado_em": datetime.now(timezone.utc).isoformat(),
        "status": "processado",
    }

    # Opcionais
    if "descricao" in dados:
        registro["descricao"] = dados["descricao"]
    if "metadata" in dados:
        registro["metadata"] = dados["metadata"]

    # Salvar no DynamoDB
    table.put_item(Item=registro)

    print(f"Registro salvo: {registro['id']}")
    return {"status": "processado", "id": registro["id"], "tipo": registro["tipo"]}