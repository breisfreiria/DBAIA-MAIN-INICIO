# Guia condensado — handbook backend (Python)

**Propósito:** regras e contexto **autocontidos** para agentes ou LLM que implementam ou revisam backends nesta organização. Não há referências a outros arquivos do repositório; quem precisar de exemplos longos ou ADRs deve abrir o handbook completo no mesmo projeto.

---

## Idioma e convenções de código

- **Prosa** de documentação interna: **português (Brasil)**.
- **Código**, nomes (`def`, `class`, variáveis, módulos), **rotas HTTP**, chaves JSON, comentários e docstrings **dentro** de exemplos: **inglês**.
- **Mensagens** em `raise`, textos de log e strings de exemplo em código: **inglês**.
- **Pastas e pacotes** do serviço alinhados a camadas: **`domain/`**, **`application/`** (casos de uso, *ports* / `Protocol`), **`infrastructure/`** (*adapters*, ORM, clientes externos), **`web/`** ou **`api/`** (FastAPI, *routers*, DTOs Pydantic da borda). Evitar um único módulo gigante com HTTP + SQL + regra de negócio misturados.

---

## Projeto, dependências e reprodutibilidade

- Gestor padrão: **`uv`** com **`pyproject.toml`** e **`uv.lock`** versionado no Git.
- Fluxo típico: `uv sync`; executar ferramentas com `uv run` (ex.: `uv run pytest`, `uv run ruff check .`, `uv run mypy src`).
- Adicionar dependências: `uv add <pacote>`. Ferramentas pontuais sem instalar globalmente: **`uvx`**.
- Evitar fluxos só com `pip install` sem *lock* único quando o serviço adotou **uv**.
- **Configuração:** carregar ambiente com **`pydantic-settings`** (tipos e validação). Versionar **`.env.example`** (sem segredos); **`.env`** real fora do Git.

---

## Segurança e segredos (mínimo obrigatório)

- **Nunca** versionar `.env` com credenciais, chaves privadas PEM, *connection strings* com senha, *dumps* reais de banco, JSON de *service account* com chave.
- Segredos em CI/CD e produção: mecanismo da plataforma (secrets do provedor Git, Vault, *Parameter Store*, etc.), não embutidos em imagem Docker como `ARG` que permanece em camadas.
- Tokens opacos (*session*, *nonce*): módulo **`secrets`** da biblioteca padrão, não `random` para fins criptográficos.
- Antes de integrar: revisar `git diff`; onde fizer sentido, *scan* de segredos no CI.

---

## Integração contínua e qualidade (expectativa)

Ordem sugerida no pipeline (do mais barato ao mais caro):

1. Restaurar dependências (`uv sync` ou *cache* equivalente).
2. `ruff check` e `ruff format --check`.
3. `mypy` no pacote fonte (ajustar caminho, ex. `src/`).
4. `pytest` (e `pytest-cov` se a organização exigir limiar de cobertura).

Opcionais por maturidade: *scan* de segredos, *audit* de dependências vulneráveis, *smoke* com *compose*. Anti-padrão: só lint sem testes, ou só testes sem lint/tipagem.

---

## Testes — regras práticas

- **Pirâmide:** muitos testes **rápidos** sem rede/BD real no **domínio**; **alguns** de integração (SQL real, fila, contratos); **poucos** E2E para jornadas críticas. Pirâmide **invertida** (quase só E2E) é anti-padrão: *feedback* lento e *flakiness*.
- **Casos de uso:** injetar **ports** com **fakes** (ex.: repositório em memória com `dict`); **preferir** *fake* a **mock** que só verifica chamadas — o segundo quebra com refatoração inútil.
- **Domínio:** regras puras, sem I/O; nomes de teste descrevem **comportamento** (`test_order_cannot_confirm_twice`), não nome interno de método.
- **Async:** alinhar a **`pytest-asyncio`** quando o código sob teste é `async`.
- Se algo é **doloroso** de testar em unidade, suspeitar de dependência concreta no meio do fluxo (rever *ports* e *composition root*).

---

## Stack aprovado — decisões organizacionais fixas

| Decisão | Escolha |
| ------- | ------- |
| Filas e tarefas em *background* | **Celery**; broker **Redis** ou **RabbitMQ** (conforme o serviço) |
| Verificação estática de tipos | **mypy** |
| Tokens JWT | **PyJWT** — **não** usar **python-jose** em projetos novos |
| Autorização por políticas | **Apache Casbin** (pacote PyPI **`casbin`**) |
| Gestão de dependências | **uv** (`pyproject.toml` + `uv.lock`) |
| Cliente Kafka | **aiokafka** — **sem** **confluent-kafka** no padrão global |
| MongoDB | **pymongo** apenas (API *async* nativa a partir da **4.8**) |

