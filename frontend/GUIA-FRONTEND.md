# Guia de Frontend — CCM Tecnologia

> Fonte: Constituição de Engenharia — https://www.notion.so/ped-ccm/Constitui-o-34c30363c1c480eebb66da48c28dcab5

---

## 1. Quando Usar o Quê

| Situação | Stack |
|---|---|
| Site público com SEO | Next.js ou TanStack Start |
| App interno com múltiplas telas | Vite + TanStack Router |
| Ferramenta simples, página única | Vite |
| React via CDN sem bundler | **Nunca** |

- Precisa aparecer no Google → use SSR (Next.js ou TanStack Start). São frameworks complexos — só use se necessário.
- Não precisa de SEO → Vite resolve. É mais simples e suficiente.
- Projeto novo: use [shadcn/ui create](https://ui.shadcn.com/create) para gerar o setup inicial com design system configurado.

---

## 2. Princípios

- **Separe responsabilidades:** UI renderiza, hooks gerenciam comportamento, services falam com a API, utils são funções puras.
- **Componentes pequenos:** uma responsabilidade por componente.
- **Clareza > esperteza:** código simples e legível é melhor que código inteligente.
- **Sem lógica de negócio na UI:** cálculos e regras ficam nos hooks/services.
- **TypeScript — sempre:** não é opcional.
- **Sem Axios:** use `fetch` nativo com a arquitetura de HTTP Client.
- **Consistência:** um padrão ruim aplicado de forma consistente é melhor que vários padrões misturados.

---

## 3. TypeScript

- Todo projeto usa TypeScript. Não é opcional.
- Type props de componentes com `interface`.
- Use `type` para unions e aliases: `type Status = 'open' | 'closed'`.
- Nunca use `any` — prefira `unknown` ou um tipo específico.
- Com Zod, infira os tipos do schema: `type FormData = z.infer<typeof schema>`.

```typescript
interface UserCardProps {
  user: { id: string; name: string }
  onClick: (id: string) => void
}
```

---

## 4. React e Componentes

- **Prop drilling** é problemático — use Zustand (estado global) ou Compound Components.
- **Compound Components** é o padrão preferido para composição: `<Card.Header>`, `<Card.Content>`, `<Card.Footer>`.
- Quebre componentes quando passam de ~80–100 linhas ou quando uma parte é reutilizável.
- Em formulários, use sempre componentes controlados (React Hook Form).

```typescript
// ruim — prop drilling
<Card title="X" subtitle="Y" content={<Chart />} footer="Z" />

// bom — composição
<Card>
  <Card.Header><Card.Title>X</Card.Title></Card.Header>
  <Card.Content><Chart /></Card.Content>
  <Card.Footer>Z</Card.Footer>
</Card>
```

---

## 5. UI e Design System

- Use **tokens de cor** do Tailwind, nunca cores hardcoded:
  - Ruim: `bg-white text-black`
  - Bom: `bg-background text-foreground`
- **Shadcn UI:** componentes copiados para o projeto, acessíveis, integrados com os tokens. Não é uma lib — você possui o código.
- `src/components/ui/` → componentes genéricos (Button, Input, Dialog).
- Componentes de negócio ficam perto de onde são usados e usam os de UI internamente.

---

## 6. Requisições HTTP

**Nunca use Axios.** Use `fetch` nativo com a arquitetura de camadas:

```
UI → Hook (useQuery/useMutation) → Service → HTTP Client (fetch + interceptors)
```

- **HTTP Client:** classe que encapsula `fetch`, gerencia headers, interceptors e erros. Fica em `src/lib/http/`.
- **Service:** chama o HTTP Client, tipa os erros, retorna os dados. Nunca importa React.
- **Hook:** usa `useQuery` ou `useMutation` do TanStack Query para conectar o service ao React.
- **UI:** só usa o hook. Não sabe nada sobre HTTP.

```typescript
// ruim — fetch no componente
useEffect(() => { fetch('/api/users').then(...) }, [])

// bom — camadas separadas
const { data } = useQuery({ queryKey: ['users'], queryFn: serviceUsers.fetch })
```

---

## 7. Principais Bibliotecas

| Preciso de... | Lib |
|---|---|
| Dados da API | TanStack Query |
| Estado global (sem API) | Zustand |
| Formulários | React Hook Form + Zod |
| Validação / tipos | Zod |
| Tabelas complexas | TanStack Table |
| Datas | date-fns |
| Toast / notificações | Sonner |
| Ícones | Lucide React |
| Animações | Framer Motion |
| Gráficos | Recharts |
| Combinar classes Tailwind | `cn` (clsx + tailwind-merge) |

Frameworks (Vite, Next.js, TanStack Router) → ver seção 1.

---

## 8. Situações Práticas

**Formulário:** React Hook Form + Zod. Nunca `useState` por campo + validação manual.

**Loading/erro:** use `isLoading` e `isError` do TanStack Query. Considere skeleton loaders.

**Feedback de ação:** use `toast.success()` / `toast.error()` do Sonner no `onSuccess`/`onError` da mutation.

**Estado global:** Zustand para dados compartilhados que não vêm da API (usuário logado, tema, painel aberto).

**Navegação:** `<Link>` para links, `useNavigate()` para navegação após ação.

**Ação destrutiva:** sempre confirme com `AlertDialog` antes de deletar.

---

## 9. useEffect — Quase Nunca

O próprio React não recomenda `useEffect` na maioria dos casos.

| Situação | Não use useEffect — use isso |
|---|---|
| Buscar dados da API | TanStack Query |
| Derivar valor de outro estado | Calcular direto na renderização ou `useMemo` |
| Reagir a evento do usuário | Handler (`onClick`, `onChange`) |

**Use useEffect apenas para sincronizar com algo externo ao React:**
- Eventos do DOM (`addEventListener`)
- Conexões WebSocket
- Inicialização de libs de terceiros que não suportam React
- Timers e intervalos

Sempre retorne uma função de cleanup quando necessário.

---

## 10. Convenções de Nomenclatura

| O que | Padrão | Exemplo |
|---|---|---|
| Arquivos e pastas | kebab-case | `ticket-list.tsx` |
| Componentes React | PascalCase | `TicketList` |
| Hooks | `use` + camelCase | `useListTickets` |
| Services (arquivo) | `service-` + kebab | `service-list-tickets.ts` |
| Tipos e interfaces | PascalCase | `Ticket`, `UserCardProps` |
| Variáveis e funções | camelCase | `isLoading`, `formatDate` |
| Handlers de evento | `handle` + PascalCase | `handleSubmit` |
| Constantes globais | UPPER_SNAKE_CASE | `MAX_FILE_SIZE` |

> Se o projeto já tem outra convenção, siga ela. Consistência primeiro.

---

## 11. Projetos Existentes — Checklist de Evolução

Priorize nessa ordem:

- [ ] React + Vite (ou framework) + TypeScript
- [ ] Tailwind CSS instalado
- [ ] Shadcn UI para componentes novos
- [ ] TanStack Query para chamadas à API
- [ ] Axios removido — substituído por `fetch` nativo
- [ ] Separação entre service, hook e UI
- [ ] Convenção de nomenclatura consistente

Migre gradualmente. Comece pelos novos componentes e vá migrando os antigos conforme os toca.
