# FeedbackHub — Versão Completa

Esta é a versão final do app construído no hands-on. Use para:

- **Instrutor**: consultar durante a apresentação se alguém travar
- **Participantes**: comparar com sua versão depois do hands-on

## Documentos do hands-on

| Arquivo | Para que serve |
|---|---|
| [`ROTEIRO.md`](./ROTEIRO.md) | Script da apresentação bloco a bloco. Inclui falas-chave, timing e os "momentos wow" do CAP. |
| [`PASSO-A-PASSO.md`](./PASSO-A-PASSO.md) | Código completo de cada TODO. Cola direto se precisar destravar alguém. |

## Como rodar localmente

```bash
cd feedbackhub-complete
npm install
cds watch
```

- Abra <http://localhost:4004>
- Login mockado (configurado em `package.json`):
  - `admin` / `admin` — acessa `/admin`
  - `lucas` / `lucas` — usuário comum, pode submeter avaliação
- UI Fiori: <http://localhost:4004/feedback/webapp/index.html>

## Como fazer deploy no BTP Trial

```bash
cf login -a https://api.cf.us10-001.hana.ondemand.com   # ajuste para sua região
mbt build
cf deploy mta_archives/feedbackhub_1.0.0.mtar
```

Depois do deploy:

1. No BTP Cockpit, atribua a **Role Collection `FeedbackHubAdmin`** ao seu usuário
2. Acesse a URL do app router para abrir a UI Fiori
3. Para testar `/admin`, faça login com o usuário que tem a role

## Estrutura do projeto

```
feedbackhub-complete/
├── db/
│   ├── schema.cds                  # modelo de dados
│   └── data/                       # seed CSVs
├── srv/
│   ├── catalog-service.cds         # serviço público + annotations Fiori
│   ├── admin-service.cds           # serviço protegido
│   └── catalog-service.js          # handlers + actions
├── app/
│   └── feedback/                   # Fiori Elements (List Report + Object Page)
├── mta.yaml                        # descritor de deploy BTP
├── xs-security.json                # roles XSUAA
└── package.json
```
