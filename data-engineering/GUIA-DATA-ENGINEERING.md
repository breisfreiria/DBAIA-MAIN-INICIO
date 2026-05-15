# Guia de Data Engineering — CCM Tecnologia

> Fonte: Constituição de Engenharia — https://www.notion.so/ped-ccm/Constitui-o-34c30363c1c480eebb66da48c28dcab5

---

## 1. Estrutura de Diretórios

### Regras Obrigatórias

- **Scripts ETL** seguem `etl/sources/{fonte}/{camada}/{modo}/` — nunca criar fora dessa hierarquia.
- **DAGs** seguem `dags/{categoria}/`:
  - `bronze_silver_layers/`
  - `gold_layer/`
  - `airbyte_trigger/`
  - `monitoring/`
  - `utilities/`
- **Componentes compartilhados** pertencem a `core/` — nunca duplicar utilitários de `core/configs/` ou `core/io/`.
- **Scripts avulsos** pertencem a `scripts/{categoria}/`.
- **Proibido** criar arquivos soltos na raiz.

### Padrão de Estrutura ETL por Fonte

```
etl/sources/{fonte}/
├── bronze/
│   ├── full_load/
│   │   └── {entidade}_full.py
│   └── incremental_load/
│       └── {entidade}_incremental.py
├── silver/
│   ├── full_load/
│   └── incremental_load/
└── gold/
    └── incremental_load/
        └── {entidade}_gold.py
```

---

## 2. Nomenclatura

### Regras Obrigatórias

| O que | Padrão | Exemplo |
|---|---|---|
| Arquivos e módulos | `snake_case` | `accounts_silver_processor.py` |
| Classes | `PascalCase` | `AccountsSilverProcessor` |
| Funções e métodos | `snake_case` | `process_accounts` |
| Variáveis de ambiente | `UPPER_SNAKE_CASE` + prefixo de domínio | `ZCRM_API_KEY` |
| DAG IDs | `{fonte}_incremental`, `{dominio}_gold` | `zoho_crm_incremental` |
| Task IDs | `ingest_{entidade}_bronze` | `ingest_accounts_bronze` |

**Proibido:** `utils2.py`, `novo_script.py`, `final.py`, `temp.py`, `teste.py`.

### Prefixos de Variáveis de Ambiente

| Prefixo | Domínio |
|---|---|
| `AWS_` | Credenciais S3 |
| `OCI_` | Oracle Cloud |
| `ZCRM_` | Zoho CRM |
| `ZDESK_` | Zoho Desk |
| `ZPROJECTS_` | Zoho Projects |
| `OPENMETADATA_` | Catálogo e lineage |
| `AIRBYTE_` | Ingestão Airbyte |
| `SANKHYA_` | ERP Sankhya |
| `MYSQL_` | Data Warehouse |
| `ZABBIX_` | Monitoramento |

---

## 3. Orquestração com Airflow

### Regras Obrigatórias

- Airflow é o **único scheduler autorizado** — proibido cron jobs independentes.
- Jobs Spark usam preferencialmente `SparkSubmitOperator`.
- Obrigatório: `default_args` completo, `email_on_failure`, SLA definido, task de notificação final.

### Padrão de DAG

```python
from datetime import datetime, timedelta
from airflow import DAG
from airflow.operators.spark_submit import SparkSubmitOperator
from airflow.models import Variable

default_args = {
    "owner": "data-engineering",
    "start_date": datetime(2025, 1, 1),
    "email": ["data-engineering@ccmtecnologia.com.br"],
    "email_on_failure": True,
    "email_on_retry": False,
    "retries": 3,
    "retry_delay": timedelta(minutes=5),
    "sla": timedelta(hours=2),
    "execution_timeout": timedelta(hours=1),
}

with DAG(
    dag_id="zoho_crm_incremental",
    default_args=default_args,
    schedule_interval="0 4 * * *",
    catchup=False,
    tags=["bronze", "silver", "zoho"],
) as dag:

    ingest_accounts_bronze = SparkSubmitOperator(
        task_id="ingest_accounts_bronze",
        application="etl/sources/zoho/bronze/incremental_load/accounts_crm_api.py",
        conf=Variable.get("spark_conf_delta", deserialize_json=True),
    )
```

### Estrutura de Dependências Entre Camadas

```
Bronze (paralelo por entidade)
→ validação Bronze
→ Silver (paralelo por entidade)
→ validação Silver
→ notificação
```

---

## 4. Processamento com Spark

### Regras Obrigatórias

- SparkSession via `core.configs.spark.spark_session` — **nunca** `SparkSession.builder` direto.
- Formato obrigatório: **Delta**.
- Proibido `mode("append")` sem controle. Use MERGE ou overwrite de partição.
- Paths via `DataLakePathBuilder`. Provider via `DATALAKE_PROVIDER` — nunca fixar no código.

### Padrão de Script ETL

```python
import logging
from pyspark.sql import functions as F
from core.configs.spark.spark_session import get_spark_session
from core.io.path_builders.datalake_path_builder import DataLakePathBuilder
from core.configs.storage import StorageSettings

logger = logging.getLogger(__name__)

class AccountsSilverProcessor:
    def __init__(self):
        self.spark = get_spark_session("accounts_silver_processor")
        self.storage = StorageSettings()
        self.path_builder = DataLakePathBuilder(self.storage)
```

