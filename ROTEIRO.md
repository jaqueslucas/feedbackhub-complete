# Roteiro — Hands-on SAP CAP (FeedbackHub)

> **Duração**: ~110 min · **Modalidade**: hands-on guiado · **Pré-req**: conta BTP Trial ativa

Este é o script de apresentação. Cada bloco tem:
- **Tempo previsto**
- **O que falar** (texto que pode ser lido)
- **O que mostrar** (código/comandos)
- **Momento "wow"** — pause aqui para nomear o valor que o CAP entregou

Os blocos de código completos estão em [`PASSO-A-PASSO.md`](./PASSO-A-PASSO.md).

---

## Bloco 0 — Pitch + Setup (10 min)

### Falar (3 min)

> "Hoje a gente vai construir do zero um app pequeno chamado FeedbackHub — um sistema de avaliação de treinamentos. Vamos modelar, expor APIs, validar regras, autorizar, gerar UI e fazer deploy no BTP. Em 2 horas.
>
> Se a gente fosse fazer isso com Node + Express + TypeORM + Passport + Swagger + algum framework de UI, seria fácil passar uma semana só de setup. Com SAP CAP, a gente faz isso hoje à tarde. Esse é o ponto."

**Conceitos a soltar nessa intro:**
- CAP = **C**loud **A**pplication **P**rogramming model
- **Convention over configuration** — você escreve o modelo, o framework deduz API, banco, UI
- Stack: **Node.js** (ou Java) + **CDS** (linguagem de modelagem) + **OData v4** + **HANA/SQLite**
- Vem com hot reload, mock auth, in-memory DB pra dev

### Mostrar (5 min — todos juntos)

```bash
git clone <url-do-repo>
cd TreinamentoSPS/feedbackhub-starter
npm install
cds watch
```

Abra `http://localhost:4004`:
- `$metadata` do OData
- Já é possível dar `GET /catalog/Treinamentos`

### 🪄 Momento WOW #1

> **"Vocês não escreveram uma linha de código de servidor.  
> O CAP leu os CSVs, criou um SQLite, subiu uma API OData v4 completa e tem hot reload. Tudo a partir de um arquivo `.cds`."**

**Pause. Deixe absorver.**

---

## Bloco 1 — Modelagem com CDS (15 min)

### Falar (2 min)

> "CDS é a 'linguagem' do CAP. Não é só schema de banco — é o **modelo de domínio único** que vai virar:
> - tabela no banco
> - tipos do TypeScript
> - schema OData (`$metadata`)
> - validações automáticas
> - base pra UI Fiori
>
> Vamos adicionar a entidade `Avaliacoes`."

### Fazer (10 min)

**Arquivo**: `db/schema.cds` — TODO #1

