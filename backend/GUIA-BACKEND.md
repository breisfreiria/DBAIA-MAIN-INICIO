# Guia de Backend (Python) — CCM Tecnologia

> Fonte: Constituição de Engenharia — https://www.notion.so/ped-ccm/Constitui-o-34c30363c1c480eebb66da48c28dcab5

---

## Idioma e Convenções de Código

- **Prosa** de documentação interna: **português (Brasil)**.
- **Código**, nomes (`def`, `class`, variáveis, módulos), **rotas HTTP**, chaves JSON, comentários e docstrings: **inglês**.
- **Mensagens** em `raise`, textos de log e strings de exemplo: **inglês**.

### Estrutura de Pastas

```
domain/          # Entidades, value objects, regras de negócio puras
application/     # Casos de uso, ports (typing.Protocol)
infrastructure/  # Adapters, ORM, clientes externos
web/ ou api/     # FastAPI, routers, DTOs Pydantic da borda
```

---

## Projeto, Dependências e Reprodutibilidade

- Gestor padrão: **`uv`** com `pyproject.toml` e `uv.lock` versionado no Git.
- Fluxo típico: `uv sync`; executar com `uv run`; adicionar com `uv add <pacote>`.
- Ferramentas pontuais sem instalar globalmente: **`uvx`**.
- **Nunca usar `pip install`** sem lock único quando o serviço adotou `uv`.
- **Configuração:** carregar ambiente com **`pydantic-settings`**. Versionar **`.env.example`** (sem segredos); **`.env`** real fora do Git.

---

## Segurança e Segredos (Mínimo Obrigatório)

- **Nunca** versionar `.env` com credenciais, chaves privadas PEM, connection strings com senha, dumps reais de banco, JSON de service account com chave.
- Segredos em CI/CD e produção: mecanismo da plataforma (secrets do provedor Git, Vault, Parameter Store), não embutidos em imagem Docker.
- Tokens opacos: módulo **`secrets`** da biblioteca padrão, não `random` para fins criptográficos.

---

## Stack Aprovado — Decisões Organizacionais Fixas

| Decisão | Escolha |
|---|---|
| Filas e tarefas em background | **Celery**; broker **Redis** ou **RabbitMQ** |
| Verificação estática de tipos | **mypy** |
| Tokens JWT | **PyJWT** — não usar **python-jose** em projetos novos |
| Autorização por políticas | **Apache Casbin** (`casbin`) |
| Gestão de dependências | **uv** |
| Cliente Kafka | **aiokafka** — sem confluent-kafka no padrão global |
| MongoDB | **pymongo** (≥ 4.8 para API async nativa) |

---

## Stack por Área

**Premissas:** para APIs HTTP, preferir assíncronos: **FastAPI** + **SQLAlchemy 2** com `AsyncSession`. **PostgreSQL** é o sistema relacional padrão.

| Área | Bibliotecas / ferramentas |
|---|---|
| Projeto e ambiente | uv, uvx, pyproject.toml, uv.lock |
| API HTTP | FastAPI, Uvicorn, Pydantic v2, pydantic-settings |
| SQL e migrações | SQLAlchemy 2.x, Alembic |
| PostgreSQL | asyncpg (async), psycopg v3 (sync) |
| MySQL / MariaDB | asyncmy (async), PyMySQL (sync) |
| Oracle Database | oracledb |
| MongoDB | pymongo (≥ 4.8) |
| Kafka | aiokafka |
| RabbitMQ | aio-pika / pika |
| Cache e filas | redis, Celery |
| Segurança | passlib + bcrypt, PyJWT, Authlib, casbin |
| HTTP cliente | httpx |
| Cloud AWS | boto3 |
| Cloud OCI | oci |
| Observabilidade | OpenTelemetry, prometheus-client, structlog |
| Rate limit | slowapi |
| Testes e qualidade | pytest, pytest-asyncio, pytest-cov, Ruff, mypy |

