# Passo a Passo — Código de Cada TODO

Este documento é o "cola" do instrutor. Quando alguém travar, abra o passo correspondente e cole.

> Todos os caminhos são relativos ao diretório `feedbackhub-starter/` (o que o participante clonou).

---

## Passo 1 — Entidade `Avaliacoes`

**Arquivo**: `db/schema.cds`

Substitua o conteúdo todo por:

```cds
namespace sps.feedback;

using { cuid, managed } from '@sap/cds/common';

entity Treinamentos : cuid, managed {
  titulo       : String(100) not null;
  descricao    : String(500);
  instrutor    : String(100);
  dataInicio   : Date;
  dataFim      : Date;
  cargaHoraria : Integer;
  avaliacoes   : Composition of many Avaliacoes on avaliacoes.treinamento = $self;
}

entity Participantes : cuid, managed {
  nome       : String(100) not null;
  email      : String(100) not 
  cargo      : String(50);
  avaliacoes : Association to many Avaliacoes on avaliacoes.participante = $self;
}

entity Avaliacoes : cuid, managed {
  treinamento  : Association to Treinamentos;
  participante : Association to Participantes;
  nota         : Integer not null @assert.range: [1, 5];
  comentario   : String(500);
  recomendaria : Boolean default true;
}
```

**Verificar**: `cds watch` deve recarregar sem erro. Acesse `http://localhost:4004/$metadata` e veja `Avaliacoes` lá.

**Seed data (opcional, mas recomendado pro Passo 3)**: copie o CSV de exemplo:

```bash
cp ../feedbackhub-complete/db/data/sps.feedback-Avaliacoes.csv db/data/
```

Sem isso, `mediaTreinamento` vai retornar 0 porque não há avaliações no banco.

---

## Passo 2 — Handler de validação

**Arquivo**: `srv/catalog-service.js`

Substitua o conteúdo por:

```js
const cds = require('@sap/cds');

module.exports = cds.service.impl(async function () {
  const { Avaliacoes } = this.entities;

  this.before('CREATE', 'Avaliacoes', async (req) => {
    const { nota, treinamento_ID, participante_ID } = req.data;

    if (nota == null || nota < 1 || nota > 5) {
      return req.error(400, `Nota deve estar entre 1 e 5 (recebido: ${nota})`, 'nota');
    }

    const exists = await SELECT.one.from(Avaliacoes).where({
      treinamento_ID,
      participante_ID
    });
    if (exists) {
      return req.error(409, 'Este participante já avaliou este treinamento');
    }
  });
});
```

**Antes**, descomente em `srv/catalog-service.cds` a projeção:

```cds
@readonly
entity Avaliacoes as projection on feedback.Avaliacoes
  excluding { createdBy, modifiedBy };
```

E em `srv/admin-service.cds`:

```cds
entity Avaliacoes as projection on feedback.Avaliacoes;
```

**Verificar**: o teste de POST com `nota: 10` deve retornar 400.

---

## Passo 3 — Action e function

**Arquivo**: `srv/catalog-service.cds` — adicione dentro do `service CatalogService`:

```cds
@requires: 'authenticated-user'
action submitAvaliacao(
  treinamento  : UUID,
  participante : UUID,
  nota         : Integer,
  comentario   : String,
  recomendaria : Boolean
) returns Avaliacoes;

function mediaTreinamento(treinamento: UUID) returns Decimal;
```

**Arquivo**: `srv/catalog-service.js` — dentro do `cds.service.impl(async function () { ... })`, adicione após o handler de validação:

```js
this.on('submitAvaliacao', async (req) => {
  const { treinamento, participante, nota, comentario, recomendaria } = req.data;

  const novaAvaliacao = {
    treinamento_ID : treinamento,
    participante_ID: participante,
    nota,
    comentario,
    recomendaria   : recomendaria ?? true
  };

  const result = await INSERT.into(Avaliacoes).entries(novaAvaliacao);
  return await SELECT.one.from(Avaliacoes).where({ ID: result.results[0].ID });
});

this.on('mediaTreinamento', async (req) => {
  const { treinamento } = req.data;
  const rows = await SELECT.from(Avaliacoes).where({ treinamento_ID: treinamento });
  if (!rows.length) return 0;
  const soma = rows.reduce((acc, r) => acc + r.nota, 0);
  return Number((soma / rows.length).toFixed(2));
});
```

**Verificar**:
```bash
curl "http://localhost:4004/catalog/mediaTreinamento(treinamento=22222222-2222-2222-2222-222222222222)"
# Deve retornar { "value": 4.5 }
```

---

## Passo 4 — Autorização

**Arquivo**: `srv/admin-service.cds`

Adicione a annotation antes de `service`:

```cds
@(requires: 'admin')
service AdminService @(path: '/admin') {
  entity Treinamentos  as projection on feedback.Treinamentos;
  entity Participantes as projection on feedback.Participantes;
  entity Avaliacoes    as projection on feedback.Avaliacoes;
}
```

**Arquivo**: `package.json` — substitua o bloco `cds.requires.[development]`:

