# Mapa de bibliotecas Python (backend) — necessidade → biblioteca

Este documento é a referência única para **bibliotecas e ferramentas aprovadas** em serviços backend Python. O objetivo é reduzir fragmentação, facilitar revisão de segurança e onboarding, e garantir stacks reprodutíveis.

**Público:** equipes de desenvolvimento e plataforma.  
**Idioma:** português (Brasil) na prosa; **código e identificadores nos exemplos em inglês** — [convencoes-de-codigo.md](convencoes-de-codigo.md).

## Premissas arquiteturais

- Preferência por APIs **assíncronas** (**FastAPI** + **SQLAlchemy 2** com `AsyncSession`) quando o serviço for exposto como API HTTP.
- **PostgreSQL** é o sistema relacional **padrão**. **MySQL/MariaDB** e **Oracle Database** são permitidos quando o produto ou o legado o exigirem, **sempre** com os drivers listados aqui — não introduzir drivers alternativos sem processo de exceção.

## Distinção Oracle

- **Oracle Database** (SQL) → pacote **`oracledb`** + **SQLAlchemy**.
- **Oracle Cloud Infrastructure** (APIs de nuvem: Object Storage, Compute, rede, IAM, etc.) → SDK **`oci`**.

Um mesmo serviço pode usar só o motor SQL, só a nuvem, ou ambos; o repositório do serviço deve documentar qual integração aplica.

---

## Decisões organizacionais fixas

| Decisão | Escolha aprovada |
| ------- | ---------------- |
| Filas e tarefas em background | **Celery** (broker **Redis** ou **RabbitMQ**, conforme o serviço) |
| Verificação estática de tipos | **mypy** |
| Tokens JWT | **PyJWT** (não usar **python-jose** em projetos novos) |
| Autorização por políticas | **Apache Casbin** (pacote PyPI **`casbin`**) |
| Gestão de dependências e ambientes | **uv** (`pyproject.toml` + `uv.lock`) |
| Cliente Kafka | **aiokafka** (sem **confluent-kafka** no padrão) |
| MongoDB | **pymongo** apenas (sync + async nativo a partir da 4.8) |

---

## Índice rápido (tabela mestre)

| Área | Bibliotecas / ferramentas |
| ---- | ------------------------- |
| Projeto e ambiente | **uv**, **uvx**, `pyproject.toml`, `uv.lock` |
| API HTTP | **FastAPI**, **Uvicorn**, **Pydantic v2**, **pydantic-settings** |
| SQL e migrações | **SQLAlchemy 2.x**, **Alembic** |
| PostgreSQL | **asyncpg** (async), **psycopg** v3 (sync) |
| MySQL / MariaDB | **asyncmy** (async), **PyMySQL** (sync) |
| Oracle Database | **oracledb** |
| MongoDB | **pymongo** (≥ 4.8 para API async) |
| Kafka | **aiokafka** |
| RabbitMQ (Celery / AMQP direto) | Infra **RabbitMQ**; **aio-pika** / **pika** |
| Cache e filas | **redis**, **Celery** |
| Segurança | **passlib** + **bcrypt**, **PyJWT**, **Authlib**, **casbin** |
| HTTP cliente | **httpx** |
| OCI (nuvem) | **oci** |
| Zabbix | **zabbix_utils**, **PyZabbix** (legado), **httpx** + Pydantic |
| Observabilidade | **OpenTelemetry**, **prometheus-client**, **structlog** (ou convênio único com `logging`+JSON) |
| API | **slowapi**, middlewares **Starlette** |
| Testes e qualidade | **pytest**, **pytest-asyncio**, **pytest-cov**, **Ruff**, **mypy** |
| AWS / e-mail | **boto3** (opcional **aioboto3**), **aiosmtplib** |

---

## Formato deste documento

Para cada **agrupamento** abaixo há: **o que resolve**, **por que faz parte do padrão**, **como usar (orientação)** e **exemplo mínimo** quando aplicável, além de **links oficiais**.

---

## Ferramentas de projeto e ambiente (uv)

### O que resolve

