# SOLID

Os cinco princípios **SOLID** orientam desenho de módulos e classes para facilitar **manutenção**, **extensão** e **testes**. Este texto usa Python com `typing` moderno. Para ferramentas do projeto, veja [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md). Exemplos de código: **inglês** — [convencoes-de-codigo.md](../convencoes-de-codigo.md).

Os princípios conectam-se a [DRY](dry.md), [Clean Code](clean-code.md) e, mais à frente, a [Clean Architecture](../02-arquitetura/clean-architecture.md) e [DDD](../02-arquitetura/ddd.md). São **heurísticas**, não uma checklist mecânica: o objetivo é reduzir o custo de mudança, não cumprir regras a qualquer preço.

---

## S — Single Responsibility Principle (SRP)

**Uma razão para mudar:** cada classe, função de nível módulo ou módulo coeso deve ter **uma** responsabilidade principal — no sentido de “um eixo de mudança”. Se alterar a política de desconto e alterar o formato do e-mail de notificação implicam editar a mesma unidade, o acoplamento é alto.

### Exemplo — responsabilidades misturadas (a evitar)

```python
class OrderService:
    def create_order(self, data: dict) -> None:
        ...

    def send_confirmation_email(self, order_id: str) -> None:
        ...

    def write_pdf_report(self, order_id: str) -> None:
        ...
```

Mudanças em regras de pedido, *template* de e-mail, biblioteca de PDF ou armazenamento de arquivos acabam **todas** na mesma classe. Os testes também sofrem: simular tudo de uma vez complica o *setup*.

### Exemplo — separação (preferível)

```python
class OrderService:
    def create_order(self, data: dict) -> str:
        ...


class OrderNotification:
    def send_confirmation(self, order_id: str) -> None:
        ...
```

O caso de uso (camada de aplicação) **orquestra** `OrderService`, `OrderNotification` e o serviço de relatórios sem fundir responsabilidades no mesmo tipo. Cada colaborador muda por razões distintas.

### SRP no limite do handler HTTP (contraexemplo comum)

```python
# Avoid: the endpoint knows SQL, rules, and SMTP at once.
@app.post("/orders")
def post_order(payload: dict, db: Session = Depends(get_db)) -> None:
    if payload["discount"] > 50:
        raise HTTPException(400, "Invalid discount")
    # ... 40 lines of ORM, email, etc.
```

O **mau cheiro** não é o tamanho do arquivo sozinho: é misturar **validação de política**, **persistência** e **canal** no mesmo lugar. Melhor: extrair validação e regra para o domínio, persistência para o repositório, notificação para um serviço dedicado. O *handler* só orquestra e mapeia erros de domínio para códigos HTTP.

---

## O — Open/Closed Principle (OCP)

Aberto para **extensão**, fechado para **modificação** frequente: novos comportamentos vêm de **novas implementações** (novas classes, novos módulos), em vez de editar o mesmo trecho com `if` em cadeia cada vez que o negócio adiciona um tipo.

### Exemplo — ramos de `if` (a evitar) vs estratégia (preferível)

**Evitar** quando a lista de modos cresce:

```python
def total_with_shipping(
    mode: str, subtotal: float, weight: float, zip_code: str
) -> float:
    if mode == "flat":
        return subtotal + 15.0
    if mode == "weight":
        return subtotal + 5.0 + weight * 2.0
    if mode == "free":
        return subtotal
    raise ValueError(f"Unknown shipping mode: {mode}")
```

Cada novo modo = editar a mesma função, com mais risco de quebrar o que já existia e de **repetir a suíte de testes** inteira.

**Preferível** — objetos intercambiáveis por trás de um contrato:

```python
from typing import Protocol


class ShippingCalculator(Protocol):
    def quote(self, weight_kg: float, zip_code: str) -> float: ...


class FlatRateShipping:
    def quote(self, weight_kg: float, zip_code: str) -> float:
        return 15.0


class WeightBasedShipping:
    def quote(self, weight_kg: float, zip_code: str) -> float:
        return 5.0 + weight_kg * 2.0


def total_with_shipping(
    calc: ShippingCalculator, subtotal: float, weight: float, zip_code: str
) -> float:
    return subtotal + calc.quote(weight, zip_code)
```