### Estratégia de Escrita por Cenário

| Cenário | Estratégia |
|---|---|
| Incremental com chave | MERGE |
| Full refresh partição | overwrite + replaceWhere |
| Reprocessamento total | overwrite + overwriteSchema |
| Eventos sem chave | append controlado |

---

## 5. Camadas de Dados

### Regras Absolutas

- **Bronze:** captura fiel da fonte, sem regra de negócio, preserva histórico.
- **Silver:** deduplicação técnica, normalização schema, tipagem.
- **Gold:** regras de negócio, agregações, contratos de consumo.

**Proibido:**
- Consumir Bronze em BI
- Escrever Gold sem Silver
- Misturar responsabilidades entre camadas

### Padrão de Path

```
{camada}/{dominio}/{entidade}/year={YYYY}/month={MM}/day={DD}
```

Exemplos:
```
bronze/zoho/accounts_crm_api/year=2025/month=1/day=1
silver/zoho/accounts_crm_api/year=2025/month=1/day=1
gold/suporte/sla_tickets/year=2025/month=1/day=1
gold/churn/crm_churn/v2/year=2025/month=1/day=1
```

---

## 6. Segurança e Credenciais

### Regras Obrigatórias

- **Nunca:** hardcode credenciais, logar tokens, usar privileged containers.
- **Sempre:** `.env.example`, env_vars no SparkSubmitOperator, Instance Principal (OCI Kubernetes).

### Exemplo `.env.example`

```bash
DATALAKE_PROVIDER=s3

AWS_ACCESS_KEY_ID=your_access_key
AWS_SECRET_ACCESS_KEY=your_secret_key

OCI_USER_OCID=example
OCI_TENANCY_OCID=example

MYSQL_HOST=example
MYSQL_USER=example
MYSQL_PASSWORD=example

OPENMETADATA_URL=http://openmetadata:8585
OPENMETADATA_ENABLED=false
```

---

## 7. Catálogo e Lineage (OpenMetadata)

### Regras Obrigatórias

Todo dataset Gold deve ter: owner definido, descrição, schema e lineage mapeável.

Formato FQN obrigatório:
```
{servico}.{database}.{schema}.{tabela}
```
Exemplo: `datalake_s3.gold.suporte.sla_tickets`

### Configuração OpenLineage Spark

```python
spark_conf = {
    "spark.extraListeners": "io.openlineage.spark.agent.OpenLineageSparkListener",
    "spark.openlineage.transport.type": "http",
}
```

---

## 8. Qualidade de Dados

### Regras Obrigatórias

Antes de promover Bronze → Silver:
- ✔ Validar volume mínimo
- ✔ Validar chaves críticas
- ✔ Registrar contagem

Datasets críticos:
- ✔ SLA definido
- ✔ Monitoramento de frescor

---

## 9. Agentes de IA

### Regras Absolutas

- ✅ Consomem apenas **Gold**
- ✅ Registram dependência no catálogo
- ✅ Outputs versionados como datasets oficiais
- ❌ Nunca ler Bronze
- ❌ Nunca transformar dados crus
- ❌ Nunca expor secrets

### Path de Output de Agente

```
gold/{dominio}/{entidade}_agent_output/v{n}/dt_particao={YYYYMMDD}
```
Exemplo: `gold/churn/churn_score_agent_output/v1/dt_particao=20250401`

---

## 10. Logging e Observabilidade

### Regras Obrigatórias

```python
logger = logging.getLogger(__name__)
```

Registrar: início da execução, fim da execução, paths, contagem de registros, estratégia usada.

**Nunca:**
```python
except: pass
```

**Sempre:**
```python
raise
```

---

## Checklist de Validação Completo

### Estrutura e Nomenclatura
- [ ] Scripts ETL seguem padrão `etl/sources/{fonte}/{camada}/{modo}/`
- [ ] DAGs em categoria válida
- [ ] `snake_case` correto em arquivos e módulos
- [ ] Classes em `PascalCase`
- [ ] Variáveis de ambiente em `UPPER_SNAKE_CASE` com prefixo de domínio
- [ ] DAG ID no formato correto
- [ ] Task IDs no formato correto

### Orquestração Airflow
- [ ] `default_args` completo
- [ ] `SparkSubmitOperator` usado
- [ ] Bronze antes Silver, Silver antes Gold
- [ ] `email_on_failure` ativo
- [ ] `catchup=False`

### Spark
- [ ] SparkSession via `core.configs`
- [ ] Paths via `DataLakePathBuilder`
- [ ] Formato Delta
- [ ] Provider via variável de ambiente
- [ ] Script idempotente

### Escrita
- [ ] Estratégia declarada
- [ ] MERGE quando necessário
- [ ] Append controlado quando aplicável

### Camadas
- [ ] Bronze sem regra de negócio
- [ ] Silver técnico
- [ ] Gold semântico
- [ ] Consumidores não usam Bronze diretamente

### Segurança
- [ ] Sem credenciais hardcoded
- [ ] `.env.example` atualizado
- [ ] Secrets via `env_vars`

### Lineage
- [ ] Dataset registrado no OpenMetadata
- [ ] Owner definido
- [ ] FQN correto
- [ ] Lineage mapeável

### Logging
- [ ] Logger configurado com `getLogger(__name__)`
- [ ] Logs de execução completos
- [ ] Exceções relançadas com `raise`