```json
"[development]": {
  "auth": {
    "kind": "mocked",
    "users": {
      "admin": { "password": "admin", "roles": ["admin"] },
      "lucas": { "password": "lucas", "roles": ["authenticated-user"] }
    }
  },
  "db": {
    "kind": "sqlite",
    "credentials": { "url": "db.sqlite" }
  }
}
```

**Verificar**:
```bash
curl -i http://localhost:4004/admin/Treinamentos              # 401
curl -i -u lucas:lucas http://localhost:4004/admin/Treinamentos    # 403
curl -i -u admin:admin http://localhost:4004/admin/Treinamentos    # 200
```

---

## Passo 5 — UI Fiori Elements

### 5a — Annotations no serviço

**Arquivo**: `srv/catalog-service.cds` — adicione ao final:

```cds
annotate CatalogService.Treinamentos with @(
  UI.HeaderInfo: {
    TypeName      : 'Treinamento',
    TypeNamePlural: 'Treinamentos',
    Title         : { Value: titulo },
    Description   : { Value: instrutor }
  },
  UI.LineItem: [
    { Value: titulo,       Label: 'Título'    },
    { Value: instrutor,    Label: 'Instrutor' },
    { Value: dataInicio,   Label: 'Início'    },
    { Value: dataFim,      Label: 'Fim'       },
    { Value: cargaHoraria, Label: 'Carga (h)' }
  ],
  UI.SelectionFields: [ instrutor, dataInicio ],
  UI.Facets: [
    { $Type: 'UI.ReferenceFacet', Label: 'Detalhes',   Target: '@UI.FieldGroup#Detalhes' },
    { $Type: 'UI.ReferenceFacet', Label: 'Avaliações', Target: 'avaliacoes/@UI.LineItem' }
  ],
  UI.FieldGroup #Detalhes: {
    Data: [
      { Value: titulo },
      { Value: descricao },
      { Value: instrutor },
      { Value: dataInicio },
      { Value: dataFim },
      { Value: cargaHoraria }
    ]
  }
);

annotate CatalogService.Avaliacoes with @(
  UI.LineItem: [
    { Value: participante.nome, Label: 'Participante' },
    { Value: nota,              Label: 'Nota'         },
    { Value: comentario,        Label: 'Comentário'   },
    { Value: recomendaria,      Label: 'Recomenda?'   }
  ]
);
```

### 5b — Scaffold da UI

No starter, a UI ainda não existe. Para criá-la rapidamente:

```bash
cds add fiori --y
```

Isso gera `app/feedback/` com `manifest.json`, `index.html`, `Component.js`.

> **Alternativa rápida**: copie a pasta `app/feedback/` direto da versão `feedbackhub-complete/`.

**Verificar**: acesse `http://localhost:4004/feedback/webapp/index.html` — deve abrir o List Report.

---

## Passo 6 — Deploy no BTP

### 6a — Pré-checks

```bash
cf target           # confirma org/space
cf services         # se já tem feedbackhub-db, considere apagar antes
```

### 6b — Build e deploy

```bash
mbt build
cf deploy mta_archives/feedbackhub_1.0.0.mtar
```

Acompanhe os logs. Se algum service binding falhar, normalmente é **quota do trial** ou **HANA pausada**.

### 6c — Atribuir role

1. BTP Cockpit → seu Subaccount → **Security** → **Role Collections**
2. Encontre `FeedbackHubAdmin` (criada pelo deploy via `xs-security.json`)
3. Adicione seu email/usuário
4. Logout e login novamente no app

### 6d — Acessar a app

BTP Cockpit → **HTML5 Applications** → clique em `feedback`. A URL completa segue o padrão:

```
https://<subdomain>.cfapps.<region>.hana.ondemand.com/<app-id>/index.html
```

---

## Troubleshooting comum

| Sintoma | Causa provável | Fix |
|---|---|---|
| `no such table: XService_Entity` no Fiori Preview / OData | `db.sqlite` ficou fora de sincronia após mudança no schema | Pare `cds watch`, apague `db.sqlite`, reinicie. Ou use SQLite em memória (`"url": ":memory:"`) — já configurado nestes projetos |
| `cds watch` não recarrega | Erro de sintaxe no `.cds` | Olhe o terminal — CAP imprime erros com linha |
| 404 em `/catalog/Avaliacoes` | Esqueceu de adicionar à projeção do serviço | Confira `srv/catalog-service.cds` |
| `Cannot find module '@sap/cds'` | `npm install` não rodou | Rode no diretório raiz do projeto |
| 401 em tudo no dev | Mock auth ativo mas sem credenciais | Use `-u admin:admin` ou `-u lucas:lucas` |
| `mbt build` falha | Falta `@sap/cds-dk` global | `npm i -g @sap/cds-dk` |
| `cf deploy` falha em `feedbackhub-db` | HANA Cloud pausada | BTP Cockpit → HANA Cloud Central → Resume |
| Deploy falha por quota | Trial limitado | Apague apps antigas: `cf undeploy feedbackhub --delete-services` |
| UI Fiori carrega vazia | Annotations não geraram metadata novo | Reinicie `cds watch`; force refresh (`Ctrl+F5`) |
