# DDD tático (Domain-Driven Design)

**DDD tático** foca em modelar o domínio com **entidades**, **value objects** (VOs), **agregados**, **repositórios** e **serviços de domínio**, e em usar **linguagem ubíqua** e **eventos de domínio** onde trazem clareza. Complementa [SOLID](../01-fundamentos/solid.md) e [padrões de projeto](../01-fundamentos/padroes-de-projeto.md). Exemplos de código: **inglês** — [convencoes-de-codigo.md](../convencoes-de-codigo.md).

Para persistência e APIs, alinhar com [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md) (SQLAlchemy, FastAPI, Pydantic).

DDD tático **não** exige “microserviços” nem *event sourcing*; em muitos monolitos, o ganho imediato é **onde** vivem as regras e **como** o código fala a língua do negócio.

## Linguagem ubíqua

Time de produto, domínio e engenharia alinham nos **mesmos termos** (no negócio: *pedido*, *estorno*; no código em inglês: `Order`, `Refund`, etc., desde que a equipe mapeie de forma explícita). Código, testes, tickets e reuniões evitam sinônimos perigosos (três nomes diferentes para o mesmo conceito).

| Evitar | Preferir |
| ------ | -------- |
| `process_usr_data` sem vocabulário de negócio | Nomes de casos de uso e métodos alinhados ao domínio (`confirm_order`, `apply_commercial_discount`) |
| “CRUD” genérico no núcleo quando o ato de negócio tem nome | Verbos que o negócio reconhece (`issue_invoice` vs `PUT /invoices`) |

A linguagem ubíqua é viva: quando o negócio muda o termo, o código acompanha (refatoração de nomes, sem duplicar conceitos).

## Entidades

**Entidades** têm **identidade** estável (ex.: `Order` com o mesmo `id` ao longo de alterações de estado). Duas entidades com o mesmo *id* são o *mesmo* pedido, mesmo que outros atributos mudem.

### Exemplo — identidade e mutação controlada

```python
from dataclasses import dataclass, field
from uuid import UUID, uuid4


@dataclass
class Order:
    id: UUID = field(default_factory=uuid4)
    lines: list[tuple[str, int, float]] = field(default_factory=list)  # sku, qty, unit price

    def add_line(self, sku: str, quantity: int, unit_price: float) -> None:
        if quantity <= 0:
            raise ValueError("Invalid quantity")
        self.lines.append((sku, quantity, unit_price))
```

A entidade concentra **invariantes** e operações coerentes com `Order` — em vez de espalhar dicionários e validação em cinco *handlers* HTTP.

### Contraexemplo — “entidade anémica” (a evitar)

Se `Order` for só `dataclass` de dados e toda a lógica viver em funções `def validate_order(order: Order): ...` espalhadas, o **modelo** não protege o domínio: qualquer parte do código pode colocar o pedido em estado inválido.

## Value Objects (VOs)

**VOs** são definidos **só pelo valor**; imutáveis, comparáveis por conteúdo, sem *identidade* própria.

### Exemplo — dinheiro (bom candidato a VO)

```python
from dataclasses import dataclass


@dataclass(frozen=True)
class Money:
    cents: int
    currency: str = "BRL"

    def __post_init__(self) -> None:
        if self.cents < 0:
            raise ValueError("Amount cannot be negative")

    def add(self, other: "Money") -> "Money":
        if self.currency != other.currency:
            raise ValueError("Currency mismatch")
        return Money(self.cents + other.cents, self.currency)
```

### Contraexemplo — dinheiro como `float` ou VO mutável (a evitar)

Somar valores monetários com **`float`** esconde erros de arredondamento; VOs **mutáveis** (`self.cents += n` num objeto compartilhado) permitem que dois caminhos do código alterem o mesmo valor sem passar por um método que valide moeda ou sinal. Preferir inteiros em unidade mínima (centavos) ou `Decimal` com política explícita — e **congelar** o VO.

## Agregados

Um **agregado** é um *cluster* de entidades e VOs, com **uma raiz** (entidade) como única entrada para alterações. Invariantes críticos mantêm-se **dentro** do agregado; o resto do sistema referencia **outros agregados** por *id*.

```python
from dataclasses import dataclass
from uuid import UUID


@dataclass
class LineItem:
    sku: str
    quantity: int


@dataclass
class Order:  # aggregate root
    id: UUID
    _lines: list[LineItem]

    def total_items(self) -> int:
        return sum(line.quantity for line in self._lines)
```

### Antipadrão (a evitar)

Carregar e alterar `LineItem` fora de `Order` quando a regra de negócio exige “tudo a passar pela raiz” — cria *invariantes* partidos. Se a equipe *precisa* de *queries* por item, o *design* de leitura (CQRS) fica para outra discussão.

## Repositórios

**Repositório** abstrai **persistência** em torno de **agregados** (não tabelas expostas como API do domínio).