> **Governança:** Não adicionar pacotes fora dessas tabelas sem processo formal. Se a necessidade não estiver coberta, descrever o problema, parar a implementação e aguardar decisão explícita.

---

## Arquitetura e Padrões

- **Regra de dependência:** o pacote `domain` não importa FastAPI, SQLAlchemy, httpx, clientes de fila, JWT.
- **Casos de uso** (`application`) dependem de **ports** (`typing.Protocol`). Implementações ficam em `infrastructure`.
- **Repository:** interface orientada a agregado (`save`/`get`), não getters genéricos por coluna. Tipos ORM não aparecem em assinaturas de domínio.
- **Adapter:** toda integração externa atrás de interface; mapear erros do fornecedor para exceções de domínio **na fronteira do adapter**.
- **DTO Pydantic:** na borda para shape. Regras de negócio ficam no domínio, não no modelo HTTP.

### Esqueleto Mínimo

```python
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

---

## Checklist — Novo Endpoint ou Comando de Aplicação

1. **Contrato:** método HTTP, path (`/v1/...`), corpo/query de entrada e saída, lista de códigos de resposta.
2. **DTO de borda (Pydantic):** só forma — não colocar política de negócio aqui.
3. **Autenticação:** validar token na borda; extrair identidade mínima para o caso de uso.
4. **Autorização:** **Casbin** antes de executar o caso de uso.
5. **Caso de uso:** um tipo com método claro (`execute`/`handle`); sem `Request` do framework.
6. **Domínio:** invariantes e transições de estado; exceções de negócio significativas.
7. **Persistência:** carregar/salvar agregado via repositório.
8. **Eventos:** coletar após persistência bem-sucedida e entregar ao mecanismo na aplicação ou infra.
9. **Resposta HTTP:** mapear sucesso e erros; corpo de erro estruturado (Problem Details, RFC 7807).
10. **Testes:** ao menos um teste de domínio ou caso de uso com fake.

---

## Códigos HTTP e Erros (Guia Rápido)

| Código | Uso |
|---|---|
| `200` | Sucesso com corpo |
| `201 Created` | Criação bem-sucedida (incluir `Location`) |
| `204 No Content` | Sucesso sem corpo |
| `400 Bad Request` | Pedido malformado (uso disciplinado) |
| `401 Unauthorized` | Sem identidade válida (não autenticado) |
| `403 Forbidden` | Identidade válida mas sem permissão |
| `404 Not Found` | Recurso inexistente ou invisível por política |
| `409 Conflict` | Conflito de estado do agregado |
| `422 Unprocessable Entity` | Falha de validação estrutural (FastAPI/Pydantic) |
| `429 Too Many Requests` | Rate limiting |
| `5xx` | Falha no servidor — nunca expor stack trace |

**Anti-padrão:** sempre `200 OK` com `{"ok": false, "error": "..."}`.

**Formato de erro:** preferir **Problem Details** (RFC 7807): `type`, `title`, `status`, `detail`, `instance`.

---

## Testes — Regras Práticas

- **Pirâmide:** muitos testes rápidos sem rede/BD no domínio; alguns de integração; poucos E2E.
- **Prefira fakes** a mocks que só verificam chamadas — o segundo quebra com refatoração inútil.
- Nomes de teste descrevem **comportamento**: `test_order_cannot_confirm_twice`.
- **Async:** alinhar a `pytest-asyncio`.

---

## Integração Contínua e Qualidade

Ordem sugerida no pipeline:

1. `uv sync`
2. `ruff check` e `ruff format --check`
3. `mypy` no pacote fonte
4. `pytest` (e `pytest-cov` se exigir limiar de cobertura)

---

## Observabilidade

- Preferir **logs estruturados** (campos estáveis, chaves em inglês).
- **OpenTelemetry** / **prometheus-client** / **structlog** conforme o mapa da plataforma.
- Não logar dados sensíveis (tokens, senhas, PII).
