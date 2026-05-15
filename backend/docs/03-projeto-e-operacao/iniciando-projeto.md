# Iniciando um projeto

Ao criar um novo serviço backend em Python, alinhar **estrutura de pastas**, **dependências** e **convenções** ao [mapa de bibliotecas](../bibliotecas-python-aprovadas.md) e à [Clean Architecture](../02-arquitetura/clean-architecture.md). **Código e nomes técnicos em inglês** nos exemplos e no repositório — [convencoes-de-codigo.md](../convencoes-de-codigo.md). O objetivo é reduzir surpresa e manter a **regra de dependência** (domínio sem frameworks) desde o dia um.

## Gestão de dependências

- **uv** com `pyproject.toml` e **`uv.lock`** versionado (builds reprodutíveis em CI e local).
- Comandos típicos: `uv sync`, `uv run pytest`, `uv add <pacote>`.

Exemplo mínimo de arranque (adaptar nomes):

```bash
uv init --package my-api
cd my-api
uv add fastapi uvicorn[standard] pydantic-settings
```

### O que evitar

| Evitar | Preferir |
| ------ | -------- |
| `pip install` solto no README sem `uv.lock` | Instruções com `uv sync` + `uv run` |
| Múltiplos arquivos de requisitos (`requirements.txt` + `dev.txt`) **sem** lock único, quando a equipe adotou **uv** | Um fluxo: `pyproject.toml` + `uv.lock` |

## Estrutura de pastas (sugestão)

Organizar por **camadas** ou **módulos de domínio**, não só por “tudo o que é API numa pasta e tudo o que é DB noutra” sem ligação ao negócio:

```text
src/
  my_service/
    domain/           # entidades, VOs, regras puras
    application/    # casos de uso, ports, orquestração
    infrastructure/ # ORM, filas, e-mail, adapters
    web/              # FastAPI, routers, Depends, DTOs de API
    main.py
tests/
    domain/
    application/
    web/
```

**Anti-padrão comum:** um único `api.py` com mil linhas, ORM e regra de desconto no mesmo arquivo — dificulta testes e viola SRP; ver [SOLID](../01-fundamentos/solid.md) e [Clean Architecture](../02-arquitetura/clean-architecture.md).

Ajustar à convenção da equipe; o que importa é **saber onde procurar** `domain`, `application`, `infrastructure` e a camada HTTP (`web` ou `api`).

## Configuração (env)

- **pydantic-settings** para carregar variáveis de ambiente com **tipos** e validação — detalhe no mapa de bibliotecas.
- Arquivo **`.env.example`** (sem segredos) no repositório, listando chaves necessárias; o `.env` real fica fora do Git.

```text
# .env.example (versionado)
DATABASE_URL=postgresql+asyncpg://user:pass@localhost:5432/db
LOG_LEVEL=info
# SECRET_KEY=  # definir só no ambiente / secret manager
```

Nunca versionar `.env` com passwords — [seguranca-e-segredos.md](seguranca-e-segredos.md).

## Testes desde o início

- Diretório `tests/` espelhando o pacote (`tests/domain/...`, `tests/web/...`) ou agrupado por contexto, conforme a equipe.
- **pytest** e **pytest-asyncio** para código `async` (FastAPI).
- Um teste mínimo no *scaffold* (ex.: *health* da app) força o CI a existir cedo; ver [testes](../01-fundamentos/testes.md).

## Documentação no repositório

- **README:** como subir com `uv`, variáveis obrigatórias, URL local e *troubleshooting* curto.
- **ADRs** para decisões com impacto (BD, *messaging*, auth) — [ci-revisao-documentacao.md](ci-revisao-documentacao.md).

## Resumo

| Tema | Ação mínima |
| ---- | ----------- |
| Dependências | `uv`, lockfile, scripts documentados |
| Pastas | `domain` / `application` / `infrastructure` / `web` (ou `api`) |
| Config | *Settings* tipados, `.env.example` |
| Testes | `tests/` + pytest desde o início |
| Doc | README + ADR quando fizer diferença |

## Leitura seguinte

- [Dependências e ferramentas](dependencias-e-ferramentas.md)
- [Controle de versão](controle-de-versao.md)
