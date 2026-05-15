# Controle de versão

Git é a fonte de verdade do código. Boas práticas reduzem conflitos, facilitam **revisão** e permitem **reverter** e **bisectar** com segurança. Este capítulo é sobre fluxo de trabalho; a ligação com CI está em [ci-revisao-documentacao.md](ci-revisao-documentacao.md) e [qualidade-estatica-ruff-mypy.md](qualidade-estatica-ruff-mypy.md).

## Política de branches

A equipe deve escolher e **documentar** um modelo, por exemplo:

- **Trunk-based:** *branches* curtas sobre `main` / `master`, integração frequente, *feature flags* quando precisar de código “a meio”.
- **Gitflow (clássico):** `develop` para integração contínua, `feature/*`, `release/*`, `hotfix/*` — útil quando há releases rígidos e vários ambientes.

O essencial é **consistência** e todos saberem **onde** integrar, **quem** aprova *merge* e se usa **squash** ou não.

| Sinal de problema | O que fazer |
| ----------------- | ----------- |
| *Branches* vivem semanas e acumulam dezenas de commits desconectados | Integrar `main` com frequência; partir trabalho em PRs menores |
| Cada pessoa inventa o prefixo de branch | Convenção no README ou `CONTRIBUTING` (`feature/`, `fix/`, …) |

## Commits

- **Atómicos:** um commit = uma unidade lógica que faria sentido reverter sozinha (quando possível).
- **Mensagem clara:** imperativo no título em português ou inglês (mas **consistente** no repositório), corpo com *contexto* se não for óbvio.

Exemplo de mensagem com corpo:

```text
Adiciona caso de uso ConfirmarPedido

Inclui testes com repositório em memória e port de domínio.
Ref: ABC-123
```

**Evitar:** `fix`, `wip`, `ajustes` sem dizer o quê; commits gigantes com cinco *features* misturadas.

## Pull / merge requests

- **Pequenos:** revêem-se melhor, menos conflito, feedback mais cedo.
- **Descrição:** objetivo, como testar, *screenshots* se for UI, referência a issue/ticket, riscos conhecidos.
- Alinhar com a equipe: exige-se **1 aprovação**? *CODEOWNERS* em pastas críticas?

**Anti-padrão:** PR a “sujar” a `main` com CI vermelho “que se resolve depois” — o *merge* deveria significar “está pronto para integração”, salvo exceção explícita.

## Conflitos e integração

- Trazer a base (`main`/`develop`) **para a sua branch** com frequência — menos dor no fim.
- Resolver conflitos lendo a **intenção** do código, não só a apagar `<<<<<<<` ao calhas.
- Em equipes que usam *rebase* interativo, alinhar regras (quem rebase, quando) para não reescrever história compartilhada sem combinar.

## Ligação com qualidade e segurança

- O CI corre Ruff, mypy e testes **antes** do *merge* — ver [qualidade-estatica-ruff-mypy.md](qualidade-estatica-ruff-mypy.md) e [ci-revisao-documentacao.md](ci-revisao-documentacao.md).
- Segredos no histórico exigem rotação — [seguranca-e-segredos.md](seguranca-e-segredos.md).

## Leitura seguinte

- [Segurança e segredos](seguranca-e-segredos.md)
- [CI, revisão e documentação](ci-revisao-documentacao.md)
