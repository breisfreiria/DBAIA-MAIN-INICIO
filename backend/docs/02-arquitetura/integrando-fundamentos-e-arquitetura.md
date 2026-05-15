# Integrando fundamentos e arquitetura

Exemplos técnicos (identificadores, *snippets*): **inglês** — [convencoes-de-codigo.md](../convencoes-de-codigo.md). Este capítulo amarra [DRY](../01-fundamentos/dry.md), [SOLID](../01-fundamentos/solid.md), [Clean Code](../01-fundamentos/clean-code.md), [testes](../01-fundamentos/testes.md) e [padrões](../01-fundamentos/padroes-de-projeto.md) a [DDD tático](ddd.md), [Clean Architecture](clean-architecture.md), [APIs REST](apis-rest-boas-praticas.md) e [autenticação/autorização](autenticacao-e-autorizacao.md). O **objetivo** é dar uma **foto mental** de onde cada preocupação *encaixa* — os capítulos anteriores detalham o *como*.

## Uma única representação das regras (DRY)

A **regra** “desconto máximo X%” ou “pedido pago não reverte *sem* estorno” deve **nascer e viver** no **domínio** ou no **caso de uso** que o domínio orquestra — não copiada em três *handlers* FastAPI porque a PR foi *rápida*.

- **Borda (Pydantic):** *shape* (tipos, obrigatórios, formatos) — o que a API *aceita* no fio.
- **Domínio / aplicação:** *significado* (transições de estado, invariantes) — o que o negócio *permite*.

| Evitar | Preferir |
| ------ | -------- |
| Duplicar a mesma `if` de negócio em `POST` e *worker* e *import* batch | Módulo ou agregado que **centraliza** a regra, chamado por *todos* os *entrypoints* |
| “*Helper* de validação” compartilhado confundido com a regra de negócio | Distinguir validação *estrutural* (DTO) de **política** (domínio) |

## SOLID na prática arquitetural

- **SRP (*Single Responsibility*):** *handlers* finos; **um** caso de uso por *command*; adaptadores (email, SQL, *OAuth client*) separados — mudar SMTP não mexe no cálculo de IVA.
- **OCP (*Open/Closed*):** novas políticas de *frete*, *meio de pagamento* ou *precificação* como **novas** implementações de `Protocol` — sem inflar a mesma função com `if tipo ==` *ad eternum* (ver [padrões](../01-fundamentos/padroes-de-projeto.md)).
- **DIP (*Dependency Inversion*):** `OrderRepository`, `TokenValidator`, `Clock` definidos pela **aplicação**; SQLAlchemy, PyJWT, `time.time()` *atrás* de *adapters* (ver [Clean Architecture](clean-architecture.md)).

LSP/ISP: *ports* mínimos e **substituíveis**; não obrigar o leitor de uma *invoice* a depender de um repositório “gordo” de 30 métodos.

## Testes baratos (pirâmide + camadas)

Com **lógica pura** no domínio e **ports** injetados:

- **Unidade (domínio):** cálculos, *state machines* de pedido, VOs de dinheiro — *sem* BD, *sem* rede, **rápidos**.
- **Caso de uso (aplicação):** repositórios e relógio **fakes** — validar a orquestração sem I/O.
- **Integração:** SQL real, fila, *IdP* de *staging* — *menos* testes, mas **capturando** o que *só* aparece em fronteiras reais.
- **E2E (poucos):** *happy path* e regressões *críticas* — confiança, não *cobrir* tudo a nível de browser/HTTP lento.

Se algo é **doloroso** de testar em unidade, muitas vezes a dependência concreta **entrou no meio** do caso de uso — sinal de que vale rever o DIP, ver [testes](../01-fundamentos/testes.md).

## Padrões que reaparecem

- **Repository** — persistência *atrás* de interface de agregado; ORM fica fora do domínio.
- **Adapter** — cliente de pagamento, e-mail, IdP, formato legado: traduz o exterior para o **modelo interno**.
- **Strategy** — políticas intercambiáveis (cálculo, cotação) sem *cascade* de `elif`.

## Borda HTTP, identidade e contratos

- [APIs REST](apis-rest-boas-praticas.md) — verbos, códigos, versionamento, *Problem Details*; *rate limit* e CORS no lugar certo, não *hardcoded* em *business logic*.
- [Autenticação e autorização](autenticacao-e-autorizacao.md) — *decode* e validação **na borda**; *claims* mínimas para o **caso de uso**; Casbin (ou equivalente) **depois** de *AuthN* e com **contexto** (tenant, recurso).
- **Entidades e agregados** não importam `Header` *Starlette* — o *adapter* extrai o comando e a identidade, o domínio fala em tipos e **nomes de negócio** (ver [ddd.md](ddd.md) *linguagem ubíqua*).

## Exemplo de fluxo *vertical* (corte mental)

*Pedido: confirmar* — o HTTP não é o *core*; é o ponto de entrada.

```text
HTTP POST /v1/orders/{id}/confirm
    →  JWT validado, subject + tenant extraídos
    →  Casbin / escopo: "orders:confirm" neste *tenant*
    →  DTO borda (se houver) → Comando "ConfirmOrder(order_id, actor_id)"
    →  Caso de uso: carregar agregado (repo), domínio: transição de estado
    →  Repo salva, evento *OrderConfirmed* enfileirado (infra)
    →  200 + *body* *Dto* borda, ou 4xx/5xx mapeado (sem *vazar* stack)
```

Nenhum *passo* de negócio *precisa* de FastAPI; o *handler* liga a ferramenta ao caso de uso.

## Diagrama (visão em um bloco)

```text
HTTP → DTO (Pydantic) → Autenticação / Autorização → Caso de uso → Domínio
                                    ↓
                              Ports (Protocol)
                                    ↓
                    Infra (SQL, JWT, Casbin, fila, e-mail, HTTP saída)
```

## Tabela *rápida* — “onde isso cai”

| Preocupação | Onde costuma viver |
| ----------- | ------------------ |
| Invariante “pedido fechado não soma linha” | Entidade / agregado, serviço de domínio |
| “O usuário X pode ver a org Y” | Autorização (Casbin) + *claims* |
| Código 404 vs 403, *version*, *idempotency* | Borda, contrato de API, *gateways* |
| “Como persistimos” | Infra, *repositório* |
| Cálculo puro, sem I/O | Domínio + teste de unidade |

## Leitura seguinte

- [Qualidade estática — Ruff e mypy](../03-projeto-e-operacao/qualidade-estatica-ruff-mypy.md)
- [Iniciando um projeto](../03-projeto-e-operacao/iniciando-projeto.md)
