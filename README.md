# ☁️ Tarefas Automatizadas com AWS Lambda e Amazon S3

![GitHub](https://img.shields.io/badge/GitHub-100000?style=for-the-badge&logo=github&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-FF9900?style=for-the-badge&logo=amazonaws&logoColor=white)
![Lambda](https://img.shields.io/badge/AWS_Lambda-FF9900?style=for-the-badge&logo=awslambda&logoColor=white)
![S3](https://img.shields.io/badge/Amazon_S3-569A31?style=for-the-badge&logo=amazons3&logoColor=white)
![DynamoDB](https://img.shields.io/badge/Amazon_DynamoDB-4053D6?style=for-the-badge&logo=amazondynamodb&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)
![LocalStack](https://img.shields.io/badge/LocalStack-00BFFF?style=for-the-badge&logo=localstack&logoColor=white)

> **Bootcamp Santander 2025 — Formação AWS Cloud Foundations**  
> *Laboratório: Executando Tarefas Automatizadas com Lambda Function e S3*

---

## 📝 Descrição do Desafio

Este laboratório consolida conhecimentos em **tarefas automatizadas com Lambda Function e S3**. O objetivo é criar uma arquitetura serverless orientada a eventos, onde o upload de um arquivo JSON em um bucket S3 dispara automaticamente uma função Lambda que processa e armazena os dados no DynamoDB.

**Entregável:** Repositório organizado com documentação, código e scripts de infraestrutura como código.

---

## 🎯 Objetivos de Aprendizagem

- Aplicar conceitos de computação serverless em um ambiente prático
- Configurar gatilhos de eventos entre serviços AWS (S3 → Lambda)
- Implementar infraestrutura como código com AWS CloudFormation/SAM
- Documentar processos técnicos de forma clara e estruturada
- Validar fluxo completo: upload → processamento → persistência

---

## 🏛️ Arquitetura da Solução

A arquitetura segue o padrão **event-driven (orientada a eventos)**, 100% serverless:

```
┌────────────────┐      ┌──────────┐      ┌──────────────┐      ┌──────────────┐
│   Upload de    │ ──►  │  Amazon   │ ──►  │     AWS      │ ──►  │   Amazon     │
│  arquivo.json  │      │    S3     │      │   Lambda     │      │  DynamoDB    │
│                │      │  (Bucket) │      │  (Python)    │      │  (Tabela)    │
└────────────────┘      └──────────┘      └──────────────┘      └──────────────┘
     Usuário          Evento ObjectCreated    Processa JSON     Armazena registro
```

**Fluxo completo:**

1. Usuário faz upload de um arquivo `.json` no bucket S3
2. O S3 emite o evento `ObjectCreated:*`
3. O evento aciona a função Lambda automaticamente
4. A Lambda lê o JSON, valida campos obrigatórios e enriquece os dados
5. O registro processado é salvo no DynamoDB
6. Logs de execução são registrados no CloudWatch

---

## 🛠️ Tecnologias e Serviços

| Serviço | Função |
|---------|--------|
| **Amazon S3** | Armazenamento dos arquivos JSON de entrada |
| **AWS Lambda** | Processamento serverless dos eventos |
| **Amazon DynamoDB** | Persistência dos dados processados |
| **AWS CloudFormation / SAM** | Infraestrutura como Código (IaC) |
| **AWS IAM** | Segurança com privilégio mínimo |
| **Amazon CloudWatch** | Logs e observabilidade |
| **LocalStack** | Simulação local da AWS (desenvolvimento) |

---

## 🚀 Pré-requisitos

Para executar este projeto localmente:

- **Docker** (para o LocalStack)
- **Python 3.13+**
- **AWS CLI** (`pip install awscli` ou `brew install awscli`)
- **LocalStack CLI** (`pip install localstack`)
- **awslocal** (opcional: `pip install awscli-local`)

---

## 📦 Estrutura do Repositório

```
lambda-s3-automacao/
├── README.md                 # Documentação principal
├── template.yaml             # Template CloudFormation/SAM (IaC)
├── lambda_function.py        # Código da função Lambda
├── lambda-env.json           # Variáveis de ambiente da Lambda
├── notification.json         # Configuração do gatilho S3 -> Lambda
├── teste.json                # Arquivo de exemplo para testes
├── scripts/
│   ├── setup.sh              # Provisiona infraestrutura no LocalStack
│   ├── invoke.sh             # Testa a Lambda (upload real ou payload)
│   └── cleanup.sh            # Remove toda a infraestrutura
└── imagens/                  # Screenshots da execução
```

---

## 👣 Passo a Passo

### 1. Iniciar o LocalStack

```bash
localstack start -d
localstack wait -t 30
```

### 2. Provisionar a Infraestrutura

```bash
bash scripts/setup.sh
```

Este script executa automaticamente:

1. ✅ Cria a tabela **DynamoDB** (`DocumentosProcessados`)
2. ✅ Cria o bucket **S3** (`documentos-entrada`)
3. ✅ Empacota e cria a **função Lambda** (`processar-documentos`)
4. ✅ Adiciona permissão para o S3 invocar a Lambda
5. ✅ Configura o **gatilho de notificação** S3 → Lambda

### 3. Testar a Automação

**Opção A — Upload real no S3 (gatilho automático):**

```bash
bash scripts/invoke.sh --upload
```

**Opção B — Invocação direta da Lambda (payload simulado):**

```bash
bash scripts/invoke.sh
```

### 4. Verificar os Resultados

```bash
# Verificar registros no DynamoDB
aws --endpoint-url=http://localhost:4566 dynamodb scan \
  --table-name DocumentosProcessados --region us-east-1
```

### 5. Limpar o Ambiente

```bash
bash scripts/cleanup.sh
```

---

## 🤖 Código da Lambda

A função Lambda (`lambda_function.py`) implementa:

- **Leitura do evento S3**: extrai bucket, key e conteúdo do arquivo
- **Validação**: checa campos obrigatórios (`id`, `tipo`, `valor`, `data`)
- **Enriquecimento**: adiciona metadados de processamento (timestamp, origem)
- **Persistência**: salva o registro processado no DynamoDB

```python
def lambda_handler(event, context):
    records = event.get("Records", [])
    for record in records:
        bucket = record["s3"]["bucket"]["name"]
        key = record["s3"]["object"]["key"]

        # Baixa o JSON do S3
        response = s3.get_object(Bucket=bucket, Key=key)
        dados = json.loads(response["Body"].read())

        # Valida e persiste no DynamoDB
        registro = {
            "id": str(dados["id"]),
            "tipo": dados["tipo"],
            "valor": str(dados["valor"]),
            "data": dados["data"],
            "processado_em": datetime.now(timezone.utc).isoformat(),
            "status": "processado",
        }
        table.put_item(Item=registro)
```

---

## ✅ Resultados dos Testes

| Teste | Resultado |
|---|---|
| Upload de `teste.json` no bucket S3 | ✅ Evento `ObjectCreated` emitido automaticamente |
| Acionamento da função Lambda | ✅ Execução automática sem intervenção |
| Processamento dos dados JSON | ✅ Campos validados e dados enriquecidos |
| Gravação no DynamoDB | ✅ 2 registros inseridos com sucesso |
| Invocação manual (payload simulado) | ✅ Mesmo comportamento sem upload real |

---

## 💡 Insights e Aprendizados

### 🔸 Serverless muda a forma de pensar infraestrutura

Diferente de arquiteturas tradicionais com servidores dedicados, o modelo serverless elimina a preocupação com provisionamento, escalabilidade e manutenção. Você paga apenas pelo que usa.

### 🔸 Infraestrutura como Código é essencial

O template CloudFormation/SAM permite recriar todo o ambiente com um comando. Isso garante:
- **Reprodutibilidade**: mesma infra sempre
- **Versionamento**: mudanças rastreáveis no Git
- **Documentação viva**: o template documenta a arquitetura

### 🔸 Event-driven é poderoso para automação

O padrão S3 → Lambda elimina a necessidade de polling ou cron jobs. O processamento acontece em **tempo real**, segundos após o upload.

### 🔸 LocalStack viabiliza aprendizado sem custos

Simular a AWS localmente com Docker + LocalStack permite experimentar sem gastar nada e sem risco de expor recursos reais.

---

## 📚 Referências

- [AWS S3 Object Lambda — CloudFormation Template](https://docs.aws.amazon.com/AmazonS3/latest/userguide/olap-using-cfn-template.html)
- [AWS Lambda Documentation](https://docs.aws.amazon.com/lambda/)
- [Amazon DynamoDB Developer Guide](https://docs.aws.amazon.com/dynamodb/)
- [LocalStack Documentation](https://docs.localstack.cloud/)
- [AWS SAM — Serverless Application Model](https://docs.aws.amazon.com/serverless-application-model/)
- [GitHub Markdown Guide](https://docs.github.com/en/get-started/writing-on-github/getting-started-with-writing-and-formatting-on-github)

---

## 👩‍💻 Autora

**Ever Maria Tobias Ferreira**  
Instrutora Sênior de Tecnologia | AWS Cloud | IA Generativa

[![GitHub](https://img.shields.io/badge/GitHub-100000?style=for-the-badge&logo=github&logoColor=white)](https://github.com/everferreira)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-0077B5?style=for-the-badge&logo=linkedin&logoColor=white)](https://linkedin.com/in/evermaria)
[![YouTube](https://img.shields.io/badge/YouTube-FF0000?style=for-the-badge&logo=youtube&logoColor=white)](https://youtube.com/@evercodes)

---

⌨️ com 💜 por **Ever Ferreira** — DIO Bootcamp Santander 2025
