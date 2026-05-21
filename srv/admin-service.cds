using sps.feedback as feedback from '../db/schema';

/**
 * Serviço administrativo — CRUD completo.
 * Apenas usuários com role 'admin' têm acesso.
 */
@(requires: 'admin')
service AdminService @(path: '/admin') {

  entity Treinamentos  as projection on feedback.Treinamentos;
  entity Participantes as projection on feedback.Participantes;
  entity Avaliacoes    as projection on feedback.Avaliacoes;
}