**uv** ([Astral](https://docs.astral.sh/uv/)) é o gestor de pacotes e ambientes virtuais: instala dependências de forma determinística, gera e respeita **`uv.lock`**, e permite executar comandos dentro do ambiente do projeto (`uv run`).

### Por que está no padrão

Substitui fluxos ad hoc (`pip install` manual, venvs inconsistentes entre máquinas e CI). O **lockfile** garante que todos instalam as mesmas versões transitivity.

### Como usar

- Declarar dependências em **`pyproject.toml`**.
- Versionar **`uv.lock`** no Git.
- Em CI e local: `uv sync` e depois `uv run pytest`, `uv run mypy`, etc.
- Ferramentas pontuais sem instalar globalmente: **`uvx`** (por exemplo, executar um linter isolado).

### Exemplo mínimo

```bash
uv init --package my-api
cd my-api
uv add fastapi uvicorn pydantic-settings
uv run uvicorn my_api.main:app --reload
```

### Links

- [Documentação uv](https://docs.astral.sh/uv/)
- [PyPI uv](https://pypi.org/project/uv/) (ferramenta CLI; o projeto aplica `uv` como binário, não como dependência de runtime em produção)

---

## Runtime e API HTTP

### FastAPI

**O que resolve:** framework ASGI para APIs REST (e compatível com OpenAPI), com injeção de dependências e suporte nativo a `async def`.

**Por que:** ecossistema maduro, tipagem com Pydantic, documentação automática, alinhado a microserviços e testes.

**Como usar:** definir `APIRouter` por domínio; dependências para sessão de BD, settings e autenticação; evitar lógica de negócio pesada nos handlers — delegar para camadas de serviço.

**Exemplo mínimo:**

```python
from fastapi import FastAPI

app = FastAPI(title="Example")

@app.get("/health")
async def health():
    return {"status": "ok"}
```

**Links:** [FastAPI](https://fastapi.tiangolo.com/) · [PyPI fastapi](https://pypi.org/project/fastapi/)

### Uvicorn

**O que resolve:** servidor ASGI que executa a aplicação FastAPI.

**Por que:** referência comum e simples para desenvolvimento e produção com workers.

**Como usar:** em produção, frequentemente **Gunicorn** com workers **Uvicorn** ou equivalente gerido pelo orquestrador (Kubernetes, systemd).

**Exemplo:**

```bash
uv run uvicorn app.main:app --host 0.0.0.0 --port 8000
```

**Links:** [Uvicorn](https://www.uvicorn.org/) · [PyPI uvicorn](https://pypi.org/project/uvicorn/)

### Pydantic v2

**O que resolve:** modelos de dados, validação e serialização; base do FastAPI v2.

**Por que:** erros de validação claros, integração com tipos Python, performance.

**Como usar:** `BaseModel` para payloads de entrada/saída; evitar dicts soltos nas fronteiras HTTP.

**Exemplo mínimo:**

```python
from pydantic import BaseModel, Field

class CreateItem(BaseModel):
    name: str = Field(min_length=1, max_length=200)
    quantity: int = Field(ge=0)

payload = CreateItem(name="sample", quantity=2)
print(payload.model_dump())
```

**Links:** [Pydantic](https://docs.pydantic.dev/) · [PyPI pydantic](https://pypi.org/project/pydantic/)

### pydantic-settings

**O que resolve:** carregar configuração (variáveis de ambiente, ficheiros `.env`) para classes tipadas.

**Por que:** evita `os.getenv` espalhado e strings mágicas.

**Exemplo mínimo:**

```python
from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    database_url: str
    debug: bool = False

settings = Settings()
```

**Links:** [pydantic-settings](https://docs.pydantic.dev/latest/concepts/pydantic_settings/) · [PyPI](https://pypi.org/project/pydantic-settings/)

---

## Dados: SQL, migrações e drivers

### SQLAlchemy 2.x e Alembic

**O que resolve:** **SQLAlchemy** — camada de acesso a dados e ORM. **Alembic** — migrações de esquema versionadas.

**Por que:** um único modelo mental para PostgreSQL, MySQL e Oracle; Alembic integra com metadados dos modelos.

**Como usar:** `AsyncSession` para código async; transações explícitas nos serviços; revisar tipos de coluna e autoincrement ao mudar de dialeto (PostgreSQL vs MySQL vs Oracle).

**Exemplo mínimo (SQLAlchemy 2 async + PostgreSQL):**

```python
from sqlalchemy.ext.asyncio import AsyncSession, create_async_engine
from sqlalchemy.orm import sessionmaker

engine = create_async_engine("postgresql+asyncpg://user:pass@localhost/db", echo=False)
SessionLocal = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)

async def get_session() -> AsyncSession:
    async with SessionLocal() as session:
        yield session
```

**Exemplo mínimo (Alembic — CLI):**

```bash
uv run alembic revision --autogenerate -m "describe_schema_change"
uv run alembic upgrade head
```

**Links:** [SQLAlchemy 2.0](https://docs.sqlalchemy.org/en/20/) · [Alembic](https://alembic.sqlalchemy.org/) · [PyPI SQLAlchemy](https://pypi.org/project/SQLAlchemy/) · [PyPI alembic](https://pypi.org/project/alembic/)

### PostgreSQL (padrão)

| Modo  | Pacote             | URL típica SQLAlchemy      |
| ----- | ------------------ | -------------------------- |
| Async | **asyncpg**        | `postgresql+asyncpg://...` |
| Sync  | **psycopg** (v3)   | `postgresql+psycopg://...` |

**Exemplo mínimo (asyncpg via SQLAlchemy — URL):**

```python
# Variável de ambiente típica (nunca hardcodar credenciais):
DATABASE_URL = "postgresql+asyncpg://user:pass@localhost:5432/app"
# Usar com create_async_engine(DATABASE_URL) como na secção SQLAlchemy acima.
```

**Exemplo mínimo (psycopg3 síncrono — script pontual):**

```python
import psycopg

conn = psycopg.connect("postgresql://user:pass@localhost:5432/app")
with conn.cursor() as cur:
    cur.execute("SELECT 1")
    print(cur.fetchone())
conn.close()
```

**Links:** [asyncpg](https://magicstack.github.io/asyncpg/) · [psycopg3](https://www.psycopg.org/psycopg3/docs/)

### MySQL e MariaDB

| Modo  | Pacote      | URL típica             |
| ----- | ----------- | ---------------------- |
| Async | **asyncmy** | `mysql+asyncmy://...`  |
| Sync  | **PyMySQL** | `mysql+pymysql://...`  |

**Notas:** MariaDB costuma usar o mesmo dialeto; validar `sql_mode` e versão do servidor. **mysqlclient** só com exceção documentada (compilação nativa). **Não** aprovar drivers ad hoc.

**Exemplo mínimo (async — asyncmy):**

```python
from sqlalchemy.ext.asyncio import create_async_engine

engine = create_async_engine(
    "mysql+asyncmy://user:pass@localhost:3306/app",
    echo=False,
)
```

**Exemplo mínimo (sync — PyMySQL em script):**

```python
import pymysql

conn = pymysql.connect(host="localhost", user="user", password="pass", database="app")
try:
    with conn.cursor() as cur:
        cur.execute("SELECT 1")
        print(cur.fetchone())
finally:
    conn.close()
```

**Links:** [PyPI asyncmy](https://pypi.org/project/asyncmy/) · [PyPI PyMySQL](https://pypi.org/project/PyMySQL/)

### Oracle Database

**Pacote aprovado:** **`oracledb`** (substitui **cx_Oracle**).

**Como usar:** dialeto **`oracle+oracledb`**; seguir a documentação do SQLAlchemy e do driver para `create_async_engine` quando aplicável. Definir **SERVICE_NAME** vs **SID** em variáveis de ambiente; nunca credenciais em código. Avaliar modo **Thin** vs **Thick** (Instant Client) conforme requisitos de rede e criptografia.

**Exemplo mínimo (SQLAlchemy sync):**

```python
from sqlalchemy import create_engine

engine = create_engine(
    "oracle+oracledb://user:pass@host:1521/?service_name=ORCLPDB1",
)
```

**Exemplo mínimo (driver `oracledb` direto — modo thin):**

```python
import oracledb

conn = oracledb.connect(user="user", password="pass", dsn="host:1521/ORCLPDB1")
with conn.cursor() as cur:
    cur.execute("SELECT 1 FROM DUAL")
    print(cur.fetchone())
```

**Links:** [python-oracledb](https://oracle.github.io/python-oracledb/) · [PyPI oracledb](https://pypi.org/project/oracledb/)

---

## MongoDB (apenas pymongo)

**O que resolve:** cliente oficial para MongoDB em Python.

**Por que um só pacote:** a partir da **4.8**, o **PyMongo** expõe API **assíncrona** (`AsyncMongoClient`, etc.), alinhada a FastAPI, sem obrigar **Motor** em projetos novos (a MongoDB recomenda a API async do PyMongo como caminho à frente).

### Uso (sync e async)

- Sync: `MongoClient` — scripts, CLIs, jobs síncronos.
- Async: `AsyncMongoClient` e operações `await` — handlers FastAPI.

**Fixar** no projeto uma versão mínima organizacional, por exemplo `pymongo>=4.8`, em `pyproject.toml`.

**Exemplo sync:**

```python
from pymongo import MongoClient

client = MongoClient("mongodb://localhost:27017")
db = client["my_db"]
db["items"].insert_one({"key": "value"})
```

**Exemplo async (requer pymongo ≥ 4.8):**

```python
from pymongo import AsyncMongoClient

async def example():
    client = AsyncMongoClient("mongodb://localhost:27017")
    doc = await client.my_db.items.find_one({"_id": "..."})
    return doc
```

**Links:** [PyMongo](https://www.mongodb.com/docs/languages/python/pymongo-driver/current/) · [PyPI pymongo](https://pypi.org/project/pymongo/) · [Guia de migração async](https://www.mongodb.com/docs/languages/python/pymongo-driver/current/reference/migration/)

---

## Mensageria e streaming

### Apache Kafka — aiokafka

**O que resolve:** produtor e consumidor Kafka assíncronos, compatíveis com `asyncio`.

**Por que:** alinhado ao modelo do FastAPI; o padrão organizacional **não** inclui **confluent-kafka** — outro cliente só via exceção arquitetural explícita.

**Exemplo mínimo (produtor):**

```python
from aiokafka import AIOKafkaProducer

producer = AIOKafkaProducer(bootstrap_servers="localhost:9092")
await producer.start()
try:
    await producer.send_and_wait("events.topic", b'{"id": 1}')
finally:
    await producer.stop()
```

**Exemplo mínimo (consumidor):**

```python
from aiokafka import AIOKafkaConsumer

consumer = AIOKafkaConsumer(
    "events.topic",
    bootstrap_servers="localhost:9092",
    group_id="my-service",
    enable_auto_commit=True,
)
await consumer.start()
try:
    async for msg in consumer:
        print(msg.value)
finally:
    await consumer.stop()
```

**Links:** [aiokafka](https://aiokafka.readthedocs.io/) · [PyPI aiokafka](https://pypi.org/project/aiokafka/)

### RabbitMQ

- **Com Celery:** broker **RabbitMQ** + transporte **Celery/Kombu** — filas de tasks já cobertas.
- **Cliente AMQP direto (fora do Celery):** **aio-pika** (async) ou **pika** (sync, scripts).

Evitar dois padrões no mesmo contexto sem necessidade documentada.

**Exemplo mínimo (aio-pika — publicar mensagem):**

```python
import aio_pika

async def publish(url: str = "amqp://guest:guest@localhost/") -> None:
    connection = await aio_pika.connect_robust(url)
    async with connection:
        channel = await connection.channel()
        await channel.default_exchange.publish(
            aio_pika.Message(body=b'{"event": "ping"}'),
            routing_key="events.queue",
        )
```

**Exemplo mínimo (pika — script síncrono):**

```python
import pika

connection = pika.BlockingConnection(pika.URLParameters("amqp://guest:guest@localhost/"))
channel = connection.channel()
channel.queue_declare(queue="events.queue", durable=True)
channel.basic_publish(exchange="", routing_key="events.queue", body=b"message")
connection.close()
```

**Links:** [aio-pika](https://aio-pika.readthedocs.io/) · [pika](https://pika.readthedocs.io/)

---

## Filas e cache (Celery)

### Redis + cliente redis

**O que resolve:** cache distribuído, suporte a rate limiting, sessões e padrões comuns com **Celery** e outros componentes.

**Como usar:** preferir API async do cliente **redis** quando o código for async.

**Exemplo mínimo (async):**

```python
import redis.asyncio as redis

async def cache_example() -> None:
    client = redis.from_url("redis://localhost:6379/0", decode_responses=True)
    await client.set("session:key", "value", ex=3600)
    value = await client.get("session:key")
    await client.close()
```

**Exemplo mínimo (sync — script ou Celery worker):**

```python
import redis

r = redis.Redis(host="localhost", port=6379, db=0, decode_responses=True)
r.set("key", "value", ex=60)
print(r.get("key"))
```

**Links:** [redis-py](https://redis.readthedocs.io/) · [PyPI redis](https://pypi.org/project/redis/)

### Celery

**O que resolve:** execução de tarefas fora do pedido HTTP, retries, agendamento (**Celery Beat**).

**Por que:** ecossistema largo, integração com Redis e RabbitMQ, padrão único da organização (não usar **ARQ** como padrão em serviços novos).

**Como usar:** definir filas por domínio; timeouts e idempotência onde necessário; não embutir lógica longa no request cycle.

**Exemplo mínimo (app + tarefa):**

```python
from celery import Celery

app = Celery("app", broker="redis://localhost:6379/0", backend="redis://localhost:6379/1")

@app.task(bind=True, max_retries=3)
def process_order(self, order_id: str) -> str:
    # work outside the HTTP cycle; on transient failure:
    # raise self.retry(exc=exc, countdown=60)
    return f"ok:{order_id}"

# Enqueue from the API (sync or .delay):
# process_order.delay("abc-123")
```

**Links:** [Celery](https://docs.celeryq.dev/) · [PyPI celery](https://pypi.org/project/celery/)

---

## Segurança e identidade

### passlib + bcrypt

**O que resolve:** hashing seguro de senhas.

**Por que:** nunca implementar hashing próprio.

**Exemplo mínimo:**

```python
from passlib.context import CryptContext

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

def hash_password(plain: str) -> str:
    return pwd_context.hash(plain)

def verify_password(plain: str, hashed: str) -> bool:
    return pwd_context.verify(plain, hashed)
```

**Links:** [passlib](https://passlib.readthedocs.io/) · [PyPI passlib](https://pypi.org/project/passlib/)

### PyJWT

**O que resolve:** assinar e verificar **JWT** (claims, expiração, algoritmos).

**Por que:** decisão orgânica; evitar **python-jose** em código novo.

**Exemplo mínimo (emitir e verificar com segredo simétrico — só para testes ou HMAC):**

```python
import jwt

payload = {"sub": "user-123", "exp": 9999999999}
token = jwt.encode(payload, key="dev-secret", algorithm="HS256")
data = jwt.decode(token, key="dev-secret", algorithms=["HS256"])
print(data["sub"])
```

**Exemplo mínimo (verificação com chave assimétrica):**

```python
import jwt

payload = jwt.decode(token, key=public_key_pem, algorithms=["RS256"])
sub = payload["sub"]
```

**Links:** [PyJWT](https://pyjwt.readthedocs.io/) · [PyPI PyJWT](https://pypi.org/project/PyJWT/)

### Authlib

**O que resolve:** clientes e servidores **OAuth2** / **OpenID Connect** quando a integração com IdPs ou fluxos completos for necessária.

**Exemplo mínimo (cliente OAuth2 — fluxo *client credentials*, comum em B2B):**

```python
from authlib.integrations.httpx_client import OAuth2Client

token_url = "https://idp.example.com/oauth/token"
client = OAuth2Client(
    client_id="YOUR_CLIENT_ID",
    client_secret="YOUR_CLIENT_SECRET",
)
client.fetch_token(token_url, grant_type="client_credentials")
resp = client.get("https://api.example.com/v1/data")
resp.raise_for_status()
```

Para fluxos com browser ou PKCE, seguir a documentação do Authlib e do IdP.

**Links:** [Authlib](https://docs.authlib.org/) · [PyPI authlib](https://pypi.org/project/authlib/)

### Autorização — Apache Casbin (`casbin`)

**O que resolve:** políticas de autorização (**RBAC**, **ABAC**, listas de permissões, etc.) com modelo declarativo (`model.conf`) e políticas (`policy.csv` ou via adaptador).

#### Separação de responsabilidades

- **PyJWT** / **Authlib** — **quem** é o utilizador (autenticação / identidade).
- **casbin** — **o que** pode fazer (recurso, ação, escopo).

#### Versão aprovada (Casbin)

| Campo | Valor |
| ----- | ----- |
| Pacote PyPI | `casbin` |
| Faixa / mínimo sugerido | Definir em `pyproject.toml` (ex.: `casbin>=1.3.0`) conforme revisão da equipe |
| Fonte de verdade da versão instalada | `uv.lock` no repositório do serviço |
| Última revisão desta secção no handbook | *Atualizar data ao mudar a faixa aprovada* |

**Como usar:** instanciar um `casbin.Enforcer` com modelo e políticas; após autenticação, chamar `enforce(sujeito, objeto, ação)` (ou tupla conforme o modelo) antes de executar o handler. Em FastAPI, encapsular em dependências ou middleware.

**Adaptadores:** se as políticas forem persistidas em base de dados, escolher um adaptador mantido pela comunidade Casbin (por exemplo SQLAlchemy) e documentá-lo como extensão aprovada para esse serviço — o núcleo continua **`casbin`**.

**Exemplo mínimo:**

```python
import casbin

e = casbin.Enforcer("model.conf", "policy.csv")
allowed = e.enforce("alice", "resource:invoice", "read")
```

**Links:** [Documentação Casbin](https://casbin.org/docs/overview/) · [PyPI casbin](https://pypi.org/project/casbin/)

### Segredos

Não commitar credenciais. Usar variáveis de ambiente, gestores de segredos da cloud, e o módulo **`secrets`** da biblioteca padrão para geração de valores aleatórios.

**Exemplo mínimo (`secrets` — token opaco):**

```python
import secrets

token = secrets.token_urlsafe(32)  # e.g. session or CSRF secret
print(token)
```

---

## HTTP de saída e integrações

### httpx

**O que resolve:** cliente HTTP **async** (e sync) com API moderna; útil para chamar outros microserviços, webhooks e testes ASGI.

**Exemplo mínimo:**

```python
import httpx

async def call_upstream_service():
    async with httpx.AsyncClient(base_url="https://api.example.com") as client:
        r = await client.get("/v1/status")
        r.raise_for_status()
        return r.json()
```

**Links:** [httpx](https://www.python-httpx.org/) · [PyPI httpx](https://pypi.org/project/httpx/)

---

## Nuvem Oracle (SDK) e Zabbix

### SDK OCI (`oci`)

**O que resolve:** chamadas às **APIs REST da Oracle Cloud Infrastructure** (não confundir com ligação SQL ao Oracle Database).

**Como usar:** configurar autenticação (API keys, instance principal, etc.); **não** commitar `~/.oci` nem chaves.

**Exemplo mínimo (ler configuração e listar namespaces — Identity):**

```python
import oci

config = oci.config.from_file()  # or from_file(profile_name="YOUR_PROFILE")
identity = oci.identity.IdentityClient(config)
resp = identity.list_compartments(compartment_id=config["tenancy"])
for c in resp.data:
    print(c.name, c.id)
```

*(Em produção, preferir variáveis de ambiente ou *workload identity* em vez de ficheiros locais, conforme a doc OCI.)*

**Links:** [OCI SDK for Python](https://docs.oracle.com/en-us/iaas/tools/python/latest/) · [PyPI oci](https://pypi.org/project/oci/)

### Zabbix

| Cenário | Biblioteca |
| ------- | ---------- |
| Preferencial em projetos novos (API compatível) | **zabbix_utils** |
| Legado ou migração | **PyZabbix** |
| Poucos endpoints estáveis | **httpx** + modelos **Pydantic** |

**Exemplo mínimo (zabbix_utils — API):**

```python
from zabbix_utils import ZabbixAPI

api = ZabbixAPI(url="zabbix.local")  # ou IP/hostname; ver doc para URL completa se necessário
api.login(user="Admin", password="***")
print(api.api_version())
api.logout()
```

*(Também é possível `api.login(token="...")` (Zabbix 5.4+); nunca commitar credenciais.)*

**Exemplo mínimo (PyZabbix — legado):**

```python
from pyzabbix import ZabbixAPI

zapi = ZabbixAPI("http://zabbix.local")
zapi.login("Admin", "***")
print(zapi.apiinfo.version())
```

**Exemplo mínimo (httpx + JSON-RPC genérico):**

```python
import httpx

payload = {"jsonrpc": "2.0", "method": "apiinfo.version", "params": {}, "id": 1}
r = httpx.post("http://zabbix.local/api_jsonrpc.php", json=payload, timeout=30.0)
r.raise_for_status()
print(r.json())
```

**Links:** [zabbix_utils (PyPI)](https://pypi.org/project/zabbix-utils/) · [PyZabbix](https://pypi.org/project/py-zabbix/)

---

## Observabilidade e operações

### OpenTelemetry

**O que resolve:** traces e métricas de forma portável; exportação para o backend da empresa (OTel Collector, Datadog, Grafana, etc.).

**Exemplo mínimo (criar um *span* — após configurar o SDK/exportador no `lifespan` da app):**

```python
from opentelemetry import trace

tracer = trace.get_tracer(__name__)

def operation_with_trace() -> None:
    with tracer.start_as_current_span("my_operation"):
        # application work
        pass
```

*(Instrumentação automática de FastAPI/httpx via *instrumentors* e envio para o Collector deve seguir o guia oficial e o padrão da equipe de plataforma.)*

**Links:** [OpenTelemetry Python](https://opentelemetry.io/docs/languages/python/)

### prometheus-client

**O que resolve:** endpoint **`/metrics`** e instrumentação no formato Prometheus.

**Exemplo mínimo (contador + expor texto em FastAPI):**

```python
from prometheus_client import Counter, generate_latest, CONTENT_TYPE_LATEST
from fastapi import FastAPI, Response

REQUESTS = Counter("http_requests_total", "Total HTTP requests", ["method", "path"])

app = FastAPI()

@app.get("/metrics")
def metrics():
    return Response(content=generate_latest(), media_type=CONTENT_TYPE_LATEST)

@app.get("/items")
def list_items():
    REQUESTS.labels(method="GET", path="/items").inc()
    return []
```

**Links:** [prometheus_client](https://github.com/prometheus/client_python) · [PyPI](https://pypi.org/project/prometheus-client/)

### Logging estruturado — structlog

**O que resolve:** logs em JSON ou chave-valor, fáceis de indexar.

**Convênio:** adotar **structlog** **ou** `logging` padrão com formato JSON — **uma** convenção por serviço, não ambas misturadas sem critério.

**Exemplo mínimo:**

```python
import structlog

log = structlog.get_logger()

def handle_order(order_id: str) -> None:
    log.info("order_received", order_id=order_id)
```

*(Configurar `structlog.configure(...)` no arranque da app para saída JSON em produção.)*

**Links:** [structlog](https://www.structlog.org/) · [PyPI structlog](https://pypi.org/project/structlog/)

---

## Endurecimento da API

### slowapi

**O que resolve:** limitação de taxa (rate limiting) por IP, utilizador ou rota.

**Exemplo mínimo (FastAPI):**

```python
from slowapi import Limiter, _rate_limit_exceeded_handler
from slowapi.util import get_remote_address
from slowapi.errors import RateLimitExceeded
from fastapi import FastAPI, Request

limiter = Limiter(key_func=get_remote_address)
app = FastAPI()
app.state.limiter = limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

@app.get("/resource")
@limiter.limit("10/minute")
async def rate_limited_resource(request: Request):
    return {"ok": True}
```

**Links:** [slowapi](https://slowapi.readthedocs.io/) · [PyPI slowapi](https://pypi.org/project/slowapi/)

### Starlette (middlewares)

**O que resolve:** **CORS**, **TrustedHostMiddleware**, etc. O FastAPI herda do Starlette — configurar por ambiente (desenvolvimento vs produção).

**Exemplo mínimo (CORS):**

```python
from fastapi import FastAPI
from starlette.middleware.cors import CORSMiddleware

app = FastAPI()
app.add_middleware(
    CORSMiddleware,
    allow_origins=["https://app.example.com"],  # never "*" in production with credentials
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["*"],
)
```

**Links:** [Starlette middleware](https://www.starlette.io/middleware/)

---

## Testes e qualidade

| Ferramenta | Papel |
| ---------- | ----- |
| **pytest** | Execução de testes |
| **pytest-asyncio** | Testes `async def` |
| **pytest-cov** | Cobertura em CI |
| **httpx** `ASGITransport` ou **TestClient** | Chamadas à app sem porta real |
| **Ruff** | Lint e formatação (substitui várias ferramentas legadas) |
| **mypy** | Tipagem estática obrigatória no padrão orgânico |

**Exemplo pytest async:**

```python
import pytest

@pytest.mark.asyncio
async def test_health(client):
    response = await client.get("/health")
    assert response.status_code == 200
```

**Exemplo cliente HTTP in-process (httpx + ASGI — sem abrir porta):**

```python
import httpx
import pytest
from httpx import ASGITransport
from app.main import app

@pytest.fixture
async def client():
    transport = ASGITransport(app=app)
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as c:
        yield c
```

**Comandos típicos (CI / local):**

```bash
uv run pytest
uv run pytest --cov=src --cov-report=term-missing
uv run ruff check .
uv run ruff format .
uv run mypy src
```

**Links:** [pytest](https://docs.pytest.org/) · [mypy](https://mypy.readthedocs.io/) · [Ruff](https://docs.astral.sh/ruff/) · [PyPI pytest](https://pypi.org/project/pytest/) · [PyPI mypy](https://pypi.org/project/mypy/) · [PyPI ruff](https://pypi.org/project/ruff/)

---

## Nuvem AWS e e-mail (quando aplicável)

### boto3 (AWS)

**Exemplo mínimo (S3 — verificar se o *bucket* existe):**

```python
import boto3

s3 = boto3.client("s3", region_name="eu-frankfurt-1")
s3.head_bucket(Bucket="my-bucket")
```

*(Credenciais via env `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`, perfil IAM em runtime, ou role na instância — nunca no código.)*

### aiosmtplib (e-mail async)

**Exemplo mínimo:**

```python
import aiosmtplib
from email.message import EmailMessage

async def send_alert(to_addr: str) -> None:
    msg = EmailMessage()
    msg["From"] = "noreply@example.com"
    msg["To"] = to_addr
    msg["Subject"] = "Alert"
    msg.set_content("Plain text body.")
    await aiosmtplib.send(
        msg,
        hostname="smtp.example.com",
        port=587,
        username="smtp_user",
        password="***",
        start_tls=True,
    )
```

Para cargas AWS fortemente assíncronas, pode documentar-se **aioboto3** como extensão por serviço.

**Links:** [boto3](https://boto3.amazonaws.com/v1/documentation/api/latest/index.html) · [aiosmtplib](https://aiosmtplib.readthedocs.io/)

---

## Diagrama de consistência (visão geral)

```mermaid
flowchart LR
  client[Clients] --> fastapi[FastAPI]
  fastapi --> sqlalchemy[SQLAlchemy]
  sqlalchemy --> asyncpg[asyncpg]
  asyncpg --> pg[(PostgreSQL)]
  sqlalchemy --> asyncmy[asyncmy]
  asyncmy --> mysql[(MySQL_ou_MariaDB)]
  sqlalchemy --> oracledb_drv[oracledb]
  oracledb_drv --> oracledb[(Oracle_Database)]
  alembic[Alembic] --> sqlalchemy
  fastapi --> httpx[httpx]
  fastapi --> redis[(Redis)]
  fastapi --> otel[OpenTelemetry]
  celery[Celery] --> broker[(Redis_ou_RabbitMQ)]
  fastapi -.enqueue.-> celery
  kafkaCluster[(Kafka)] --> aiokafka[aiokafka]
  mongo[(MongoDB)] --> pymongo_lib[pymongo]
  ociSDK[oci_OCI_APIs]
  zbx[zabbix_utils_ou_httpx]
```

---

## Governança: propor uma nova biblioteca

1. **Abrir uma proposta** (RFC ou issue) com objetivo, alternativas já listadas aqui e impacto em segurança e operações.
2. **Evitar duplicação** de capacidades (ex.: segundo cliente HTTP além de **httpx**).
3. **Segurança e licenças:** revisão obrigatória para dependências que tratam credenciais, criptografia ou parsing de input externo.
4. Após aprovação, **atualizar este documento** e os templates de projeto (**`pyproject.toml`** / políticas de CI).

---

## Extensões fora do padrão global

**GraphQL**, **OpenSearch/Elasticsearch**, **SGBDs** não listados (além de PostgreSQL, MySQL/MariaDB e Oracle com os drivers acima), clientes Kafka que não sejam **aiokafka**, e outras stacks paralelas são **extensões por serviço**, exigindo justificativa e registo — não são padrão para todos os repositórios.

---

## Referências úteis

- [Python.org](https://www.python.org/)
- [PyPI](https://pypi.org/)
