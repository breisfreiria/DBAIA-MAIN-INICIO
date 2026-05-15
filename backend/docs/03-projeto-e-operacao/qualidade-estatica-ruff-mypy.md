# Qualidade estática — Ruff e mypy

**Ruff** cobre **lint** e **formatação**, concentrando o que antes eram várias ferramentas. **mypy** verifica **tipos estáticos**, alinhado ao padrão da organização. Papéis e versões estão no mapa em [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md) (seção “Testes e qualidade”).

## Ruff

### Check (lint)

Analisa o código segundo regras em `pyproject.toml` (ou `ruff.toml`).

```bash
uv run ruff check .
```

Correção automática quando suportado:

```bash
uv run ruff check . --fix
```

### Format (formatação)

Normaliza estilo (papel semelhante ao *Black* no ecossistema Ruff).

```bash
uv run ruff format .
```

Verificar sem escrever (CI):

```bash
uv run ruff format --check .
```

### Boas práticas e armadilhas

- Alinhar **regras** ao *template* interno; `per-file-ignores` com **comentário** no arquivo ou no `pyproject` a explicar o *porquê* (testes, *stubs*, *legacy*).
- Correr **localmente** antes do *push*; o CI deve **espelhar** a mesma configuração — evita “no meu PC passou”.
- **Evitar** desligar regras globalmente (`ignore = ["E501", …]`) por preguiça; prefira corrigir ou *ignorar* pontualmente com justificação.

| Situação | Abordagem |
| -------- | --------- |
| Linha longa legítima (URL, string) | Quebrar string, variável intermédia, ou *ignore* pontual nessa linha |
| Código *legacy* a migrar | `per-file-ignores` no caminho, com tarefa/ticket de dívida |

## mypy

```bash
uv run mypy src
```

Ajuste `src` (ou `src/minha_api`) ao pacote do serviço.

### Progressão sugerida

- Começar por **domínio** e **aplicação** (maior retorno em contratos e [DIP](../01-fundamentos/solid.md)).
- Aumentar *strictness* com calma (`strict_optional`, `no_implicit_optional`, …) — a equipe precisa de tempo para corrigir erros sem *silenciar* tudo com `Any`.

### Pydantic e modelos na borda

Com **Pydantic v2**, seguir a documentação mypy e *plugins* se o projeto os usar. **Evitar** `Any` em contratos HTTP públicos sem necessidade; na borda, tipos explícitos documentam o contrato e ajudam revisão.

**Anti-padrão:** `# type: ignore` no arquivo inteiro para “fazer o CI passar” — mascara problemas reais; prefira *scope* mínimo ou corrigir o tipo.

## Pipeline sugerido (local e CI)

Ordem típica (falha cedo, do mais barato para o mais caro):

```bash
uv sync
uv run ruff check .
uv run ruff format --check .
uv run mypy src
uv run pytest
```

Cobertura com `pytest-cov` conforme a política do repositório e o mapa de bibliotecas.

## Ligação com SOLID e Clean Code

- Tipos nos **ports** reforçam o contrato e o **Dependency Inversion**.
- Ruff ajuda a manter imports limpos, complexidade controlada e estilo consistente — alinha a [Clean Code](../01-fundamentos/clean-code.md).

## Pre-commit (opcional)

*Hooks* locais a correr Ruff (e, se a equipe quiser, mypy) antes do commit reduzem ruído no CI. **Regra:** a mesma versão/flags que no *pipeline* remoto, senão gera conflito de “passou o hook e falhou o GitHub Actions”.

## Leitura seguinte

- [Observabilidade e logging estruturado](observabilidade-e-logging-estruturado.md)
- [CI, revisão e documentação](ci-revisao-documentacao.md)
