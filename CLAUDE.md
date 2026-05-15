# Constituição de P&D — Contexto para Agentes de IA

> Este documento define as regras absolutas de P&D desta organização. **Você deve seguir todas as instruções abaixo sem exceção durante todo o projeto.** Não sugira alternativas fora dessas convenções. Não adicione dependências fora das listas autorizadas sem avisar explicitamente.

---

## FRONTEND (React / TypeScript)

### Stack e quando usar

|Situação|Stack|
|---|---|
|Site público com SEO|Next.js ou TanStack Start|
|App interno com múltiplas telas|Vite + TanStack Router|
|Ferramenta simples, página única|Vite|
|React via CDN sem bundler|**Nunca**|

* Projeto novo: use [shadcn/ui create](https://ui.shadcn.com/create) para gerar o setup inicial.

### Princípios obrigatórios

*  **TypeScript sempre** — não é opcional, não existe exceção.
*  **Sem Axios** — use `fetch` nativo com a arquitetura de HTTP Client descrita abaixo.
* Separe responsabilidades: UI renderiza, hooks gerenciam comportamento, services falam com a API, utils são funções puras.
* Sem lógica de negócio na UI — cálculos e regras ficam nos hooks/services.
* Componentes pequenos: uma responsabilidade por componente, quebrar quando passar de \~80–100 linhas.
* Clareza > esperteza: código simples e legível é melhor que código inteligente.
* Consistência: um padrão ruim aplicado de forma consistente é melhor que vários padrões misturados.

### TypeScript

* Type props de componentes com `interface`.
* Use `type` para unions e aliases: `type Status = 'open' | 'closed'`.
*  **Nunca use `any`** — prefira `unknown` ou um tipo específico.
* Com Zod, infira os tipos do schema: `type FormData = z.infer<typeof schema>`.

### Componentes React

*  **Prop drilling** é problemático — use Zustand (estado global) ou Compound Components.
*  **Compound Components** é o padrão preferido para composição: `<Card.Header>`, `<Card.Content>`.
* Em formulários, use sempre componentes controlados (React Hook Form).

```
// RUIM — prop drilling
<Card title="X" subtitle="Y" content={<Chart />} footer="Z" />

// BOM — composição
<Card>
  <Card.Header><Card.Title>X</Card.Title></Card.Header>
  <Card.Content><Chart /></Card.Content>
  <Card.Footer>Z</Card.Footer>
</Card>
```

### UI e Design System

* Use **tokens de cor** do Tailwind, nunca cores hardcoded:
  * Ruim: `bg-white text-black`
  * Bom: `bg-background text-foreground`
*  **Shadcn UI** para todos os componentes de UI.
* ` src/components/ui/`→ componentes genéricos (Button, Input, Dialog).
* Componentes de negócio ficam perto de onde são usados.

### Requisições HTTP

Arquitetura obrigatória:

```
UI → Hook (useQuery/useMutation) → Service → HTTP Client (fetch + interceptors)
```

*  **HTTP Client** em `src/lib/http/` — encapsula fetch, headers, interceptors, erros.
*  **Service** — chama o HTTP Client, tipa os erros, retorna dados. Nunca importa React.
*  **Hook** — usa `useQuery` ou `useMutation` do TanStack Query.
*  **UI** — só usa o hook.

```
// RUIM
useEffect(() => { fetch('/api/users').then(...) }, [])

// BOM
const { data } = useQuery({ queryKey: ['users'], queryFn: serviceUsers.fetch })
```

### Bibliotecas autorizadas (Frontend)

|Necessidade|Lib|
|---|---|
|Dados da API|TanStack Query|
|Estado global (sem API)|Zustand|
|Formulários|React Hook Form + Zod|
|Validação / tipos|Zod|
|Tabelas complexas|TanStack Table|
|Datas|date-fns|
|Toast / notificações|Sonner|
|Ícones|Lucide React|
|Animações|Framer Motion|
|Gráficos|Recharts|
|Combinar classes Tailwind|`cn` (clsx + tailwind-merge)|

### useEffect — quase nunca

|Situação|Não use useEffect — use isso|
|---|---|
|Buscar dados da API|TanStack Query|
|Derivar valor de outro estado|Calcular direto na renderização ou `useMemo`|
|Reagir a evento do usuário|Handler (`onClick`, `onChange`)|

Use `useEffect` **apenas** para sincronizar com algo externo ao React: eventos do DOM, WebSocket, libs de terceiros, timers. Sempre retorne cleanup.

### Convenções de nomenclatura (Frontend)

|O que|Padrão|Exemplo|
|---|---|---|
|Arquivos e pastas|kebab-case|`ticket-list.tsx`|
|Componentes React|PascalCase|`TicketList`|
|Hooks|`use` + camelCase|`useListTickets`|
|Services (arquivo)|`service-` + kebab|`service-list-tickets.ts`|
|Tipos e interfaces|PascalCase|`Ticket`, `UserCardProps`|
|Variáveis e funções|camelCase|`isLoading`, `formatDate`|
|Handlers de evento|`handle` + PascalCase|`handleSubmit`|
|Constantes globais|UPPER_SNAKE_CASE|`MAX_FILE_SIZE`|

---

## BACKEND (Python)

### Idioma e convenções

*  **Prosa** e documentação interna: **português (Brasil)**.
*  **Código**, nomes (`def`, `class`, variáveis, módulos), rotas HTTP, chaves JSON, comentários e docstrings: **inglês**.
*  **Mensagens** em `raise`, textos de log, strings de exemplo: **inglês**.

### Estrutura de pastas

```
domain/          # Entidades, value objects, regras de negócio puras
application/     # Casos de uso, ports (typing.Protocol)
infrastructure/  # Adapters, ORM, clientes externos
web/ ou api/     # FastAPI, routers, DTOs Pydantic da borda
```

### Projeto e dependências

* Gestor padrão: `**uv**` com `pyproject.toml` e `uv.lock` versionado.
* ` uv sync`para instalar; `uv run` para executar; `uv add <pacote>` para adicionar.
*  **Nunca usar `pip install` direto** em projetos gerenciados por `uv`.
* Configuração: `**pydantic-settings**` para variáveis de ambiente.
* Versionar `.env.example` (sem segredos). `.env` real fora do Git.

### Segurança obrigatória

*  **Nunca** versionar `.env` com credenciais, chaves, connection strings ou service accounts.
* Tokens opacos: módulo `secrets` da stdlib, **não** `random`.
* Secrets em CI/CD: mecanismo da plataforma (Vault, Parameter Store), nunca em `ARG` do Docker.

### Stack aprovada — decisões fixas

|Decisão|Escolha|
|---|---|
|Filas e background tasks|**Celery** + Redis ou RabbitMQ|
|Verificação estática de tipos|**mypy**|
|Tokens JWT|**PyJWT** — não usar python-jose em projetos novos|
|Autorização por políticas|**Apache Casbin** (`casbin`)|
|Gestão de dependências|**uv**|
|Cliente Kafka|**aiokafka** — sem confluent-kafka|
|MongoDB|**pymongo** ≥ 4.8|

### Stack por área (Backend)

|Área|Bibliotecas|
|---|---|
|API HTTP|FastAPI, Uvicorn, Pydantic v2, pydantic-settings|
|SQL e migrações|SQLAlchemy 2.x, Alembic|
|PostgreSQL|asyncpg (async), psycopg v3 (sync)|
|MySQL / MariaDB|asyncmy (async), PyMySQL (sync)|
|Oracle Database|oracledb|
|MongoDB|pymongo (≥ 4.8)|
|Kafka|aiokafka|
|Cache e filas|redis, Celery|
|Segurança|passlib + bcrypt, PyJWT, Authlib, casbin|
|HTTP cliente|httpx|
|Cloud AWS|boto3|
|Cloud OCI|oci|
|Observabilidade|OpenTelemetry, prometheus-client, structlog|
|Rate limit|slowapi|
|Testes e qualidade|pytest, pytest-asyncio, pytest-cov, Ruff, mypy|

**⚠️ Não adicionar pacotes fora dessas tabelas.** Se a necessidade não estiver coberta, descreva o problema e pare a implementação até haver decisão explícita.

### Arquitetura e padrões

*  **Regra de dependência:** `domain` não importa FastAPI, SQLAlchemy, httpx, clientes de fila, JWT.
*  **Casos de uso** (`application`) dependem de **ports** (`typing.Protocol`).
*  **Implementações** ficam em `infrastructure`. Instanciar adaptadores só no `Depends` do FastAPI.
*  **Repository** orientado a agregado: `save`/`get` de `Order`, não getters genéricos por coluna.
*  **Adapter** — toda integração externa atrás de interface; mapear erros do fornecedor para exceções de domínio **na fronteira do adapter**.
*  **DTO Pydantic** na borda para shape. Regras de negócio ficam no domínio, não no modelo HTTP.

```
# Port + caso de uso (application)
from typing import Protocol
from uuid import UUID

class OrderRepository(Protocol):
    async def get(self, order_id: UUID) -> "Order | None": ...
    async def save(self, order: "Order") -> None: ...

class ConfirmOrder:
    def __init__(self, orders: OrderRepository) -> None:
        self._orders = orders

    async def execute(self, order_id: UUID) -> None:
        order = await self._orders.get(order_id)
        if order is None:
            raise ValueError("Order not found")
        order.confirm()
        await self._orders.save(order)

# Borda FastAPI — wiring só aqui
@app.post("/v1/orders/{order_id}/confirm")
async def confirm_order(
    order_id: UUID,
    orders: OrderRepository = Depends(get_order_repository),
) -> None:
    await ConfirmOrder(orders).execute(order_id)
```

### Checklist — novo endpoint

 1.  **Contrato:** método HTTP, path (`/v1/...`), corpo/query, lista de códigos de resposta.
 2.  **DTO de borda (Pydantic):** só forma, sem política de negócio.
 3.  **Autenticação:** validar token na borda, extrair identidade mínima.
 4.  **Autorização:** Casbin antes de executar o caso de uso.
 5.  **Caso de uso:** um tipo com `execute`/`handle`, sem `Request` do framework.
 6.  **Domínio:** invariantes e transições de estado.
 7.  **Persistência:** salvar agregado via repositório.
 8.  **Eventos:** coletar após persistência bem-sucedida e entregar à infra.
 9.  **Resposta HTTP:** mapear sucesso e erros com Problem Details (RFC 7807).
10.  **Testes:** ao menos um teste de domínio ou caso de uso com fake.

### Testes (Backend)

*  **Pirâmide:** muitos testes rápidos sem rede/BD no domínio; alguns de integração; poucos E2E.
*  **Prefira fakes** a mocks que só verificam chamadas.
* Nomes de teste descrevem comportamento: `test_order_cannot_confirm_twice`.

### Observabilidade

* Logs estruturados, chaves em inglês.
* OpenTelemetry / prometheus-client / structlog conforme o mapa.
* Não logar dados sensíveis (tokens, senhas, PII).

---

## DATA ENGINEERING

### Estrutura de diretórios — obrigatória

```
etl/sources/{fonte}/
├── bronze/
│   ├── full_load/{entidade}_full.py
│   └── incremental_load/{entidade}_incremental.py
├── silver/
│   ├── full_load/
│   └── incremental_load/
└── gold/
    └── incremental_load/{entidade}_gold.py

dags/{categoria}/        # bronze_silver_layers/, gold_layer/, airbyte_trigger/, monitoring/, utilities/
core/                    # Componentes compartilhados — nunca duplicar utilitários de core/configs/ ou core/io/
scripts/{categoria}/     # Scripts avulsos
```

**Proibido** criar arquivos soltos na raiz.

### Nomenclatura (Data Engineering)

* Arquivos e módulos: `snake_case`
* Classes: `PascalCase` (`AccountsSilverProcessor`, `ChurnGoldLoader`)
* Funções: `snake_case` (`process_accounts`, `write_delta_partition`)
* Variáveis de ambiente: `UPPER_SNAKE_CASE` com prefixo de domínio obrigatório
* DAG IDs: `{fonte}_incremental`, `{dominio}_gold`, `airbyte_{origem}_sync`
* Task IDs: `ingest_{entidade}_bronze`, `process_{entidade}_silver`

Prefixos de variáveis de ambiente: `AWS_`, `OCI_`, `ZCRM_`, `ZDESK_`, `ZPROJECTS_`, `OPENMETADATA_`, `AIRBYTE_`, `SANKHYA_`, `MYSQL_`, `ZABBIX_`

### Orquestração — Airflow

* Airflow é o **único scheduler autorizado** — proibido cron jobs independentes.
* Jobs Spark usam preferencialmente `SparkSubmitOperator`.
* ` default_args`completo, `email_on_failure`, SLA, task de notificação final.
* ` catchup=False`obrigatório.

### Processamento — Spark

* SparkSession via `core.configs.spark.spark_session` — **nunca** `SparkSession.builder` direto.
* Formato obrigatório: **Delta**.
* Proibido `mode("append")` sem controle. Use MERGE ou overwrite de partição.
* Paths via `DataLakePathBuilder`; provider via `DATALAKE_PROVIDER`, nunca fixado no código.

### Estratégia de escrita

|Cenário|Estratégia|
|---|---|
|Incremental com chave|MERGE|
|Full refresh partição|overwrite + replaceWhere|
|Reprocessamento total|overwrite + overwriteSchema|
|Eventos sem chave|append controlado|

### Camadas de dados — regras absolutas

*  **Bronze:** captura fiel da fonte, sem regra de negócio, preserva histórico.
*  **Silver:** deduplicação técnica, normalização schema, tipagem.
*  **Gold:** regras de negócio, agregações, contratos de consumo.
*  **Proibido:** consumir Bronze em BI; escrever Gold sem Silver; misturar responsabilidades.

Padrão de path: `{camada}/{dominio}/{entidade}/year={YYYY}/month={MM}/day={DD}`

### Segurança (Data Engineering)

*  **Nunca** hardcode credenciais ou logar tokens.
* Sempre `.env.example`, env_vars no SparkSubmitOperator, Instance Principal (OCI Kubernetes).

### Agentes de IA (consumo de dados)

* ✅ Consumem apenas **Gold**
* ✅ Registram dependência no catálogo
* ✅ Outputs versionados como datasets oficiais
* ❌ Nunca ler Bronze ou transformar dados crus
* ❌ Nunca expor secrets

Output path: `gold/{dominio}/{entidade}_agent_output/v{n}/dt_particao={YYYYMMDD}`

### Logging (Data Engineering)

* ` logger = logging.getLogger(__name__)`— obrigatório.
* Registrar: início/fim da execução, paths, contagem de registros, estratégia usada.
*  **Nunca** `except: pass`. Sempre `raise`.

---

## DEVOPS / INFRAESTRUTURA

### Dockerfile — regras obrigatórias

*  **Proibido `FROM :latest`** — toda imagem base deve ter versão exata.
* Estágio final: Distroless (preferencial) ou alpine/slim. Proibido ubuntu/debian/centos no estágio final.
* ` **USER**`\*\* não-root\*\* obrigatório antes de `CMD`/`ENTRYPOINT`.
*  **Multistage Build** obrigatório quando há compilação ou dev dependencies.
* Layer caching: copiar manifesto de dependências **antes** do código-fonte.
* ` **ENV TZ=America/Sao_Paulo**`obrigatório no estágio final.
* ` **ENTRYPOINT**`\*\* e `CMD` em array JSON\*\* (exec form) — shell form proibida.

### Versões recomendadas por runtime

|Runtime|Tag|
|---|---|
|Node.js|`node:20.11.1-alpine3.19`|
|Python|`python:3.12.3-slim-bookworm`|
|Go|`gcr.io/distroless/base-debian12` (runtime) + `golang:1.22.2-alpine3.19` (build)|
|Java|`eclipse-temurin:21.0.3_9-jre-alpine`|
|.NET|`mcr.microsoft.com/dotnet/aspnet:8.0.4-alpine3.19`|

### Dockerfile padrão (Node.js — referência para outros runtimes)

```
FROM node:20.11.1-alpine3.19 AS builder
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
RUN npm run build

FROM node:20.11.1-alpine3.19 AS runtime
ENV NODE_ENV=production
ENV TZ=America/Sao_Paulo
WORKDIR /app
RUN addgroup --system --gid 1001 appgroup && \
    adduser --system --uid 1001 --ingroup appgroup --no-create-home appuser
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/node_modules ./node_modules
RUN chown -R appuser:appgroup /app
USER appuser
ENTRYPOINT ["node", "dist/main.js"]
```

### Resiliência

*  **Stateless obrigatório** — proibido escrever estado no filesystem do container.
*  **Fail-Fast:** validar todas as variáveis obrigatórias na inicialização; `exit code 1` se faltar.
*  **Logs exclusivamente em stdout/stderr, formato JSON**, com campos mínimos `level`, `timestamp`, `message`.

### Segurança (DevOps)

*  **Zero hardcode:** nenhuma credencial no código, Dockerfile ou docker-compose.
* ` **.env.example**`\*\* obrigatório\*\* com todas as variáveis documentadas.
*  **Proibido `--privileged` e `--network host`**.
* ` **.gitignore**`\*\* e `.dockerignore` obrigatórios\*\*.

### docker-compose.yml — regras obrigatórias

* ` healthcheck`obrigatório em todos os serviços.
* ` depends_on`com `condition: service_healthy`.
*  **Volumes nomeados** para dados persistentes — nunca bind mount.
*  **Rede bridge dedicada** ao projeto — nunca usar a rede `default`.
* ` restart: unless-stopped`em todos os serviços.
* Portas de bancos internos **não expostas ao host**.

### Fluxo de build obrigatório

```
lint (hadolint + dclint) → build → scan (Trivy) → run
```

* Erros de lint **bloqueiam** o build.
* Vulnerabilidades `CRITICAL` com fix disponível **devem ser corrigidas**.

### Estrutura mínima obrigatória de projeto

```
.
├── Dockerfile
├── docker-compose.yml
├── .env.example
├── .gitignore
├── .dockerignore
├── .hadolint.yaml
├── .dclintrc
├── .trivyignore        # somente se houver CVEs aceitos e justificados
└── README.md           # instruções de execução local (sem Makefiles ou scripts de atalho)
```

---

## DATA SCIENCE — MACHINE LEARNING

### Bibliotecas autorizadas (ML)

|Área|Bibliotecas|
|---|---|
|Gerenciamento de pacotes|uv|
|Qualidade de código|ruff|
|Validação e configuração|pydantic v2, pydantic-settings|
|Manipulação de dados|pandas, numpy|
|Machine Learning|scikit-learn|
|Deep Learning|torch|
|Gradient Boosting|xgboost, lightgbm|
|Rastreabilidade|mlflow|
|Análise exploratória|ydata-profiling|
|Visualização|matplotlib, seaborn|
|PostgreSQL|psycopg v3|
|MySQL|mysql-connector-python v9|
|Cloud AWS|boto3|
|Cloud OCI|oci|

### Estrutura de diretórios (ML)

```
project_root/
├── data/
│   ├── raw/            # Imutável — nunca modificar
│   ├── processed/      # Após limpeza e feature engineering
│   └── external/
├── notebooks/          # Exploratório apenas — nunca em produção
├── pipelines/          # scikit-learn Pipelines
├── models/             # Definição e configuração de modelos
├── features/           # Feature engineering e seleção
├── evaluation/         # Métricas e relatórios
├── utils/              # Utilitários sem lógica de ML
├── config/             # Hiperparâmetros e configs de experimentos
└── train.py            # Ponto de entrada único para treinamento
```

### Regras críticas (ML)

* ` **fit**`\*\* apenas no treino.\*\* Nunca ajustar transformadores no conjunto de teste.
*  **Split antes de qualquer transformação** para evitar data leakage.
*  **Fixar semente aleatória** em numpy, torch e todos frameworks com aleatoriedade.
*  **Baseline sempre primeiro** antes de qualquer modelo complexo.
*  **Validação cruzada obrigatória** (`StratifiedKFold` para classificação, `TimeSeriesSplit` para séries temporais).
*  **MLflow obrigatório:** todo experimento em `mlflow.start_run()`, hiperparâmetros, métricas e modelo logados.
*  **Serialização via `mlflow.<framework>.log_model`** — nunca `pickle` puro.
* Modelos PyTorch encapsulados em classes que herdam de `torch.nn.Module`.
* Inferência PyTorch: `model.eval()` + `torch.no_grad()`.
* ` utils/`não importa `scikit-learn`, `xgboost` ou `torch`.

---

## DATA SCIENCE — PROJETOS DE IA (Agentes LLM)

### Bibliotecas autorizadas (IA)

|Área|Bibliotecas|
|---|---|
|Gerenciamento de pacotes|uv|
|Qualidade de código|ruff|
|Validação e configuração|pydantic v2, pydantic-settings|
|Framework de IA|langchain, langgraph, langgraph-supervisor|
|Persistência de estado|langgraph-checkpoint, langgraph-checkpoint-postgres|
|Rastreabilidade|langsmith|
|Banco vetorial|qdrant-client|
|PostgreSQL|psycopg v3|
|MySQL|mysql-connector-python v9|
|Cloud AWS|boto3|
|Cloud OCI|oci|

### Estrutura de diretórios (IA)

```
project_root/
├── callbacks/          # Handlers de eventos (passivos — nunca alteram fluxo)
├── graphs/             # StateGraphs compilados (um arquivo por grafo)
├── prompts/            # Todos os prompts (nenhum inline em nós ou tools)
├── states/             # Estados dos agentes (BaseModel Pydantic ou TypedDict)
├── tools/              # Ferramentas da IA (@tool com docstring e args_schema)
├── utils/              # Utilitários sem lógica de IA (não importa langgraph/langchain)
└── builder.py          # Ponto único de montagem e exposição do sistema
```

### Segurança obrigatória (IA)

*  **Prompt Injection:** nunca interpolar input do usuário no system prompt. Todo conteúdo do usuário como `HumanMessage`.
*  **Menor privilégio:** cada agente recebe apenas as ferramentas estritamente necessárias.
*  **Sem credenciais hardcoded:** tudo via `pydantic-settings`.
*  **Nunca executar código gerado pelo modelo** sem sandboxing e revisão humana.
*  **System prompt é estático e versionado em `prompts/`.**

### Guardrails obrigatórios

*  **PII detectada e sanitizada** antes de enviar ao modelo (em `utils/guardrails.py`).
*  **Traces do LangSmith não devem conter PII** — configurar redação automática.
*  **Human-in-the-Loop (HITL)** para ações críticas (financeiras, irreversíveis, comunicação externa) — usar `interrupt` do LangGraph.
* Estado deve ter campo explícito de aprovação: `pending_approval`, `approved_by`.
*  **Input guardrails:** detectar prompt injection / jailbreak antes de processar.
*  **Output guardrails:** validar PII e conteúdo impróprio antes de retornar ao usuário.

### Controle de fluxo

* Todo grafo com ciclos deve ter `max_iterations` ou nó terminal explícito.
* Falhas de tool call representadas como **transições de estado**, não exceções Python.
* ` recursion_limit`configurado explicitamente no `builder.py`.

### Qualidade de outputs

* Respostas estruturadas via `with_structured_output(PydanticModel)` — nunca `json.loads()` em texto livre.
* Toda decisão que afeta fluxo deve ser campo explícito no estado.
* Definir comportamento de fallback para falhas de validação Pydantic.

### Custos e performance (IA)

* ` max_tokens`definido em **todas** as chamadas ao modelo.
* Estratégia de gerenciamento de contexto: summarização periódica ou janela deslizante.
* Prompt caching ativo para system prompts estáticos e longos.

### Observabilidade (IA)

* Variáveis obrigatórias: `LANGCHAIN_TRACING_V2=true`, `LANGCHAIN_API_KEY`, `LANGCHAIN_PROJECT` — em dev, staging e produção.
* Callbacks em `callbacks/` registram nome da ferramenta, parâmetros de entrada e saída em JSON.
* Logs de modelo/tokens/decisões separados dos logs gerais da aplicação.

---

## REGRAS TRANSVERSAIS (valem para todos os projetos)

1.  **Nunca hardcode credenciais, tokens ou senhas** em nenhum arquivo.
2. ` **.env**`\*\* nunca entra no Git.\*\* `.env.example` sempre entra.
3.  **Gestão de dependências via `uv`** em projetos Python — nunca `pip install` direto.
4.  **Logs estruturados em JSON** com campos `level`, `timestamp`, `message`.
5.  **Não adicionar bibliotecas fora das listas autorizadas** sem descrever o problema e aguardar decisão explícita.
6.  **Testes são obrigatórios.** Código sem testes não está pronto.
7.  **Nenhum dado sensível (PII, financeiro) versionado ou logado.**
8. Se você identificar que uma necessidade não está coberta pelas listas autorizadas, **pare e descreva o problema** antes de prosseguir.