---

## Stack aprovado — tabela por área

**Premissas:** para serviços expostos como **API HTTP**, preferir **assíncronos**: **FastAPI** + **SQLAlchemy 2** com **`AsyncSession`**. **PostgreSQL** é o sistema relacional **padrão**. **MySQL**, **MariaDB** e **Oracle Database** são permitidos quando produto ou legado exigirem — usar **apenas** os drivers abaixo; não introduzir drivers alternativos sem exceção formal.

**Distinção Oracle (erro comum):**

- **Oracle Database** (SQL, motor relacional): pacote **`oracledb`** com **SQLAlchemy**.
- **Oracle Cloud Infrastructure** (Object Storage, Compute, IAM, rede, etc.): SDK **`oci`**.

São produtos diferentes; o serviço pode usar só um ou ambos, e deve deixar explícito qual integração aplica.

| Área | Bibliotecas / ferramentas |
| ---- | ------------------------- |
| Projeto e ambiente | **uv**, **uvx**, `pyproject.toml`, `uv.lock` |
| API HTTP | **FastAPI**, **Uvicorn**, **Pydantic v2**, **pydantic-settings** |
| SQL e migrações | **SQLAlchemy 2.x**, **Alembic** |
| PostgreSQL | **asyncpg** (*async*), **psycopg** v3 (*sync*) |
| MySQL / MariaDB | **asyncmy** (*async*), **PyMySQL** (*sync*) |
| Oracle Database | **oracledb** |
| MongoDB | **pymongo** (≥ 4.8 se usar API *async* nativa) |
| Kafka | **aiokafka** |
| RabbitMQ (Celery ou AMQP direto) | Infra **RabbitMQ**; **aio-pika** / **pika** quando aplicável |
| Cache e filas | **redis**, **Celery** |
| Segurança | **passlib** + **bcrypt**, **PyJWT**, **Authlib**, **casbin** |
| HTTP cliente | **httpx** |
| OCI (nuvem Oracle) | **oci** |
| Zabbix | **zabbix_utils**, **PyZabbix** (legado), ou **httpx** + Pydantic |
| Observabilidade | **OpenTelemetry**, **prometheus-client**, **structlog** (ou convênio único com `logging` + JSON) |
| Borda API | **slowapi** (*rate limit*), *middlewares* **Starlette** |
| Testes e qualidade | **pytest**, **pytest-asyncio**, **pytest-cov**, **Ruff**, **mypy** |
| AWS / e-mail (quando aplicável) | **boto3** (opcional **aioboto3**), **aiosmtplib** |

### Governança de dependências (obrigatório para agentes)

- **Não** adicionar pacotes **fora** das tabelas deste guia nem trocar por “equivalente” sem processo formal da organização (revisão de segurança, licença, operação e duplicação de capacidades).
- Se a necessidade **não** estiver coberta: descrever o problema, alternativas consideradas e impacto; **parar** a implementação que depende da nova biblioteca até haver decisão explícita — não seguir em frente assumindo um pacote conveniente.

---

## Arquitetura e padrões que a organização aplica

- **Regra de dependência:** o pacote **`domain`** não importa FastAPI, SQLAlchemy, `httpx`, clientes de fila, JWT, etc. **Casos de uso** (`application`) dependem de **ports** (`typing.Protocol` ou ABC estável); **implementações** ficam em **`infrastructure`**. Instanciar adaptadores concretos só na **borda** ou *composition root* (ex.: funções `Depends` no FastAPI), nunca dentro do construtor do caso de uso com `SqlRepository()` fixo.
- **Repository:** interface orientada a **agregado** (`save`/`get` de `Order`, não “genérico” com dezenas de `get_by_coluna` expostos ao núcleo). Tipos ORM não aparecem em assinaturas de domínio.
- **Adapter:** toda integração externa (SDK, API legada) atrás de interface; mapear erros do fornecedor para exceções de domínio ou de aplicação **na fronteira do adapter**, não com `except SdkError` no meio do caso de uso.
- **Strategy / OCP:** políticas intercambiáveis (preço, frete, impostos) como implementações de um `Protocol`, em vez de cascatas longas de `if modo ==` no núcleo.
- **Eventos de domínio:** objetos imutáveis que descrevem um fato de negócio (`OrderPaid`, `StockReserved`). O agregado **registra** o evento; **publicar** em fila, *outbox* ou *bus* é responsabilidade da **aplicação** ou **infra** — o domínio não referencia nome de tópico Kafka, URL de *broker* nem cliente de mensageria.
- **DTO Pydantic:** na **borda** para *shape* (tipos, obrigatórios, formatos). **Regras de significado** (estado permitido, invariantes, políticas) ficam no **domínio** ou no **caso de uso**; não duplicar a mesma regra só no modelo HTTP.
- **Anti-padrões:** *God service* de domínio com e-mail e HTTP; **entidade anémica** (só dados, validação espalhada); pirâmide de testes **invertida** (quase só E2E); misturar **Oracle DB** com SDK **oci** mentalmente.

