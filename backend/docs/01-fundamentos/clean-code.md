# Clean Code

Princípios de **código limpo** melhoram legibilidade e reduzem regressões. Complementam [DRY](dry.md) e [SOLID](solid.md). Ferramentas de formatação e análise estática (Ruff, mypy) estão em [qualidade-estatica-ruff-mypy.md](../03-projeto-e-operacao/qualidade-estatica-ruff-mypy.md).

**Convenção deste handbook:** a prosa está em **português**; **nomes, comentários em exemplos e mensagens** nos *snippets* estão em **inglês** — ver [convencoes-de-codigo.md](../convencoes-de-codigo.md).

O objetivo é que leitores **entendam o comportamento** com o mínimo de surpresas: nomes honestos, funções com um propósito claro, fluxo legível e erros que **falham com mensagem útil** em vez de estados ambíguos.

## Nomes

- Preferir **nomes que expliquem intenção**, não `x`, `data`, `tmp` sem contexto.
- Funções são **verbos** ou frases verbais (`calculate_total`, `register_user`); classes são **substantivos** ou **substantivo + papel** (`OrderRepository`, não `OrderManager` genérico).
- Evitar **sufixos vazios** (`Data`, `Info`, `Handler`) sem acrescentar significado; evitar **abreviações** usadas só na equipe e que quem vê o código de fora não entende.

### Exemplo — fraco vs melhor

```python
# Weak — contract and units missing
def proc(u, d):
    if d > 50:
        raise ValueError("bad")
    return u * (1 - d / 100)


# Better — intent and units in names and message
def apply_discount(unit_price: float, discount_percent: float) -> float:
    if discount_percent > 50:
        raise ValueError("Discount above allowed limit")
    return unit_price * (1 - discount_percent / 100)
```

## Funções pequenas e um nível de abstração

Cada função deve fazer **uma coisa** perceptível ao ler o nome. Se o corpo mistura “validar + persistir + notificar”, considere extrair. “Um nível de abstração” significa: ou se detalha *como* se soma e valida, ou se orquestra chamadas de alto nível — não os dois misturados no mesmo bloco longo.

### Exemplo — um nível por função

```python
def calculate_line_total(lines: list[tuple[float, int]]) -> float:
    return sum(unit_price * qty for unit_price, qty in lines)


def ensure_order_not_empty(lines: list[tuple[float, int]]) -> None:
    if not lines:
        raise ValueError("Order has no line items")


def register_order(lines: list[tuple[float, int]]) -> float:
    ensure_order_not_empty(lines)
    return calculate_line_total(lines)
```

### Guardas e retornos antecipados (a preferir à escada de `if`)

**Evitar** aninhar lógica até o “caminho feliz” ficar à direita:

```python
def process(order: dict) -> None:
    if order:
        if order.get("items"):
            # ... 20 lines ...
            pass
        else:
            raise ValueError("No line items")
    else:
        raise ValueError("Invalid order")
```

**Preferir** validar e falhar cedo; o corpo principal fica plano:

```python
def process(order: dict) -> None:
    if not order:
        raise ValueError("Invalid order")
    items = order.get("items")
    if not items:
        raise ValueError("No line items")
    # ... main path ...
```

### Parâmetros booleanos e “modo” (*code smell* comum)

```python
# Avoid — meaning is unclear without reading the body
def export_rows(rows: list[dict], as_csv: bool) -> None:
    ...
```

**Preferível:** duas funções com nomes claros (`export_csv`, `export_json`) ou um parâmetro enum / literal tipado (`Literal["csv", "json"]`) se o conjunto de formatos for estável e compartilhado entre *callers*.

## Constantes e magia

Troque **números e strings mágicas** repetidos por **constantes nomeadas** no módulo ou configuração — o *porquê* do valor fica explícito e a alteração é um só sítio (cruza com [DRY](dry.md)).

```python
# Policy: discounts above this threshold need manager approval (compliance)
MAX_DISCOUNT_WITHOUT_APPROVAL_PCT = 50.0
```

## Comentários

- Comente **o porquê**, não o óbvio (decisões de negócio, limites legais, *workarounds* de bibliotecas).
- Código legível reduz comentários longos; comentários que repetem o código **mentem** quando o código muda e o comentário não.

## Erros e exceções

- **Falhar cedo** com exceções claras quando o contrato é violado, em vez de devolver `None` de forma opaca quando o chamador **sempre** precisa de um valor.
- Distinguir **erros de programação** (`ValueError`, `TypeError`, violações de invariante) de **regras de domínio** (exceções de domínio específicas, quando o projeto as adotar). Não usar exceções para **fluxo normal** (ex.: “não encontrado” em *query* pode ser `None` ou `Result` explícito — a equipe precisa de uma convenção clara).

### Exemplo — contrato explícito

```python
def line_at(lines: list[str], index: int) -> str:
    if index < 0 or index >= len(lines):
        raise IndexError("Index out of range")
    return lines[index]
```

### Contraexemplo — `None` ambíguo (a evitar quando o erro é excepcional)

```python
def get_user_by_id(repo: object, user_id: str) -> dict | None:
    # If the caller skips `if user is None`, the bug shows up later.
    ...


def send_email(user_id: str) -> None:
    user = get_user_by_id(repo, user_id)
    email = user["email"]  # possible TypeError — worse than failing at the source
```

Se “o usuário tem de existir” for pré-condição, falhe cedo (exceção de domínio ou `ValueError` claro) em vez de propagar `None` em silêncio.

## Formatação e consistência

- Uma convenção de estilo por repositório (Ruff format, etc.); PRs não discutem gosto pessoal — seguem a ferramenta.
- Imports agrupados (stdlib, terceiros, locais) e **dependências cíclicas** evitadas (reorganizar módulos, protocols).

## Estrutura de pacotes (inglês)

Ao partir o serviço por camadas, prefira **nomes de pasta em inglês** (`domain`, `application`, `infrastructure`, `web` ou `api`) — alinha revisões, *onboarding* e o resto do ecossistema. Ver [convencoes-de-codigo.md](../convencoes-de-codigo.md) e [iniciando um projeto](../03-projeto-e-operacao/iniciando-projeto.md).

## Efeitos colaterais e testabilidade

Funções com **entradas e saídas explícitas** (parâmetros e retornos) são mais fáceis de testar do que funções que leem *globals* ou alteram estado oculto. Isto reforça [SOLID](solid.md) (injeção) e o capítulo de [testes](testes.md).

## Leitura seguinte

- [Testes](testes.md)
- [Padrões de projeto](padroes-de-projeto.md)
