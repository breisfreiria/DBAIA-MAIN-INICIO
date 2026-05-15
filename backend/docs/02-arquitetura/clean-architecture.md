# Clean Architecture

**Clean Architecture** (e variantes **hexagonais** / *ports and adapters*) organiza o software em **camadas** com uma **regra de dependência** central: o código de mais alto nível (domínio, casos de uso) **não depende** de detalhes (framework, BD, filas, e-mail). Os detalhes **se adaptam** às abstrações definidas no interior. Exemplos de código: **inglês** — [convencoes-de-codigo.md](../convencoes-de-codigo.md).

Assumimos [DDD tático](ddd.md) e [SOLID](../01-fundamentos/solid.md), em especial o **princípio de inversão de dependência (DIP)**. Stack de referência: [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md).

O benefício prático: **trocar** a base de dados, o fornecedor de e-mail ou o framework web **sem** reescrever regras de negócio; e **testar** o domínio e os casos de uso com dependências *fake* (ver [testes](../01-fundamentos/testes.md)).

Nomes de pastas e de pacotes em **inglês** (`domain`, `application`, `infrastructure`, `web`) — [convencoes-de-codigo.md](../convencoes-de-codigo.md) e [iniciando-projeto.md](../03-projeto-e-operacao/iniciando-projeto.md).

## Regra de dependência

- **Domain:** entidades, VOs, invariantes, regras puras — **sem** imports de FastAPI, SQLAlchemy, `httpx`, etc.
- **Application (casos de uso):** orquestra o domínio e fala com o mundo através de **ports** (interfaces: repositórios, relógio, publicador de eventos, validador de tokens).
- **Infrastructure:** *implementa* esses *ports* (repositório SQL, cliente SMTP/HTTP, *consumer* de fila).
- **Borda (API / *delivery*):** rotas HTTP (FastAPI), *workers*, tarefas agendadas.

```text
[ FastAPI / HTTP ]  →  [ application ]  →  [ domain ]
        ↑                        ↑
        └──── infrastructure (SQL, httpx, OTel) ────┘
```

*As setas de **dependência** (imports, tipos) apontam para **dentro**.*

## Ports e adapters

- **Port** — o que a aplicação **precisa**: `Protocol` com nomes estáveis, ex.: `OrderRepository`, `Clock`, `EmailGateway`, `TokenValidator`.
- **Adapter** — implementação concreta: `SqlAlchemyOrderRepository`, `SmtpEmailGateway`, `PyJwtTokenValidator`.

### Exemplo — caso de uso com port injetado (preferir)

```python
from typing import Protocol
from uuid import UUID


class OrderRepository(Protocol):
    def get(self, id: UUID) -> dict | None: ...


class ConfirmOrder:
    def __init__(self, orders: OrderRepository) -> None:
        self._orders = orders

    def execute(self, id: UUID) -> None:
        order = self._orders.get(id)
        if order is None:
            raise ValueError("Order not found")
        # domain rules and persistence delegated…
```

Testes: um `FakeOrderRepository` com `dict`; sem *patch* a SQLAlchemy.

### Antipadrão (a evitar) — o caso de uso importa infra

```python
# "domain" (wrong) — hard-wired infra
from sqlalchemy.orm import Session
from db.models import OrderORM


def confirm(id: UUID, db: Session) -> None:
    row = db.query(OrderORM).get(id)  # forces DB in tests; couples domain to ORM
```

Aqui, **cada** alteração de persistência mexe no fluxo de negócio.

## Composition root (raiz de composição)

O *wiring* — qual implementação concreta satisfaz qual *port* — acontece em **um lugar só** (`container.py`, `main.py`, *factory* de dependências do FastAPI). Não deixe `ConfirmOrder` instanciar `SqlOrderRepository()` *dentro* do construtor.

### Exemplo — *wiring* na borda (FastAPI, ilustrativo)

Só a **raiz de composição** escolhe o adaptador concreto; o caso de uso recebe o *port* já resolvido.

```python
from uuid import UUID

from fastapi import Depends, FastAPI

app = FastAPI()


# Illustrative names — align with your modules
def get_order_repository() -> OrderRepository:
    return SqlOrderRepository(session_factory())


@app.post("/v1/orders/{order_id}/confirm")
def confirm_order(
    order_id: UUID,
    orders: OrderRepository = Depends(get_order_repository),
) -> None:
    ConfirmOrder(orders).execute(order_id)
```

## Frameworks na borda

O caso de uso recebe primitivos / tipos de domínio / DTOs de aplicação estáveis, **não** o objeto `Request` com query params crus.

- **Bom fluxo:** `Body` Pydantic → valida forma → mapear para comando de aplicação → `execute()` → mapear resultado ou exceção a HTTP.
- **Evitar:** `if body["qty"]` *dentro* do *router* a substituir regras de domínio.

## Onde fica o que

| Layer | O que costuma ter | O que evitar… |
| ----- | ----------------- | ------------- |
| Domain | Entidades, VOs, invariantes, domain services, eventos | Importar `fastapi`, `sqlalchemy`, `jwt` |
| Application | Casos de uso, *ports*, DTOs de orquestração, transação de aplicação | Conhecer detalhe de tabela, URL de SMTP |
| Infrastructure | ORM, migrações, clientes HTTP, *adapters* de fila, JWKS | Regras do tipo “if order is paid, cannot …” (isso é domínio) |
| API / web | Rotas, *middleware*, serialização, códigos HTTP, CORS, *rate limit* | *Fat controller* com centenas de linhas de negócio |

## DTOs na borda vs no domínio

**Pydantic** na borda: ótimo para contrato de API e validação *estrutural*. O **significado** da regra é validado no **domínio** ou no caso de uso — ver [DRY](../01-fundamentos/dry.md) quando regras divergem por canal.

## Leitura seguinte

- [APIs REST — boas práticas](apis-rest-boas-praticas.md)
- [Autenticação e autorização](autenticacao-e-autorizacao.md)
- [Integrando fundamentos e arquitetura](integrando-fundamentos-e-arquitetura.md)