Novos modos = **novas classes** e composição (ou *registry*) na camada de configuração, sem editar `total_with_shipping`. Se só existir **uma** variante estável e sem previsão de extensão, NÃO é obrigatório generalizar: YAGNI.

---

## L — Liskov Substitution Principle (LSP)

Subtipos devem poder substituir os tipos base **sem quebrar** o programa. Em Python, assinaturas de métodos importam, mas **contratos comportamentais** (pré-condições, pós-condições, exceções) importam ainda mais.

### Exemplo — violação de expectativa (a evitar)

```python
class BlobStore:
    def put(self, key: str, data: bytes) -> None:
        ...


class ReadOnlyBlobStore(BlobStore):
    def put(self, key: str, data: bytes) -> None:
        raise RuntimeError("not allowed")
```

Quem recebe `BlobStore` e chama `put` não pode assinar um contrato útil: a subclasse nega a operação que a base promete.

### Abordagem preferível

- Não fazer de `ReadOnlyBlobStore` um subtipo de `BlobStore` com `put`. Em vez disso, **tipos e protocols separados** (`BlobReader`, `BlobWriter`) ou composição.

Isto liga-se a [ISP](#i--interface-segregation-principle-isp) e a modelos em que *read model* e *write model* são distintos (CQRS em casos avançados).

---

## I — Interface Segregation Principle (ISP)

Clientes não devem depender de métodos que **não usam**. Em Python, isso mapeia para **APIs mínimas** (`Protocol`) em vez de interfaces “gordas”.

### Exemplo — interfaces mínimas (preferível)

```python
from typing import Protocol


class OrderReader(Protocol):
    def get(self, id: str) -> dict: ...


class OrderWriter(Protocol):
    def save(self, order: dict) -> None: ...
```

Um serviço que só lê depende de `OrderReader`, não de um repositório com leitura, gravação, *delete*, listagens e export.

### “Interface gorda” (a evitar em novos desenhos)

```python
class BloatedOrderRepository(Protocol):
    def get(self, id: str) -> dict: ...
    def save(self, order: dict) -> None: ...
    def delete(self, id: str) -> None: ...
    def list_last_100(self) -> list[dict]: ...
    def export_csv(self, path: str) -> None: ...
    # ... more methods, each only for one client
```

---

## D — Dependency Inversion Principle (DIP)

Módulos de **alto nível** (regras de aplicação e domínio) **não** devem depender de detalhes de **baixo nível** (concretizações de BD, filas, HTTP, sistema de arquivos). **Ambos** dependem de **abstrações** (*ports*). Na prática: casos de uso recebem repositórios, *clock*, gerador de IDs por interfaces; SQLAlchemy e clientes de fila ficam em *adapters*.

### Exemplo — port na aplicação, adapter na infra (preferível)

```python
from typing import Protocol


class OrderRepository(Protocol):
    def get_by_id(self, id: str) -> dict | None: ...


class ConfirmOrder:
    def __init__(self, orders: OrderRepository) -> None:
        self._orders = orders

    def execute(self, id: str) -> None:
        ...

# Concrete implementation (SQLAlchemy, etc.) lives outside, injected at the edge.
```

### Antipadrão — alto nível a importar infraestrutura (a evitar)

```python
# confirm_order.py — domain/application (wrong) — hard-wired infra
from infra.sqlalchemy_repos import SqlOrderRepository  # concrete


class ConfirmOrder:
    def __init__(self) -> None:
        self._repo = SqlOrderRepository()
```

A inversão coloca a escolha do concreto na **raiz** da aplicação (*wiring*) ou num contêiner de dependências, não no meio do domínio.

---

## Resumo rápido

| Princípio | Pergunta |
| --------- | -------- |
| SRP | Esta unidade tem mais do que **uma** razão frequente para mudar? |
| OCP | Posso **estender** com tipos novos sem editar o núcleo em `if/elif`? |
| LSP | Uma subclasse ou implementação de Protocol **cumpre** o contrato do tipo? |
| ISP | Cada cliente depende só do mínimo que precisa? |
| DIP | O domínio depende de **abstrações**, não de módulos de infra? |

## Leitura seguinte

- [Clean Code](clean-code.md)
- [Padrões de projeto](padroes-de-projeto.md)