Cole o trecho de [`PASSO-A-PASSO.md` → Passo 1](./PASSO-A-PASSO.md#passo-1--entidade-avaliacoes).

Salve. O `cds watch` recarrega.

Teste no browser ou via curl:

```bash
curl http://localhost:4004/catalog/Treinamentos | jq
# Veja o $metadata atualizado
```

### Discutir (3 min)

- `cuid` adiciona `ID: UUID` chave primária
- `managed` adiciona `createdAt`, `createdBy`, `modifiedAt`, `modifiedBy` — preenchidos automaticamente em INSERT/UPDATE
- `Composition of many` vs `Association to many`: composition implica ciclo de vida (deletar treinamento deleta avaliações), association não
- `@assert.range: [1, 5]` é validação **declarativa** — antes mesmo do handler rodar

### 🪄 Momento WOW #2

> **"Eu escrevi ~15 linhas de CDS. Em troca recebi:  
> tabelas no banco, OData CRUD, schema metadata, validação de range. Quanto código de boilerplate isso seria em Express + TypeORM + class-validator?"**

---

## Bloco 2 — Handlers (15 min)

### Falar (3 min)

> "Annotations resolvem 80% dos casos. Pros 20% restantes, a gente intercepta o ciclo de vida com **handlers**: `before`, `on`, `after`.
>
> - `before` — validações, transformações de input
> - `on` — substitui o handler default (use com cuidado)
> - `after` — enriquecimento de resposta, eventos
>
> Vamos validar avaliação: nota 1-5 e não pode duplicar."

### Fazer (8 min)

**Arquivo**: `srv/catalog-service.js` — TODO #2

Cole o handler `before('CREATE', 'Avaliacoes', ...)` de [`PASSO-A-PASSO.md` → Passo 2](./PASSO-A-PASSO.md#passo-2--handler-de-validação).

Teste no terminal:

```bash
# Sucesso
curl -X POST http://localhost:4004/catalog/Avaliacoes \
  -H "Content-Type: application/json" \
  -d '{"treinamento_ID":"11111111-1111-1111-1111-111111111111","participante_ID":"aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa","nota":5,"comentario":"Show"}'

# Erro de range
curl -X POST http://localhost:4004/catalog/Avaliacoes \
  -H "Content-Type: application/json" \
  -d '{"nota":10}'

# Erro de duplicidade — rode o de sucesso duas vezes
```

### Discutir (4 min)

- `req.error(status, msg, target?)` — não interrompe execução; acumula erros
- `req.reject(status, msg)` — interrompe imediatamente
- Handlers ficam **fora** do CRUD. O CRUD continua automático
- Para queries: `SELECT`, `INSERT`, `UPDATE`, `DELETE` são funções globais — não é raw SQL, é CQL (CDS Query Language) tipada pelo modelo

### 🪄 Momento WOW #3

> **"Repare: o CREATE continua acontecendo sozinho. Eu só *escutei* o evento e neguei se a regra de negócio falhou.  
> A lógica de domínio fica isolada do CRUD. Em frameworks tradicionais, você reescreveria o controller inteiro."**

---

## Bloco 3 — Actions e Functions (15 min)

### Falar (3 min)

> "Nem tudo é CRUD. Às vezes você precisa de uma operação de negócio:
> - **action** — efeito colateral (escrever, mudar estado)
> - **function** — leitura sem efeito (cálculos, queries customizadas)
>
> Em OData, ambas viram endpoints — `POST` pra action, `GET` pra function."

### Fazer (8 min)

**Arquivos**: `srv/catalog-service.cds` + `srv/catalog-service.js` — TODO #3

Cole de [`PASSO-A-PASSO.md` → Passo 3](./PASSO-A-PASSO.md#passo-3--action-e-function).

Teste:

```bash
# Function — média de notas de um treinamento
curl "http://localhost:4004/catalog/mediaTreinamento(treinamento=22222222-2222-2222-2222-222222222222)"

# Action — submitAvaliacao (precisa de auth no dev:
#   user: lucas, pass: lucas → Authorization: Basic bHVjYXM6bHVjYXM=)
curl -X POST http://localhost:4004/catalog/submitAvaliacao \
  -H "Content-Type: application/json" \
  -H "Authorization: Basic bHVjYXM6bHVjYXM=" \
  -d '{"treinamento":"55555555-5555-5555-5555-555555555555","participante":"dddddddd-dddd-dddd-dddd-dddddddddddd","nota":4,"comentario":"Bom material"}'
```

### Discutir (4 min)

- `action` é declarada no `.cds` (contrato) e implementada no `.js`
- Tipo de retorno usa as próprias entidades do modelo — type safety end-to-end
- A UI Fiori vai descobrir automaticamente as actions/functions disponíveis

---

## Bloco 4 — Autorização declarativa (10 min)

### Falar (3 min)

> "Em CAP, autorização é annotation. Não é middleware espalhado, não é decorator no controller. É **no modelo de serviço**.
>
> - `@requires: 'authenticated-user'` — qualquer usuário logado
> - `@requires: 'admin'` — precisa da role `admin`
> - `@restrict` — regras finas por entidade/operação/instância"

### Fazer (5 min)

**Arquivo**: `srv/admin-service.cds` — TODO #4

Cole de [`PASSO-A-PASSO.md` → Passo 4](./PASSO-A-PASSO.md#passo-4--autorização).

Em dev, abra `package.json` e mostre que o `auth: mocked` define usuários e roles fake:

```json
"users": {
  "admin": { "password": "admin", "roles": ["admin"] },
  "lucas": { "password": "lucas", "roles": ["authenticated-user"] }
}
```

Teste:

```bash
# Sem auth → 401
curl -i http://localhost:4004/admin/Treinamentos

# Com lucas → 403
curl -i -u lucas:lucas http://localhost:4004/admin/Treinamentos

# Com admin → 200
curl -i -u admin:admin http://localhost:4004/admin/Treinamentos
```

### 🪄 Momento WOW #4

> **"Mesma stack em prod: o `auth: 'xsuaa'` plugga a XSUAA do BTP. Nenhuma mudança no código do serviço.  
> Roles definidas em `xs-security.json` viram role collections no BTP Cockpit. Auth corporativa pronta."**

---

## Bloco 5 — UI Fiori Elements (15 min)

### Falar (3 min)

> "Annotations `@UI` no CDS são lidas por **Fiori Elements**, que renderiza UIs corporativas padronizadas. Você não escreve XML view nem controller — declara o que mostrar."

### Mostrar (10 min)

**Arquivo**: `srv/catalog-service.cds` — já vem com annotations `@UI` no complete.

Mostre as annotations: `UI.HeaderInfo`, `UI.LineItem`, `UI.Facets`, `UI.FieldGroup`.

Abra:

- `http://localhost:4004/feedback/webapp/index.html`

Demonstre:
- List Report com filtros e tabela
- Clique numa linha → Object Page com facets
- Tabela de avaliações vinculada por composition

### Discutir (2 min)

- Tudo isso é **gerado** pela `sap.fe.templates.ListReport` e `ObjectPage` a partir das annotations
- Para customizar além do padrão: extension points; quando precisa de UI complexa, troca para Freestyle SAPUI5

### 🪄 Momento WOW #5

> **"Nada de React, nada de Angular, nada de view XML. Eu anotei o modelo e a UI veio pronta — com filtros, busca, paginação, ordenação, navegação detalhe. Esse é o padrão Fiori que o usuário SAP já conhece."**

---

## Bloco 6 — Deploy no BTP Trial (20 min)

### Falar (3 min)

> "Em dev: SQLite + auth mockado. Em prod: HANA + XSUAA. **Mesmo código.**
>
> O `mta.yaml` descreve o pacote: serviço Node, deployer HDI, app HTML5, e os serviços que ele consome (HANA, XSUAA, HTML5 Repo)."

### Fazer (15 min)

```bash
# 1. Login (peça antes pra todo mundo já ter feito)
cf login -a https://api.cf.us10-001.hana.ondemand.com

# 2. Garanta que HANA Cloud está rodando (BTP Cockpit → HANA Cloud Central)

# 3. Build
mbt build

# 4. Deploy
cf deploy mta_archives/feedbackhub_1.0.0.mtar

# 5. Verifica
cf apps
```

Enquanto roda (5-8 min), explique:
- `mbt` lê `mta.yaml`, builda cada módulo, gera `.mtar`
- `cf deploy` provisiona services, faz binding, faz push das apps
- HANA recebe o schema via `hdb` deployer
- HTML5 app é publicado no HTML5 Apps Repo

Depois do deploy:

1. BTP Cockpit → Subaccount → **Role Collections** → `FeedbackHubAdmin` → adicione seu email
2. BTP Cockpit → **HTML5 Applications** → abrir `feedback`
3. UI Fiori carrega autenticada via XSUAA

### 🪄 Momento WOW #6

> **"Mesmo código que rodou local com SQLite agora roda com HANA Cloud, autenticado pela XSUAA, com UI servida pelo HTML5 Apps Repo. Trocamos 2 strings no `package.json`. É isso."**

---

## Bloco 7 — Q&A + Quando (não) usar CAP (10 min)

### Use CAP quando

- App SAP-integrado (S/4HANA, SuccessFactors, Ariba)
- Domínio fortemente CRUD com regras de negócio
- UI Fiori é aceitável
- Time já trabalha no ecossistema SAP (BTP, ABAP, Fiori)
- Precisa de **multi-tenancy** SaaS-style

### NÃO use CAP quando

- App não-SAP, target end-consumer com UI customizada
- Workload streaming/event-heavy (Kafka, real-time)
- Stack já consolidada em outro ecossistema sem necessidade SAP
- Time sem familiaridade com OData ou SAP

### Pontos de discussão

- Performance: CAP é Node, então CPU-bound = problema. Para isso existe CAP Java.
- Vendor lock-in: parcialmente — CDS, CAP runtime e Fiori são produtos SAP, mas o modelo é portável e o banco pode ser PostgreSQL via plugin
- Migração de apps legados: bom como **camada nova** sobre dados existentes (via remote services)

### Encerrar

> "O valor do CAP não é fazer o que outras stacks não fazem. É **fazer o que toda app SAP precisa fazer com 10% do código.**  
> Schema único → API + UI + auth + deploy. Convention over configuration levado ao extremo."

---

## Checklist do instrutor (na véspera)

- [ ] Repo no GitHub público ou acessível pelo time
- [ ] Todos têm Node 20+, `cds-dk`, `mbt`, `cf` CLI
- [ ] Todos têm conta BTP Trial **ativa** e **com HANA Cloud rodando**
- [ ] Você já fez um `cf deploy` de teste para confirmar quotas
- [ ] Slide rápido com os 5 valores do CAP listados
- [ ] Tem terminal grande, projetor testado, fonte legível
- [ ] `feedbackhub-complete` aberto em outro VS Code pra colar quando alguém travar
