using sps.feedback as feedback from '../db/schema';

/**
 * Serviço público — leitura de treinamentos e submissão de avaliação.
 */
service CatalogService @(path: '/catalog') {

  @readonly
  entity Treinamentos as projection on feedback.Treinamentos;

  @readonly
  entity Avaliacoes as projection on feedback.Avaliacoes
    excluding { createdBy, modifiedBy };

  @requires: 'authenticated-user'
  action submitAvaliacao(
    treinamento  : UUID,
    participante : UUID,
    nota         : Integer,
    comentario   : String,
    recomendaria : Boolean
  ) returns Avaliacoes;

  function mediaTreinamento(treinamento: UUID) returns Decimal;
}

// ─── Anotações Fiori Elements ───────────────────────────────────────
annotate CatalogService.Treinamentos with @(
  UI.HeaderInfo: {
    TypeName      : 'Treinamento',
    TypeNamePlural: 'Treinamentos',
    Title         : { Value: titulo },
    Description   : { Value: instrutor }
  },
  UI.LineItem: [
    { Value: titulo,       Label: 'Título'        },
    { Value: instrutor,    Label: 'Instrutor'     },
    { Value: dataInicio,   Label: 'Início'        },
    { Value: dataFim,      Label: 'Fim'           },
    { Value: cargaHoraria, Label: 'Carga (h)'     }
  ],
  UI.SelectionFields: [ instrutor, dataInicio ],
  UI.Facets: [
    {
      $Type : 'UI.ReferenceFacet',
      Label : 'Detalhes',
      Target: '@UI.FieldGroup#Detalhes'
    },
    {
      $Type : 'UI.ReferenceFacet',
      Label : 'Avaliações',
      Target: 'avaliacoes/@UI.LineItem'
    }
  ],
  UI.FieldGroup #Detalhes: {
    Data: [
      { Value: titulo,       Label: 'Título'      },
      { Value: descricao,    Label: 'Descrição'   },
      { Value: instrutor,    Label: 'Instrutor'   },
      { Value: dataInicio,   Label: 'Início'      },
      { Value: dataFim,      Label: 'Fim'         },
      { Value: cargaHoraria, Label: 'Carga (h)'   }
    ]
  }
);

annotate CatalogService.Avaliacoes with @(
  UI.HeaderInfo: {
    TypeName      : 'Avaliação',
    TypeNamePlural: 'Avaliações',
    Title         : { Value: nota }
  },
  UI.LineItem: [
    { Value: participante.nome, Label: 'Participante' },
    { Value: nota,              Label: 'Nota'         },
    { Value: comentario,        Label: 'Comentário'   },
    { Value: recomendaria,      Label: 'Recomenda?'   }
  ]
);
