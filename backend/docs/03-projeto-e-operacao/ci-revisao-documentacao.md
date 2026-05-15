# CI, revisão e documentação

Integração contínua (CI) garante que alterações passam por **lint**, **tipagem** e **testes** **antes** de integrar na *branch* principal. A **revisão humana** acrescenta contexto de **negócio**, **segurança** e consistência de **API**. Este capítulo liga o *pipeline* de ferramentas ao processo da equipe; detalhe de Ruff/mypy está em [qualidade-estatica-ruff-mypy.md](qualidade-estatica-ruff-mypy.md).

## Pipeline mínimo sugerido

Ordem típica (falha cedo, do mais barato para o mais caro):

1. `uv sync` (ou *cache* de dependências restaurado).
2. `uv run ruff check .` e `uv run ruff format --check .`
3. `uv run mypy src` (ajustar caminho do pacote).
4. `uv run pytest` (cobertura com `pytest-cov` se a org exigir *threshold*).

*Opcionais* por maturidade: *scan* de segredos, *audit* de dependências (*pip-audit* / *uv* equivalente), *smoke* com *docker compose*.

**Anti-padrão:** só correr testes e não *lint* — a dívida de estilo e *imports* explode; ou o contrário, só *lint* sem testes, e o comportamento quebra.

## Revisão de código — checklist

| Área | Perguntas |
| ---- | --------- |
| Legibilidade | Nomes, funções pequenas, fluxo fácil de seguir? [Clean Code](../01-fundamentos/clean-code.md) |
| Testes | Novos comportamentos cobertos? *Edge cases*? |
| Segurança | Segredos, validação de entrada, *authn/authz*? [seguranca-e-segredos](seguranca-e-segredos.md) |
| Observabilidade | Logs úteis e seguros? Métricas / *traces* onde o incidente *dói*? [observabilidade](observabilidade-e-logging-estruturado.md) |
| Arquitetura | Regras no domínio? *Ports* respeitados? [Clean Architecture](../02-arquitetura/clean-architecture.md) |
| Dados e migrações | Alembic / schema alinhado? *Rollback* pensado? |

**Na revisão, evitar:** aprovar por cansaço; *nitpicks* infinitos sem prioridade; e mudar o *design* inteiro fora do âmbito do PR sem *issue* aberta (alinhe com a equipe).

## ADRs (Architecture Decision Records)

Decisões que **travam** o produto a longo prazo (nova BD, *broker* de filas, estratégia de *cache*, *multi-tenancy*) devem ter um **ADR** curto: **contexto**, **decisão**, **consequências** (positivas e negativas). Isto acelera *onboarding* e evita reabrir o mesmo debate a cada mês.

Estrutura mínima (exemplo):

```text
# ADR 0001 — Escolha de fila (RabbitMQ)

## Status: Aceite

## Contexto
Necessidade de publicar eventos de domínio com garantias X…

## Decisão
Adotar RabbitMQ com padrão outbox (ver serviço Y).

## Consequências
+ Filas conhecidas da ops
- Mais um componente a monitorizar
```

## Documentação no repositório

- **README:** como subir, variáveis, portas, *healthcheck*, contato da equipe dona do serviço.
- **Este handbook** e o [mapa de bibliotecas](../bibliotecas-python-aprovadas.md) como referência viva; apontar no README com um link.
- Changelog ou notas de release, se o produto tiver *release* rígido.

## Leitura seguinte

- [Observabilidade e logging estruturado](observabilidade-e-logging-estruturado.md)
- [Operação e plataforma (fase 2)](operacao-e-plataforma.md)
