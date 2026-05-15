# Autenticação e autorização

**Autenticação (AuthN)** responde *quem* é o sujeito. **Autorização (AuthZ)** responde *o que* o sujeito **pode fazer** sobre *qual* recurso. Confundir as duas, ou **espalhar** `if user.role == "admin"` por toda a base de código, dificulta evolução, testes e auditoria.

Exemplos de código: **inglês** — [convencoes-de-codigo.md](../convencoes-de-codigo.md). Este capítulo alinha-se às bibliotecas aprovadas em [bibliotecas-python-aprovadas.md](../bibliotecas-python-aprovadas.md): **Authlib**, **PyJWT**, **casbin**, **passlib** + **bcrypt** quando exista credencial local. Segredos: [seguranca-e-segredos.md](../03-projeto-e-operacao/seguranca-e-segredos.md).

**Fluxo mental breve:** pedido entra com credencial (cookie, API key, bearer token) → borda *valida* (AuthN) e extrai *subject* / *claims* → *policy* (AuthZ) decide → caso de uso executa com **contexto** mínimo (não passar o token inteiro para o domínio se não for preciso).

## OAuth 2.0 — conceitos

- **Resource owner** — dono do dado.
- **Client** — aplicação que pede acesso.
- **Authorization server** — emite tokens (IdP).
- **Resource server** — a API que exige o *access token* (ou mecanismo acordado).

### Grants frequentes em APIs

- **Client credentials** — serviço a serviço (B2B, *machine-to-machine*), sem *browser*.
- **Authorization code + PKCE** — aplicações com pessoa no fluxo (SPA, *mobile*); **PKCE** reduz o risco de **interceptação** do `code` em *public clients*.

### Exemplo — client credentials (Authlib, ilustrativo)

```python
from authlib.integrations.httpx_client import OAuth2Client

token_url = "https://idp.example.com/oauth/token"
client = OAuth2Client(
    client_id="YOUR_CLIENT_ID",
    client_secret="YOUR_CLIENT_SECRET",
)
client.fetch_token(token_url, grant_type="client_credentials")
resp = client.get("https://api.example.com/v1/data")
resp.raise_for_status()
```

`client_id` e `client_secret` **nunca** no repositório; variáveis de ambiente, *secret store*, ou o mecanismo da organização.

## OpenID Connect (OIDC)

OIDC assenta em OAuth2 e acrescenta **identidade** num **ID Token** (frequentemente JWT) com *claims* (`sub`, `aud`, `iss`, …). O **Access Token** **autoriza** chamadas à API — **não** confundir finalidades (não tratar o ID token como *bearer* na API, salvo o ecossistema o definir *explicitamente*).

- Validar **issuer** (`iss`), **audience** (`aud`) e **expiração** (`exp`); rejeitar *clock skew* absurdo.
- **Discovery:** `GET /.well-known/openid-configuration` (URL base do IdP) para endpoints e chaves *JWKS*.

## JWT com PyJWT

Decisão orgânica: **PyJWT**; em projetos **novos**, **não** adotar **python-jose** (a equipe segue a lista aprovada).

### Verificação com chave assimétrica (RS256)

```python
import jwt

payload = jwt.decode(token, key=public_key_pem, algorithms=["RS256"])
sub = payload["sub"]
```

### O que *não* fazer (segurança)

- `algorithms` vazio ou a aceitar a lista *do token* (ataque **alg: none** / *key confusion* clássico) — **fixe** a lista e o *verify* (assinatura, *issuer*, *audience*).
- *Decode* com “só leio o payload” sem assinatura em ambiente *trust* — o token vira tabela editável.
- *Logs* de tokens completos em *INFO* (PII, credencial volátil).

Rotação de chaves: **JWKS** do IdP (ou outro mecanismo documentado pelo time de plataforma), não *hardcode* de uma única chave *para sempre* se o IdP roda.

## Autorização com Casbin

**casbin** modela **políticas** (RBAC, ABAC, *ACL*, combinações) de forma declarativa (`model.conf` + arquivo ou *adapter* de BD). Separa **quem** (identidade) de **o quê** (permissão sobre recurso/ação), sem misturar com invariantes *puras* de domínio.

| Ferramenta | Papel típico |
| ---------- | -------------- |
| PyJWT / Authlib (validação) | Provar **quem** é o sujeito (e *claims* confiáveis) |
| casbin (ou *policy* equivalente) | Decidir **o que** pode, em que recurso/organização/ação |

```python
import casbin

e = casbin.Enforcer("model.conf", "policy.csv")
allowed = e.enforce("alice", "resource:invoice", "read")
```

No FastAPI: dependência que, **depois** de `decode` e contexto (tenant, `org_id`, caminho) chama `enforce`. Erros: `403` (autenticado, sem direito) vs `401` (sem token válido) — o produto alinha a matriz *401/403* com o IdP e o *API gateway*.

### Domínio *vs* política operacional (evitar duplicação confusa)

| Onde fica a regra | Exemplo | Nota |
| ----------------- | ------- | ---- |
| **Domínio** | “Pedido *fechado* não aceita linhas” | Invariante de negócio; *não* fica a cargo só do Casbin, senão a regra muda e alguém chama a API contornando a política em outro lugar |
| **Autorização** | `alice` pode *ler* faturas da `org-42` | *Papéis* e *scopes* por *tenant*; evolui com a organização |

Se a regra for **pura negócio** (“duas faturas não com o mesmo número de série”): domínio. Se for **governança de acesso** (“este *role* vê o botão e a API *list*”): política. Quando a linha for tênue, alinhe com o domínio e documente a decisão.

## Camadas (Clean Architecture)

- **Port:** `TokenValidator` / `IdentityProvider` (o caso de uso e o *handler* com acordo sobre o *principal*).
- **Adapter:** PyJWT, JWKS, integração com IdP, na **infraestrutura**.
- **Casos de uso** recebem identidade já **validada** (ou *fail fast* 401) e, se aplicável, o resultado de `enforce` (ou exceção 403) **antes** de tocar o domínio indevidamente com `request.headers` espalhados pelo código.

Testes: *fakes* de *validator*; unitários de política (Casbin) com *fixtures* mínimas — ver [testes](../01-fundamentos/testes.md).

### Antipadrão: `if` de *role* em 50 arquivos

**Evitar** duplicar `if is_admin: ...` e esquecer *auditoria* e *tenancy* num dos ramos. Centralizar: dependências, *decorator*, ou módulo de *authorization* a partir de *claims* e *resource id*; combinar com Casbin para matrizes maiores.

## Senhas locais (se existirem)

**passlib** + **bcrypt** (ou o algoritmo que a política *security* aprovar) para *hash*; nunca *hash* *artesanal* (nem *salt* “inventado”). Muitas equipes nunca armazenam *password* — *delegam* a OIDC (SSO).

## Aviso

Este capítulo **não substitui** normas internas, revisão *security* nem desenho do IdP; alinhar com plataforma, *compliance* e o que o *WAF* / *API gateway* impõe.

## Leitura seguinte

- [Integrando fundamentos e arquitetura](integrando-fundamentos-e-arquitetura.md)
- [Segurança e segredos](../03-projeto-e-operacao/seguranca-e-segredos.md)
