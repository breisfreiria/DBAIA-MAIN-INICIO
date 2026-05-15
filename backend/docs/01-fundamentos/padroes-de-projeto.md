# Padrões de projeto (backend Python)

Padrões de projeto são **soluções recorrentes** a problemas de *design* (modelagem) — **não** dogmas. Exemplos de código: **inglês** — [convencoes-de-codigo.md](../convencoes-de-codigo.md).

Use quando a comunicação da equipe, a clareza do nome e a evolução do código (novos modos, novos integradores) justificam a estrutura. Complementam [SOLID](solid.md) e surgem com frequência em [DDD](../02-arquitetura/ddd.md) e *ports and adapters*.

Não confundir “aplicar padrão” com “adicionar complexidade”: **YAGNI** (You Ain’t Gonna Need It) aplica-se — uma única variante simples e estável muitas vezes fica clara com uma função e `if` legível, sem fábrica nem hierarquia.

## Strategy (estratégia)

**Problema:** variar um algoritmo (preços, *shipping*, normalização) sem acumular `if` / `elif` em cascata num único ponto.

**Python:** `Protocol` (structural subtyping) ou classes com interface comum; composição a partir de configuração ou *registry*.

```python
from typing import Protocol


class PricingPolicy(Protocol):
    def price(self, cost: float) -> float: ...


class FixedMargin:
    def __init__(self, margin_pct: float) -> None:
        self._margin = margin_pct

    def price(self, cost: float) -> float:
        return cost * (1 + self._margin / 100)


def quote(cost: float, policy: PricingPolicy) -> float:
    return policy.price(cost)
```

### O que evitar

