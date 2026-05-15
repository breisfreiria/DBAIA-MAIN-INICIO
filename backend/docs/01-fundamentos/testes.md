# Testes

Testes automatizados reduzem regressões e documentam **comportamento** esperado (não *implementação*). Este capítulo alinha-se à pirâmide de testes e ao acrônimo **FIRST** (Fast, Independent, Repeatable, Self-validating, Timely). Ferramentas: **pytest**, **pytest-asyncio**, **pytest-cov** conforme [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md). Exemplos de código: **inglês** — [convencoes-de-codigo.md](../convencoes-de-codigo.md).

Bons testes dão **feedback rápido** (CI e `pytest` local) e **confiança** para refatorar: se o *design* for difícil de testar, muitas vezes o sinal é acoplamento excessivo (ver [SOLID](solid.md) e [Clean Code](clean-code.md)).

## Pirâmide de testes

- **Muitos** testes de **unidade** — rápidos, sem rede nem base de dados real, focados em regras e lógica com dependências injetáveis.
- **Alguns** testes de **integração** — verificam composição com BD, filas, APIs reais (ou *testcontainers*), contratos e migrações.
- **Poucos** testes **end-to-end** — percorrem o sistema como o usuário faria, lentos, mais frágeis (dados, *timing*, *flakiness*).

A base larga (unidade) mantém ciclos curtos; o topo (e2e) **confirma** fluxos críticos sem duplicar tudo a esse nível.

**Heurística:** se um bug pudesse ser pego com um teste de unidade barato, use-o; use integração para **fronteiras** (serialização, SQL, autenticação) e e2e para **jornadas** de alto valor e regressões de integração entre equipes.

**Pirâmide invertida (anti-padrão):** quase só testes E2E ou de UI, com poucos testes de unidade — *feedback* lento, mais *flakiness* e manutenção cara. Vale empurrar regras e invariantes para testes rápidos no núcleo e reservar E2E para poucos fluxos críticos.

## Testes de unidade — exemplo mínimo

Regra pura de domínio, sem I/O — fácil de ler e de falhar de forma clara.

```python
# order.py
def line_totals(prices: list[float], quantities: list[int]) -> float:
    if len(prices) != len(quantities):
        raise ValueError("prices and quantities must have the same length")
    return sum(p * q for p, q in zip(prices, quantities, strict=True))
```

```python
# test_order.py
import pytest

from order import line_totals


def test_line_totals_basic() -> None:
    assert line_totals([10.0, 5.0], [2, 3]) == 35.0


def test_line_totals_mismatched_lengths() -> None:
    with pytest.raises(ValueError):
        line_totals([1.0], [1, 2])
```

### Nomes de teste e intenção

Nomes descrevem o **comportamento** (`test_line_totals_rejects_mismatched_lengths`), não o método interno. Isto alinha com [Clean Code](clean-code.md).

### Parametrização — casos múltiplos sem repetição de *boilerplate*

```python
import pytest

from order import line_totals


@pytest.mark.parametrize(
    ("prices", "quantities", "expected"),
    [
        ([10.0, 5.0], [2, 3], 35.0),
        ([0.0], [10], 0.0),
    ],
)
def test_line_totals_parametrized(
    prices: list[float], quantities: list[int], expected: float
) -> None:
    assert line_totals(prices, quantities) == expected
```

## Doubles: stub, fake, mock

- **Stub** — resposta fixa; não verifica interações.
- **Fake** — implementação simplificada em memória (ex.: repositório com `dict`).
- **Mock** (ou *spy*) — verifica chamadas; útil em **fronteiras** — **não** como substituto de *design* claro.

### Exemplo — fake de repositório (preferir quando possível)

```python
from typing import Protocol


class UserRepository(Protocol):
    def by_email(self, email: str) -> dict | None: ...


class FakeUserRepo:
    def __init__(self, data: dict[str, dict]) -> None:
        self._data = data

    def by_email(self, email: str) -> dict | None:
        return self._data.get(email)


def email_taken(repo: UserRepository, email: str) -> bool:
    return repo.by_email(email) is not None


def test_email_taken() -> None:
    repo = FakeUserRepo({"a@b.com": {"id": "1"}})
    assert email_taken(repo, "a@b.com") is True
    assert email_taken(repo, "x@y.com") is False
```

### O que evitar em excesso

```python
# Warning: the test only checks *how* it was called, not a useful outcome
def test_process(mocker) -> None:
    svc = mocker.Mock()
    process(1, notifications=svc)
    svc.send.assert_called_once()  # brittle if the method is renamed
```

## Testes assíncronos

Com FastAPI e código `async`, usar **pytest-asyncio** (ver mapa de bibliotecas).

```python
import pytest


@pytest.mark.asyncio
async def test_example_async() -> None:
    result = await async_function()
    assert result == 1
```

## Propriedades de bons testes (alinhado a FIRST)

| Propriedade | Significado |
| ----------- | ----------- |
| Rápidos | Unidade em milissegundos; evitar `sleep` e timeouts longos; integração ainda “razoável” |
| Independentes | Ordem e paralelismo não importam; sem estado global sujo entre testes |
| Repetíveis | Sem dependência de hora atual, rede aberta ou dados aleatórios sem *seed* |
| Autoverificáveis | `assert` explícito; nada de “olhar o log manualmente” no CI |
| Oportunos (Timely) | Escrever testes junto com a correção ou antes (TDD quando a equipe adota) |

**Maus cheiros:** dependência da ordem de execução no arquivo de teste; *fixture* compartilhada no disco; `time.sleep(2)` em vez de sincronizar no gatilho certo; *assert* no texto exato de uma *stack trace*.

## Testes e arquitetura

Código com **Dependency Inversion** (interfaces injetadas) permite trocar repositórios reais por fakes em testes — ver [SOLID](solid.md) e [Clean Architecture](../02-arquitetura/clean-architecture.md). Testes de unidade vivem junto do domínio; testes de integração podem viver em `tests/integration/`.

## Leitura seguinte

- [Padrões de projeto](padroes-de-projeto.md)
- [DDD](../02-arquitetura/ddd.md)
