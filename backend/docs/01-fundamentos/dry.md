# DRY — Don't Repeat Yourself

Este capítulo assume familiaridade básica com Python. Para o stack e ferramentas aprovadas no ecossistema, consulte [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md).

**Convenção:** exemplos de código em **inglês** (nomes e mensagens); texto explicativo em **português** — [convencoes-de-codigo.md](../convencoes-de-codigo.md).

## O que DRY significa na prática

**DRY** pede que cada pedaço de conhecimento tenha **uma representação única e inequívoca** no sistema. Quando a mesma regra de negócio ou a mesma decisão aparece em vários lugares, qualquer mudança obriga a rastrear todas as cópias — com risco de inconsistência e bugs. O inimigo real é a **duplicação acidental**: duas (ou mais) implementações que *deveriam* estar alinhadas e acabam divergindo.

DRY **não** significa “nunca repetir texto nem linhas de código”. Há diferença entre **duplicação de conhecimento** (ruim, em geral) e **duplicação de código mecânica** (por vezes aceitável) quando a intenção é diferente ou o futuro de cada ponto do código é incerto. Repetição superficial pode ser aceitável se:

- **duas coisas parecidas evoluem por caminhos diferentes** (ex.: validação de email no *signup* vs. *batch import*, com regras que logo divergem);
- extrair para um único lugar tornaria o código **mais difícil de ler** ou **mais acoplado** do que duas funções pequenas independentes;
- estiver em **testes** e a duplicação tornar o exemplo mais óbvio para o leitor (ver a seção [Repetir para clarear em testes](#repetir-para-clarear-em-testes) abaixo).

### Exemplo 1 — Duplicação acidental (a evitar)

Duas funções repetem a mesma regra: “desconto máximo de 50%”.

```python
def price_for_sale_line(price: float, discount_pct: float) -> float:
    if discount_pct > 50:
        raise ValueError("Discount above policy limit")
    return price * (1 - discount_pct / 100)


def price_for_quote_line(price: float, discount_pct: float) -> float:
    if discount_pct > 50:
        raise ValueError("Discount above policy limit")
    return price * (1 - discount_pct / 100)
```

Se a regra mudar para 40% com exceções regionais, há dois trechos a alterar, dois conjuntos de testes a revisar, e a probabilidade de ajustar um e esquecer o outro.

### Exemplo 2 — Extração com critério (preferível)

Uma função (ou módulo) que **nomeia** a regra e a constante de política:

```python
MAX_DISCOUNT_PCT = 50.0


def apply_discount(price: float, discount_pct: float) -> float:
    if discount_pct > MAX_DISCOUNT_PCT:
        raise ValueError("Discount above policy limit")
    return price * (1 - discount_pct / 100)
```

*Sales* e *quotes* passam a chamar a mesma função (ou, se tiverem políticas *realmente* distintas, encapsulam cada política em outro lugar — ver abaixo).

### Exemplo 3 — Números mágicos espalhados (a evitar)

O mesmo “conhecimento” (limite, unidade, significado de um literal) escondido em vários arquivos:

```python
# module_a.py
if tax_rate > 23:
    ...


# module_b.py
tax = base * 0.23
```

Aqui a duplicação **não** é só a constante: é a **decisão** “23 = default VAT rate”. Prefira **uma constante nomeada** (ou configuração) e, se a regra for de domínio, um único ponto do código que a interprete.

```python
DEFAULT_VAT_RATE = 0.23
```

(Valores fiscais reais vêm muitas vezes de configuração ou tabela, não de literais; o ponto DRY aplica-se à **regra** de onde vem o valor, não a espalhar a interpretação.)

### Exemplo 4 — Mesma validação em dois *entrypoints* (a evitar)

*HTTP* e *importação em lote* repetem o limite sem partilhar a função:

```python
# router
if payload["discount"] > 50:
    raise HTTPException(400, "Invalid discount")


# batch_import.py
if row.discount > 50:
    raise BatchImportError("Invalid discount")
```

**Preferível:** `apply_discount` (ou `validate_discount_policy`) chamado por ambos, e mapear exceções para HTTP/csv no *adapter* — uma regra, vários canais.

### Contraexemplo — DRY excessivo (o que *não* fazer)

Forçar uma única função genérica `process_entity(kind, data)` com `if kind == "A"` / `elif kind == "B"` costuma gerar **acoplamento** e violar o **Open/Closed Principle** (ver [SOLID](solid.md)): cada tipo novo mexe no mesmo ramo, aumenta o risco de regressão e piora a legibilidade. Às vezes **duas funções com nomes explícitos** (`register_user`, `register_invite`) são mais saudáveis que uma “superfunção DRY”.

Sinais de alerta: parâmetros `mode: str`, `is_xxx: bool` em cascata, ou funções cujo **nome** já não consegue resumir o que fazem porque fazem coisas demais.

## Repetir para clarear em testes

Em **testes**, WET (Write Everything Twice, ou “um pouco de repetição”) é por vezes preferível a abstrações que escondam o *arrange* e o *assert*. Um teste longo, mas com setup explícito, pode ser mais fácil de manter do que cinco testes que compartilham *fixtures* genéricas opacas. O DRY aplica-se a **regras de produção** com prioridade; em testes, priorize **clareza e diagnóstico** — sem duplicar regras de negócio em vários lugares *fora* dos testes.

## Regra local — “a terceira vez paga a abstração”

Uma heurística comum: a primeira vez **escreve** de forma direta; a segunda, tolera a duplicação; na **terceira** ocorrência semelhante, extraia. Não é lei: evita abstrair cedo demais (YAGNI) e tolera deixar coisas separadas se os casos ainda estão em descoberta.

## Relação com capítulos seguintes

- **SOLID** e **Clean Code** ajudam a decidir *onde* colocar a única representação da regra.
- Em **DDD**, regras de domínio devem viver no núcleo (entidades, agregados, serviços de domínio), não espalhadas em *handlers* HTTP.

## Resumo

| Faça | Evite |
| ---- | ----- |
| Centralizar regras de negócio e constantes de política com nomes explícitos | Copiar a mesma validação em cada endpoint “por ser rápido” |
| Nomear funções que encapsulam a regra única; documentar a origem de políticas sensíveis (compliance) | Abstrações genéricas só para “não repetir linhas” e que acumulam `if/elif` |
| Reavaliar extrações quando surgir a *terceira* variante real | DRY a todo o custo em testes, se a abstração obscurecer a falha |

## Leitura seguinte

- [SOLID](solid.md)
- [Clean Code](clean-code.md)