- Uma `mode: str` e *match* de strings **dentro** de `quote` para **cada** variante acoplada a um único módulo — aí o [Open/Closed](solid.md#o--openclosed-principle-ocp) aponta para Strategy (ou *registry*).

**Quando não usar:** uma única variante estável e sem previsão de extensão — a extração adiciona arquivos e indireção sem pagar dívida que ainda não existe.

## Factory (fábrica)

**Problema:** centralizar a **criação** de objetos cujo construtor ou tipo concreto depende de configuração, *feature flags* ou *runtime*.

### Exemplo simples

```python
def create_repository(kind: str):
    if kind == "memory":
        return InMemoryRepo()
    if kind == "sql":
        return SqlRepo()
    raise ValueError(f"unknown repository kind: {kind}")
```

### *Registry* (melhor que `if` longo quando a lista cresce)

```python
from typing import Callable


def create_repository(
    kind: str, registry: dict[str, Callable[[], object]]
) -> object:
    try:
        factory = registry[kind]
    except KeyError as e:
        raise ValueError(f"unknown repository kind: {kind}") from e
    return factory()
```

Novos tipos = nova entrada no `registry` na *composition root*.

**O que evitar:** fábrica global importada *em todo lugar* — preferir passar a instância já criada (injeção).

## Repository

**Problema:** o domínio e os casos de uso não devem depender de detalhe SQL ou de um ORM; persistência fica **atrás** de um contrato orientado a agregados.

```python
from typing import Protocol


class OrderRepository(Protocol):
    def save(self, order: dict) -> None: ...
    def get_by_id(self, id: str) -> dict | None: ...
```

### O que evitar

- **Tipos ORM** (`OrderORM`, `Row`) a aparecer em assinaturas de **domínio** ou casos de uso — o repositório traduz entre persistência e agregado; ver [DDD — repositórios](../02-arquitetura/ddd.md).
- **Repositório genérico** com dezenas de `get_by_*` expostos ao núcleo — vira fachada SQL disfarçada.

## Adapter

**Problema:** integrar **interface externa** (API legada, SDK) com o **modelo interno** sem contagiar o domínio.

```python
class ExternalPaymentAdapter:
    def __init__(self, sdk_client) -> None:
        self._sdk = sdk_client

    def charge_cents(self, amount_cents: int, reference: str) -> str:
        return self._sdk.charge(amount=amount_cents / 100, ref=reference)
```

Mapear erros do SDK para exceções de domínio na fronteira, não `except SdkTimeout` no meio do caso de uso.

### Contraexemplo — SDK no caso de uso (a evitar)

```python
# Caso de uso acoplado ao detalhe do integrador
def capture_payment(amount_cents: int, sdk: ExternalSdk) -> str:
    return sdk.charge(amount=amount_cents / 100, ref="…")  # troca de SDK mexe no fluxo de negócio
```

Preferir depender de um **port** (`PaymentGateway.charge_cents`) e implementar o *adapter* na infra.

## Decorator (comportamento transversal)

**Problema:** adicionar logging, métricas, *retry* ou *cache* sem duplicar *boilerplate*.

```python
from collections.abc import Callable
from typing import TypeVar

F = TypeVar("F", bound=Callable[..., object])


def log_call(fn: F) -> F:
    def wrapper(*args: object, **kwargs: object) -> object:
        print(f"calling {fn.__name__}")
        return fn(*args, **kwargs)

    return wrapper  # type: ignore[return-value]


@log_call
def add(a: int, b: int) -> int:
    return a + b
```

### O que evitar

Pilhas de decoradores que alteram assinaturas, engolem exceções ou tornam difícil saber **o contrato** da função subjacente — preferir um número pequeno de camadas explícitas ou *middleware* na borda (FastAPI) para HTTP.

## Template method e hooks (mencionado de leve)

**Problema:** um fluxo em **muitas** etapas é igual em quase tudo, exceto em um ou dois passos. Em OOP, a classe base define o esqueleto e subclasses *override*; em Python, funções de ordem superior ou *hooks* com `Protocol` cumprem o mesmo com composição.

```python
from collections.abc import Callable


def run_pipeline(
    load: Callable[[], dict],
    transform: Callable[[dict], dict],
    save: Callable[[dict], None],
) -> None:
    data = load()
    save(transform(data))
```

`transform` é o *hook* trocável; o esqueleto `run_pipeline` permanece estável.

## Observer / eventos (visão mínima)

**Problema:** vários interessados reagem a um evento (*order paid*) sem o núcleo listar dependências. Em aplicações, isso mapeia para *bus* de domínio, fila ou tabela *outbox* — [eventos de domínio no DDD](../02-arquitetura/ddd.md).

```python
from dataclasses import dataclass
from typing import Protocol


@dataclass(frozen=True)
class OrderPaid:
    order_id: str


class OrderPaidHandler(Protocol):
    def __call__(self, event: OrderPaid) -> None: ...


def dispatch(event: OrderPaid, handlers: list[OrderPaidHandler]) -> None:
    for handle in handlers:
        handle(event)
```

O agregado emite `OrderPaid`; a **lista** de *handlers* (ou um *bus*) vive na aplicação ou infra — o domínio não importa e-mail nem fila.

## Resumo

| Padrão | Uso típico | Sinal de que não precisa ainda |
| ------ | ---------- | ------------------------------ |
| Strategy | Algoritmos intercambiáveis, extensão sem editar o núcleo | Um único caminho, sem previsão de variação |
| Factory / *registry* | Criação condicionada a configuração; evitar *new* espalhado | Um `SqlRepo()` na raiz, sem variação |
| Repository | Persistência atrás de interface de domínio | *CRUD* de protótipo sem regras — não force DDD cedo demais |
| Adapter | Fronteira com sistemas externos; tradução de modelos/erros | Cliente idêntico ao seu modelo interno |
| Decorator / middleware | Comportamento transversal (observabilidade, segurança) | Uma função, um log — *YAGNI* |

## Leitura seguinte

- [DDD](../02-arquitetura/ddd.md)
- [Clean Architecture](../02-arquitetura/clean-architecture.md)