```python
from typing import Protocol


class OrderRepository(Protocol):
    def get(self, id: UUID) -> Order | None: ...
    def save(self, order: Order) -> None: ...
```

A implementação (SQLAlchemy, etc.) vive fora; em testes, [fakes](../01-fundamentos/testes.md) em memória.

### Contraexemplo — repositório genérico (a evitar)

Um “repositório” que expõe `get_by_*` para cada coluna ou devolve linhas ORM **acopla** o domínio ao modelo físico e convida a lógica de negócio a espalhar-se por *queries* ad hoc.

```python
# Evitar como contrato do núcleo: fuga para o persistence model
class GenericEntityRepository(Protocol):
    def query(self) -> object: ...  # chain SQLAlchemy-style from domain callers
    def get_by_status(self, status: str) -> list[object]: ...
```

Preferir interfaces como `OrderRepository` orientadas ao **agregado** e traduzir critérios de leitura em **casos de uso** ou camada de infra, não em API genérica para o domínio.

## Serviços de domínio

Quando a operação **não** cabe claramente numa entidade/VO, mas ainda **é regra de negócio**, usa-se **serviço de domínio** — sem virar *God service*.

### Exemplo — política que atravessa várias linhas (sem dono natural)

Desconto **percentual** com **teto** aplicado ao carrinho inteiro é regra de negócio; atribuir o teto a uma única linha distorce o modelo. O serviço centraliza o cálculo; as linhas continuam a expor o subtotal.

```python
from dataclasses import dataclass


@dataclass(frozen=True)
class LineTotals:
    sku: str
    subtotal_cents: int


class CartDiscountPolicy:
    def __init__(self, percent: int, max_discount_cents: int) -> None:
        self._percent = percent
        self._max_discount_cents = max_discount_cents

    def total_discount_cents(self, lines: list[LineTotals]) -> int:
        raw = sum(line.subtotal_cents * self._percent // 100 for line in lines)
        return min(raw, self._max_discount_cents)
```

### Contraexemplo — *God service* (a evitar)

Uma classe `OrderDomainService` que **confirma** pedido, **envia** e-mail, **chama** HTTP de *anti-fraude* e **grava** na base mistura domínio com infra e torna testes lentos e frágeis. Manter o serviço de domínio **puro**; e-mail, HTTP e persistência ficam em **casos de uso** e **adaptadores**.

## Eventos de domínio

Algo **relevante** para o negócio aconteceu (`OrderPaid`, `StockReserved`). O domínio **registra** o fato (imutável, passado de sentido); **publicar** na fila, *outbox* ou bus é responsabilidade da infra ou da aplicação — ver [operacao-e-plataforma.md](../03-projeto-e-operacao/operacao-e-plataforma.md).

### Exemplo — fato de negócio levantado pelo agregado

```python
from dataclasses import dataclass, field
from datetime import datetime
from uuid import UUID, uuid4


@dataclass(frozen=True)
class OrderPaid:
    order_id: UUID
    paid_at: datetime
    amount_cents: int


@dataclass
class Order:
    id: UUID = field(default_factory=uuid4)
    _paid: bool = False
    _domain_events: list[object] = field(default_factory=list)

    def mark_paid(self, paid_at: datetime, amount_cents: int) -> None:
        if self._paid:
            raise ValueError("Order already paid")
        if amount_cents <= 0:
            raise ValueError("Invalid amount")
        self._paid = True
        self._domain_events.append(OrderPaid(self.id, paid_at, amount_cents))

    def collect_events(self) -> list[object]:
        out = list(self._domain_events)
        self._domain_events.clear()
        return out
```

O caso de uso chama `collect_events()` após `save` e entrega os eventos ao mecanismo de mensagens (ex.: *outbox*) — sem importar Kafka no módulo do agregado.

### Contraexemplo — “evento” de integração no núcleo (a evitar)

Modelos do tipo `KafkaOrderPublished(topic: str, partition_key: str)` **no domínio** amarram o negócio a um *broker* e a um formato de entrega. O domínio deve falar em **`OrderPaid`**; traduzir para tópico/partição é trabalho de infra.

## Relação com Clean Architecture

O **núcleo** (entidades, VOs, serviços puros) **não** importa frameworks. Camadas externas **adaptam** o mundo técnico ao domínio — ver [clean-architecture.md](clean-architecture.md).

## Resumo

| Construto | Pergunta-chave |
| --------- | -------------- |
| Entidade | Há **identidade** e ciclo de vida? |
| VO | Só o **valor** importa, imutável? |
| Agregado | Onde fecham as **invariantes**? Quem é a **raiz**? |
| Repositório | Persisto **agregados**, não o acesso cru ao banco, na linguagem do domínio? |
| Serviço de domínio | A regra não coube numa entidade sem *forçar*? |
| Evento | O negócio precisa **reagir** ou auditar o fato? |

## Leitura seguinte

- [Clean Architecture](clean-architecture.md)
- [APIs REST — boas práticas](apis-rest-boas-praticas.md)
