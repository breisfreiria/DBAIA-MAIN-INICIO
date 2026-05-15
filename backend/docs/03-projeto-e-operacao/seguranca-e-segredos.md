# Segurança e segredos

Exemplos de código: **inglês** — [convencoes-de-codigo.md](../convencoes-de-codigo.md). Credenciais e segredos **não** devem constar do histórico Git nem de imagens Docker *bake-in* sem necessidade. Este capítulo complementa [autenticacao-e-autorizacao.md](../02-arquitetura/autenticacao-e-autorizacao.md) no que diz respeito a *client secrets*, chaves e material criptográfico.

## O que não versionar

- Arquivos `.env` com *passwords*, API keys, *connection strings* com usuário e senha em claro.
- Chaves privadas PEM, tokens de CI com privilégios largos, credenciais de *cloud*.
- *Dumps* de base de dados com dados reais (LGPD/GDPR, *compliance*, risco de *credential stuffing* interno).
- Arquivos de *cloud* com chaves (alguns `*.json` de *service account*).

**Checklist antes de `git commit`:** `git diff` / `git status`; em equipes mais expostas, *pre-commit* com detector de segredos (gitleaks, *trufflehog*, ou o da organização).

## Onde colocar segredos

| Ambiente | Onde pôr o valor |
| -------- | ----------------- |
| **Máquina local** | `.env` ignorado no `.gitignore` + export manual; nunca *commit* do `.env` real |
| **CI/CD** | *Secrets* do GitHub/GitLab/Bitbucket ou gestor (Vault, *Parameter Store*, *Secret Manager*…) |
| **Produção** | Injeção no *runtime* (orquestrador, *sidecar*, variáveis do PaaS) — **não** embutir na imagem como `ARG` de build que fica em camadas |

**Erro comum:** “só deixei o `.env` no repositório privado *temporariamente*” — privado não é criptografado; assume-se *leak* eventual.

## `.gitignore` e exemplos

- Manter **`.env`** e variações (`.env.local`, `*.pem`) no `.gitignore`.
- Versionar **`.env.example`** só com chaves e valores fictícios ou vazios, documentando o que é obrigatório.

## Geração de valores aleatórios

Para tokens opacos (sessão, *CSRF*, *nonce*), usar o módulo **`secrets`** da biblioteca padrão — **não** `random` para finos criptográficos:

```python
import secrets

token = secrets.token_urlsafe(32)
```

## Rotação

- Planear rotação de chaves de API, passwords de *service account* e certificados **antes** da expiração.
- Em OAuth/OIDC, seguir a política do IdP para `client_secret` e rotação de chaves (JWKS).

## Princípio do menor privilégio

- Tokens e *roles* de CI com o **mínimo** necessário (ex.: *read* no repo, não *admin* na org “por precaver”).
- Chaves de *cloud* com *scope* ao recurso e tempo de vida curtos, quando a plataforma suportar.

## Quando o segredo já *vazou*

- **Revogar** o segredo na origem (IdP, API, cloud), não só apagar o *commit* — o histórico pode ter sido *clonado*.
- A organização pode ter runbook: rotação, auditoria, notificação.

## Leitura seguinte

- [Dependências e ferramentas](dependencias-e-ferramentas.md)
- [Operação e plataforma (fase 2)](operacao-e-plataforma.md)
