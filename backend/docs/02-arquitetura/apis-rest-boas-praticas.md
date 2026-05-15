# APIs REST — estrutura e boas práticas

REST em APIs HTTP usa **recursos** identificados por **URIs**, **verbos** com semântica conhecida e **códigos de estado** previsíveis. Este capítulo liga a **borda HTTP** ao [domínio e casos de uso](clean-architecture.md). Exemplos técnicos (URIs, JSON, *snippets*): **inglês** — [convencoes-de-codigo.md](../convencoes-de-codigo.md). Frameworks: [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md) (**FastAPI**, **Pydantic**, **httpx**, **slowapi**, **Starlette**).

REST no mundo real muitas vezes é **pragmático** (“REST-ish”): o importante **é** ser **claro, estável e observável** — clientes, *gateways* e SRE dependem de verbos, códigos e esquemas de erro.

## Recursos e URIs

- Preferir **substantivos** no plural para **coleções** no contrato de API: `/v1/orders`, `/v1/clients/{id}`.
- **Aninhar** quando o *sub-recurso* for propriedade clara do pai: `/v1/clients/{id}/orders`. Evite árvores profundas difíceis de cachear, documentar e versionar.
- Ações *que não* mapeiam naturalmente em PUT/DELETE podem ser **sub-recurso** ou [ação com cuidado](#post-para-criar-vs-rpc) (`POST` com semântica documentada — ex.: `POST /v1/orders/{id}/submit` se o negócio exigir).

### Verbos HTTP (simplificado)

| Verbo | Uso típico | Idempotente |
| ----- | ---------- | ----------- |
| GET | Ler recurso ou coleção | Sim |
| POST | Criar recurso ou disparar ação (com cuidado) | Não (por padrão) |
| PUT | Substituir recurso conhecido (corpo completo) | Sim |
| PATCH | Atualização parcial (convenção do servidor) | Pode variar |
| DELETE | Remover | Sim |

**GET** não deve produzir efeitos de **negócio** observáveis (criar, cobrar, apagar) — *logging* e métricas são **exceção** de observabilidade, não o negócio.

### Exemplo — semântica clara e versionada

```http
GET    /v1/orders
GET    /v1/orders/{id}
POST   /v1/orders
PATCH  /v1/orders/{id}
DELETE /v1/orders/{id}
```

### POST para criar vs RPC

**A evitar** (RPC disfarçado, sem critério):

```http
GET  /v1/createOrder
POST /v1/do-something?action=update
```

**Preferível:** modelo de *recurso* + documentação de `POST` quando for **comando** de negócio (criação ou transição de estado), e nomes *substantivos* na URI.

## Códigos HTTP

- **2xx** — sucesso (`200 OK` corpo, `201 Created` com `Location` comum, `204 No Content` sem corpo).
- **4xx** — erro com **lado do cliente** a corrigir: `400` validação, `401` sem identidade, `403` identidade sem permissão, `404` inexistente, `409` conflito, `429` *throttling*, `422` (FastAPI/validação, convenção *na prática*).
- **5xx** — **servidor**; não expor *stack* em produção; correlacionar com *request id*.

### O que *não* fazer (anti-padrão)

Sempre `200 OK` e corpo `{"ok": false, "error": "..."}`: clientes, CDNs e *health checks* deixam de distinguir sucesso, validação e falha de serviço; alarmes enganam.

### Exemplo de corpo de erro (Problem Details, RFC 7807)

```json
{
  "type": "https://api.example.com/problems/validation",
  "title": "Invalid request",
  "status": 400,
  "detail": "Field 'quantity' must be positive.",
  "instance": "/v1/orders"
}
```

## Versionamento

- Muito comum: prefixo de caminho `/v1/...` (fácil de *route* e de documentar).
- Alternativas: cabeçalho `Accept` com *vendor media type* — escolher **uma** estratégia.
- **Depreciação:** data de fim, cabeçalhos `Deprecation` / `Sunset`, documentação e *changelog*.

## Paginação e filtros

- Query: `?limit=20&cursor=abc` (cursor) ou `?page=2&per_page=20` (offset; cursor costuma ser melhor em *feeds* longos).
- Filtros: `?status=open&since=2026-01-01` — nomes estáveis entre versões.

Exemplo mínimo de *shape* de resposta (ajustar ao contrato do produto):

```json
{
  "items": [],
  "next_cursor": "eyJpZCI6IjIwIn0=",
  "has_more": true
}
```

## Idempotência

`POST` que **cria** cobranças ou aplica efeito financeiro **duas vezes** (retry) deve aceitar `Idempotency-Key` — storage do resultado por janela, ou padrão documentado.

**PUT**, **DELETE** (idempotentes) e **GET** não substituem o *design* de *retries* seguros de `POST` com efeito.

## Cliente HTTP de saída

**httpx** com **timeouts** explícitos (conectar + ler) e `raise_for_status()`; não bloquear o *event loop* com chamadas *sync* de rede em rotas *async* sem *thread pool*.

```python
import httpx

async def fetch_external_status(url: str) -> int:
    timeout = httpx.Timeout(5.0, connect=2.0)
    async with httpx.AsyncClient(timeout=timeout) as client:
        r = await client.get(url)
        r.raise_for_status()
        return r.status_code
```

## Proteção da borda

- **Rate limiting:** **slowapi** — *429* com *Retry-After* quando fizer sentido.
- **CORS:** origens **explicitas**; **não** `allow_origins=["*"]` com `allow_credentials=True` em produção.
- **Host confiável:** *middleware* apropriado atrás de *proxies* com `X-Forwarded-*` corretos.

## DTOs na borda vs domínio

- **Pydantic** (v2) para *request*/*response* na borda.
- Converter **para** o modelo de domínio (ou comando de aplicação) **dentro** do fluxo; o contrato de API e o domínio evoluem com propósitos diferentes.

## Leitura seguinte

- [Autenticação e autorização](autenticacao-e-autorizacao.md)
- [Integrando fundamentos e arquitetura](integrando-fundamentos-e-arquitetura.md)
