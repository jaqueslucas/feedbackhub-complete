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
  email      : String(100) not null;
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