---

## Checklist — novo *endpoint* ou novo comando de aplicação

Seguir nesta ordem reduz atalhos perigosos (negócio na borda, ORM no domínio, auth esquecida).

1. **Contrato:** método HTTP, *path* (`/v1/...`), corpo/query de entrada e saída, lista de **códigos de resposta** possíveis.
2. **DTO de borda (Pydantic):** só **forma** (tipos, obrigatórios, formatos); **não** colocar política de negócio exclusivamente aqui.
3. **Autenticação:** validar token / sessão na **borda**; extrair identidade mínima (*subject*, *tenant*, escopos) para o caso de uso.
4. **Autorização:** **Casbin** (ou política definida) **antes** de executar o caso de uso; evitar autorização só “implícita” no SQL.
5. **Caso de uso:** um tipo com método claro (`execute` / `handle`) que orquestra **domínio** e **ports**; sem `Request` do framework nem *session* ORM dentro do método.
6. **Domínio:** invariantes e transições de estado; levantar exceções de negócio **significativas** (para mapear a HTTP depois).
7. **Persistência:** carregar/salvar **agregado** via repositório; transação alinhada ao caso de uso (ver secção *Dados e transações*).
8. **Eventos:** se o agregado gera eventos de domínio, **coletar após** persistência bem-sucedida e entregar ao mecanismo (*outbox* / fila) na aplicação ou infra — não publicar Kafka dentro do módulo de entidade.
9. **Resposta HTTP:** mapear sucesso e erros; corpo de erro **estruturado** (Problem Details); **correlation** / *request id* no log e de preferência propagado ao cliente em erro.
10. **Testes:** pelo menos um teste de **domínio** ou de **caso de uso** com *fake* que cubra o novo comportamento; integração só onde a fronteira é arriscada.

---

## Esqueletos mínimos (referência rápida)

Nomes ilustrativos; ajustar ao pacote real. Código em **inglês**.

**Port + caso de uso (application):**

```python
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
```

**Borda FastAPI — *wiring* só aqui:**

```python
from uuid import UUID

from fastapi import Depends, FastAPI

app = FastAPI()


def get_order_repository() -> OrderRepository:
    return SqlOrderRepository(...)  # infrastructure concrete type


@app.post("/v1/orders/{order_id}/confirm")
async def confirm_order(
    order_id: UUID,
    orders: OrderRepository = Depends(get_order_repository),
) -> None:
    await ConfirmOrder(orders).execute(order_id)
```

---

## Borda HTTP e API (expectativa pragmática)

- Recursos em URI com **substantivos** (ex. coleções no plural); versionamento comum por prefixo **`/v1/`**.
- Semântica REST pragmática: verbos e códigos HTTP previsíveis; **GET** não deve ter efeito de negócio observável além de observabilidade.
- **`POST`** com efeito financeiro ou criação sensível a *retry* deve suportar **`Idempotency-Key`** (política documentada e armazenamento do resultado).
- **Cliente HTTP de saída:** **httpx** com *timeouts* explícitos; em rotas *async*, não bloquear o *event loop* com I/O síncrono sem *thread pool*.

### Códigos HTTP e erros (guia rápido)

