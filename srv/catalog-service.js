const cds = require('@sap/cds');

module.exports = cds.service.impl(async function () {
  const { Avaliacoes } = this.entities;

  // ─── Bloco 2: validação de criação ────────────────────────────────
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

  // ─── Bloco 3: action submitAvaliacao ──────────────────────────────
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

  // ─── Bloco 3: function mediaTreinamento ───────────────────────────
  this.on('mediaTreinamento', async (req) => {
    const { treinamento } = req.data;
    const rows = await SELECT.from(Avaliacoes).where({ treinamento_ID: treinamento });
    if (!rows.length) return 0;
    const soma = rows.reduce((acc, r) => acc + r.nota, 0);
    return Number((soma / rows.length).toFixed(2));
  });
});
