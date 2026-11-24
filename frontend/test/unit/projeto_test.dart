// T1 — Testes de unidade: modelo Projeto e regras de equipe (RN-01, RN-07).
// Rodam sem API e sem navegador:  flutter test test/unit
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/projeto.dart';

/// JSON no formato devolvido por GET /projetos/{id}.
Map<String, dynamic> projetoJson({
  Map<String, dynamic>? coordenador,
  List<Map<String, dynamic>> colaboradores = const [],
  bool arquivado = false,
  String? arquivadoEm,
  bool classificacaoCompleta = true,
}) =>
    {
      'id': 7,
      'nome': 'Redação no ENEM',
      'descricao': 'Competências do texto dissertativo-argumentativo',
      'status': 'concluido',
      'categoria_id': 1,
      'categoria': {'id': 1, 'nome': 'Ensino'},
      'area_codigo': '80202000',
      'area_caminho': [
        {'codigo': '80000002', 'nome': 'Linguística, Letras e Artes', 'nivel': 1},
        {'codigo': '80100007', 'nome': 'Linguística', 'nivel': 2, 'codigo_pai': '80000002'},
        {'codigo': '80108008', 'nome': 'Linguística Aplicada', 'nivel': 3, 'codigo_pai': '80100007'},
      ],
      'classificacao_completa': classificacaoCompleta,
      'coordenador': coordenador,
      'colaboradores': colaboradores,
      'arquivado': arquivado,
      'arquivado_em': arquivadoEm,
    };

const Map<String, dynamic> ana = {'id': 10, 'nome': 'Profa. Ana'};
const Map<String, dynamic> beto = {'id': 11, 'nome': 'Prof. Beto'};
const Map<String, dynamic> carla = {'id': 12, 'nome': 'Profa. Carla'};

void main() {
  group('Projeto.fromJson', () {
    test('lê dados básicos, tipo e área do CNPq', () {
      final p = Projeto.fromJson(projetoJson(coordenador: ana));
      expect(p.id, 7);
      expect(p.nome, 'Redação no ENEM');
      expect(p.status, 'concluido');
      expect(p.categoriaId, 1);
      expect(p.categoriaNome, 'Ensino');
      expect(p.areaCodigo, '80202000');
      expect(p.classificacaoCompleta, isTrue);
      expect(p.areaCaminho.length, 3);
      expect(p.areaTexto, 'Linguística, Letras e Artes › Linguística › Linguística Aplicada');
    });

    test('o último nível de um projeto classificado é marcado como folha', () {
      final p = Projeto.fromJson(projetoJson());
      expect(p.areaCaminho.last.folha, isTrue);
      expect(p.areaCaminho.first.folha, isFalse);
    });

    test('projeto com classificação pendente não marca folha', () {
      final p = Projeto.fromJson(projetoJson(classificacaoCompleta: false));
      expect(p.areaCaminho.last.folha, isFalse);
    });

    test('lê coordenador e colaboradores', () {
      final p = Projeto.fromJson(projetoJson(coordenador: ana, colaboradores: [beto]));
      expect(p.coordenador?.id, 10);
      expect(p.coordenador?.nome, 'Profa. Ana');
      expect(p.colaboradores.map((c) => c.nome), ['Prof. Beto']);
      expect(p.semCoordenador, isFalse);
    });

    test('projeto antigo vem sem coordenador e sem colaboradores', () {
      final json = projetoJson()..remove('colaboradores');
      final p = Projeto.fromJson(json);
      expect(p.coordenador, isNull);
      expect(p.semCoordenador, isTrue);
      expect(p.colaboradores, isEmpty);
    });

    test('lê o arquivamento (data separada do status)', () {
      final p = Projeto.fromJson(projetoJson(arquivado: true, arquivadoEm: '2026-11-09T15:30:00'));
      expect(p.arquivado, isTrue);
      expect(p.arquivadoEm, DateTime(2026, 11, 9, 15, 30));
      expect(p.status, 'concluido'); // ao desarquivar, volta a valer
    });

    test('aceita "titulo" no lugar de "nome" (formato antigo)', () {
      final p = Projeto.fromJson({'id': 1, 'titulo': 'Antigo'});
      expect(p.nome, 'Antigo');
      expect(p.status, 'em_andamento');
      expect(p.arquivado, isFalse);
    });
  });

  group('Regras de equipe', () {
    final comEquipe = Projeto.fromJson(projetoJson(coordenador: ana, colaboradores: [beto]));
    final semEquipe = Projeto.fromJson(projetoJson());

    test('ehCoordenador: só o coordenador', () {
      expect(comEquipe.ehCoordenador(10), isTrue);
      expect(comEquipe.ehCoordenador(11), isFalse); // colaborador
      expect(comEquipe.ehCoordenador(null), isFalse); // não logado
    });

    test('ehMembro: coordenador e colaboradores', () {
      expect(comEquipe.ehMembro(10), isTrue);
      expect(comEquipe.ehMembro(11), isTrue);
      expect(comEquipe.ehMembro(carla['id'] as int), isFalse);
      expect(comEquipe.ehMembro(null), isFalse);
    });

    test('professorPodeAtuar: só a equipe quando há coordenador', () {
      expect(comEquipe.professorPodeAtuar(10), isTrue);
      expect(comEquipe.professorPodeAtuar(11), isTrue);
      expect(comEquipe.professorPodeAtuar(12), isFalse);
    });

    test('professorPodeAtuar: regra de transição — sem coordenador, qualquer professor', () {
      expect(semEquipe.professorPodeAtuar(12), isTrue);
      expect(semEquipe.professorPodeAtuar(99), isTrue);
      expect(semEquipe.ehMembro(12), isFalse); // mas não aparece em "Meus projetos"
    });
  });

  group('Status do projeto', () {
    test('rótulos', () {
      expect(Projeto.rotuloStatus('em_andamento'), 'Em andamento');
      expect(Projeto.rotuloStatus('concluido'), 'Concluído');
      expect(Projeto.rotuloStatus('cancelado'), 'Cancelado');
      expect(Projeto.rotuloStatus('outro'), 'outro');
    });
  });
}