- **2xx:** sucesso — **`200`** com corpo; **`201 Created`** em criações (é comum incluir **`Location`**); **`204 No Content`** quando não há corpo.
- **`400 Bad Request`:** pedido malformado ou regra da **borda** que não é validação de campo (uso disciplinado; muitas APIs usam **`422`** para validação).
- **`401 Unauthorized`:** **sem identidade** válida (não autenticado).
- **`403 Forbidden`:** identidade válida mas **sem permissão** para a ação/recurso.
- **`404 Not Found`:** recurso inexistente **ou** invisível por política (evitar vazar existência de dados entre *tenants*).
- **`409 Conflict`:** conflito de **estado** (ex.: operação incompatível com o estado atual do agregado).
- **`422 Unprocessable Entity`:** falha de **validação estrutural** (campos, tipos) — convenção comum com FastAPI/Pydantic.
- **`429 Too Many Requests`:** *rate limiting* (**slowapi** ou *gateway*).
- **5xx:** falha **servidor**; **não** devolver *stack trace* em produção; correlacionar com **request / correlation id** nos logs.

**Anti-padrão:** sempre **`200 OK`** com `{"ok": false, "error": "..."}` — clientes, CDNs e alarmes deixam de distinguir sucesso, validação e falha.

**Formato de erro:** preferir **Problem Details** (RFC 7807): campos como `type`, `title`, `status`, `detail`, `instance` (URI do recurso ou do pedido).

---

## Autenticação e autorização (escolhas da stack)

- Fluxos **OAuth 2.0** / **OIDC** e clientes: **`Authlib`** quando aplicável ao desenho do serviço.
- Leitura e validação de **JWT** com **`PyJWT`** (incl. verificação com chaves assimétricas quando o IdP exige).
- Autorização fina por **política** (papéis, recursos, *tenant*): direção **`casbin`**; evitar dezenas de cópias de `if user.role ==` espalhadas pelo código.
- Validar identidade e extrair *claims* na **borda**; o **domínio** trabalha com primitivos e tipos de negócio, não com objetos `Request` crus.

---

## DDD tático (resumo executável)

- **Entidade:** identidade estável no tempo (*id*); invariantes e transições coerentes no modelo, não só estrutura de dados.
- **Value object:** imutável, comparável por valor, sem *id* próprio (dinheiro em centavos + moeda, não `float` solto).
- **Agregado:** cluster com **uma raiz**; alterações que quebram invariantes passam pela raiz; referências a outros agregados por *id*.
- **Serviço de domínio:** quando a regra **não** pertence naturalmente a uma única entidade/VO, mas ainda é pura regra de negócio — sem I/O nem framework.
- **Repositório (domínio):** abstrai persistência do **agregado**; implementação SQL/ORM fora do núcleo.

Conceitos gerais (**DRY**, **SOLID**, **Clean Code**, **pirâmide de testes**, leitura humana de nomes) aplicam-se como na literatura comum; o que acima lista são **âncoras** e **proibições** específicas desta organização.

---

## Dados e transações (caso de uso)

- Preferir **uma transação de aplicação** por comando que deve ser atômica: ou **commit** de todas as escrituras relacionadas ao caso de uso ou **rollback** — evitar estado “meio aplicado” sem desenho explícito.
- **Não** manter transação de BD aberta durante I/O lento externo (chamadas HTTP longas, filas) sem necessidade; isso aumenta contenção e risco de *timeout*.
- **Transactional outbox:** se “persistir agregado” e “publicar mensagem” devem ser consistentes, usar **outbox** na mesma transação que a escrita de domínio (ou padrão equivalente aprovado pela plataforma) — nunca assumir “commit + envio direto à fila” como atómico sem desenho.
- **Consumidores** de fila/*event bus*: tratar entrega **pelo menos uma vez**; implementar **idempotência** (*dedup* por chave de negócio, *upsert* idempotente, *ledger* de processados).

---

## Mensageria, consistência e operação (alto nível)

- Publicação confiável de eventos após persistência: padrão **transactional outbox** (evitar “commitou no banco e falhou a fila” sem reconciliação). Consumidores devem ser **idempotentes** (*dedup*, chaves naturais).
- **Celery** para trabalho *background*; escolher **Redis** ou **RabbitMQ** como *broker* conforme o serviço e a operação.
- **Retries** para chamadas externas: *backoff* e *jitter*; evitar *retry storm* sem limite.
- Revisões de API: considerar **OWASP API Security** como *checklist* além de “ter OAuth”.

---

## Observabilidade (mínimo)

- Preferir **logs estruturados** (campos estáveis, chaves em inglês nos exemplos) em vez de apenas *strings* livres.
- **OpenTelemetry** / **prometheus-client** / **structlog** conforme o mapa; instrumentação automática de FastAPI/httpx deve alinhar ao padrão da plataforma.
- Não logar dados sensíveis ou redigir (tokens, senhas, PII desnecessária).
