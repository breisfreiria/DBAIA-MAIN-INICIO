# backend-engineering-handbook

Documentação interna de práticas de engenharia para serviços backend em **Python**, alinhada ao mapa de bibliotecas e ferramentas em [docs/bibliotecas-python-aprovadas.md](docs/bibliotecas-python-aprovadas.md).

**Ordem de leitura sugerida:** os capítulos assumem conhecimento dos anteriores quando indicado. Os **exemplos de código** nos capítulos seguem [docs/convencoes-de-codigo.md](docs/convencoes-de-codigo.md) (nomes e mensagens em inglês; texto explicativo em português).

Para um **resumo autocontido** pensado em regras de agente / LLM (stack, convenções, desvios organizacionais, sem links para outros capítulos), ver **[docs/SUMARIO.md](docs/SUMARIO.md)**.

---

## Parte 1 — Fundamentos

| Capítulo | Descrição |
| -------- | --------- |
| [DRY — Don't Repeat Yourself](docs/01-fundamentos/dry.md) | Evitar duplicação acidental sem criar acoplamento indevido. |
| [SOLID](docs/01-fundamentos/solid.md) | Cinco princípios para código mais sustentável. |
| [Clean Code](docs/01-fundamentos/clean-code.md) | Legibilidade, nomes, funções e tratamento de erros. |
| [Testes](docs/01-fundamentos/testes.md) | Pirâmide, doubles e testabilidade. |
| [Padrões de projeto](docs/01-fundamentos/padroes-de-projeto.md) | Padrões úteis no backend Python. |

## Parte 2 — Domínio, arquitetura e borda HTTP

| Capítulo | Descrição |
| -------- | --------- |
| [DDD tático](docs/02-arquitetura/ddd.md) | Entidades, VOs, agregados, repositórios e serviços de domínio. |
| [Clean Architecture](docs/02-arquitetura/clean-architecture.md) | Regra de dependência, ports e adapters. |
| [APIs REST — boas práticas](docs/02-arquitetura/apis-rest-boas-praticas.md) | Recursos, verbos HTTP, códigos, versionamento e erros. |
| [Autenticação e autorização](docs/02-arquitetura/autenticacao-e-autorizacao.md) | OAuth2, OIDC, JWT, permissionamento escalável. |
| [Integrando fundamentos e arquitetura](docs/02-arquitetura/integrando-fundamentos-e-arquitetura.md) | Como SOLID, testes e padrões sustentam DDD e Clean Architecture. |

## Parte 3 — Projeto, qualidade e operação

| Capítulo | Descrição |
| -------- | --------- |
| [Iniciando um projeto](docs/03-projeto-e-operacao/iniciando-projeto.md) | Estrutura, `pyproject.toml`, convenções. |
| [Controle de versão](docs/03-projeto-e-operacao/controle-de-versao.md) | Branches, commits e revisões. |
| [Segurança e segredos](docs/03-projeto-e-operacao/seguranca-e-segredos.md) | O que nunca versionar e como gerir credenciais. |
| [Qualidade estática — Ruff e mypy](docs/03-projeto-e-operacao/qualidade-estatica-ruff-mypy.md) | Lint, formatação e tipagem estática. |
| [Observabilidade e logging estruturado](docs/03-projeto-e-operacao/observabilidade-e-logging-estruturado.md) | Logs estruturados, métricas e tracing. |
| [Dependências e ferramentas](docs/03-projeto-e-operacao/dependencias-e-ferramentas.md) | `uv`, lockfiles e governança. |
| [CI, revisão e documentação](docs/03-projeto-e-operacao/ci-revisao-documentacao.md) | Pipeline, PRs e ADRs. |
| [Operação e plataforma (fase 2)](docs/03-projeto-e-operacao/operacao-e-plataforma.md) | Filas, dados, OWASP API e cultura de engenharia. |

---

## Referência e convenções

- [Convenções de código nos exemplos](docs/convencoes-de-codigo.md) (inglês no código, PT-BR na prosa dos capítulos)
- [Bibliotecas e ferramentas Python aprovadas](docs/bibliotecas-python-aprovadas.md) — fonte de verdade para pacotes e versões

## Relação entre documentos

O **handbook** (capítulos acima) explica *como* e *porquê* modelar e operar serviços. O **mapa de bibliotecas** fixa *o quê* usar. Ao escrever ou rever código, cite o mapa para versões e exemplos mínimos; use o handbook para decisões de desenho e cultura de equipe.
