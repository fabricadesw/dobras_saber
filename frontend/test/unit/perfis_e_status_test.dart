// T1 — Testes de unidade: perfis, status das publicações e Áreas do Conhecimento do CNPq.
// Rodam sem API e sem navegador:  flutter test test/unit
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/app_colors.dart';
import 'package:frontend/models/area_conhecimento.dart';
import 'package:frontend/models/usuario.dart';
import 'package:frontend/providers/auth_provider.dart';

/// Razão de contraste da WCAG 2.2 entre duas cores (1:1 a 21:1).
double contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final maior = la > lb ? la : lb;
  final menor = la > lb ? lb : la;
  return (maior + 0.05) / (menor + 0.05);
}

void main() {
  group('normalizarPerfil (perfis antigos continuam funcionando)', () {
    test('administrador', () {
      for (final p in ['administrador', 'admin', 'adm', 'ADMIN', ' Admin ']) {
        expect(normalizarPerfil(p), 'administrador', reason: p);
      }
    });

    test('professor', () {
      for (final p in ['professor', 'professor coordenador', 'professor_coordenador', 'coordenador', 'docente']) {
        expect(normalizarPerfil(p), 'professor', reason: p);
      }
    });

    test('estudante e qualquer valor desconhecido (menor privilégio)', () {
      for (final p in ['estudante', 'bolsista', 'aluno', 'qualquer', '']) {
        expect(normalizarPerfil(p), 'estudante', reason: p);
      }
      expect(normalizarPerfil(null), 'estudante');
    });
  });

  group('Usuario', () {
    test('rótulos de perfil e status', () {
      expect(Usuario.rotuloPerfil('administrador'), 'Administrador');
      expect(Usuario.rotuloPerfil('professor'), 'Professor');
      expect(Usuario.rotuloPerfil('estudante'), 'Estudante');
      expect(Usuario.rotuloStatus('ativo'), 'Ativo');
      expect(Usuario.rotuloStatus('pendente'), 'Pendente');
      expect(Usuario.rotuloStatus('inativo'), 'Inativo');
    });

    test('fromJson e situação da conta', () {
      final u = Usuario.fromJson({'id': 2, 'nome': 'Prof', 'email': 'p@ifrs.edu.br', 'perfil': 'professor', 'status': 'pendente'});
      expect(u.pendente, isTrue);
      expect(u.ativo, isFalse);
    });
  });

  group('Status da publicação (selo colorido)', () {
    test('nomes exibidos', () {
      expect(AppColors.getStatusLabel('rascunho'), 'Rascunho');
      expect(AppColors.getStatusLabel('submetido'), 'Submetido');
      expect(AppColors.getStatusLabel('em_correcao'), 'Em correção');
      expect(AppColors.getStatusLabel('aprovado'), 'Aprovado');
      expect(AppColors.getStatusLabel('arquivado'), 'Arquivado');
      expect(AppColors.getStatusLabel('desconhecido'), 'Rascunho');
    });

    test('cores', () {
      expect(AppColors.getStatusColor('aprovado'), AppColors.aprovado);
      expect(AppColors.getStatusColor('em_correcao'), AppColors.emCorrecao);
      expect(AppColors.getStatusColor('submetido'), AppColors.submetido);
      expect(AppColors.getStatusColor('arquivado'), AppColors.arquivado);
      expect(AppColors.getStatusColor('APROVADO'), AppColors.aprovado); // ignora maiúsculas
    });

    test('cada estado tem uma cor diferente', () {
      final cores = ['rascunho', 'submetido', 'em_correcao', 'aprovado', 'arquivado']
          .map(AppColors.getStatusColor)
          .toSet();
      expect(cores.length, 5);
    });
  });

  group('Áreas do Conhecimento (CNPq)', () {
    test('fromJson e nome do nível', () {
      final a = AreaConhecimento.fromJson(
          {'codigo': '10303022', 'nome': 'Engenharia de Software', 'nivel': 4, 'codigo_pai': '10303006', 'folha': true});
      expect(a.codigo, '10303022');
      expect(a.nomeNivel, 'Especialidade');
      expect(a.folha, isTrue);
      expect(a.codigoPai, '10303006');
    });

    test('nomes dos quatro níveis', () {
      String nivel(int n) => AreaConhecimento(codigo: '', nome: '', nivel: n).nomeNivel;
      expect(nivel(1), 'Grande área');
      expect(nivel(2), 'Área');
      expect(nivel(3), 'Subárea');
      expect(nivel(4), 'Especialidade');
    });

    test('caminho completo com "›"', () {
      final caminho = [
        AreaConhecimento(codigo: '10000003', nome: 'Ciências Exatas e da Terra', nivel: 1),
        AreaConhecimento(codigo: '10300007', nome: 'Ciência da Computação', nivel: 2),
      ];
      expect(AreaConhecimento.caminhoTexto(caminho), 'Ciências Exatas e da Terra › Ciência da Computação');
      expect(AreaConhecimento.caminhoTexto([]), '');
    });
  });

  group('Contraste WCAG 2.2 — texto normal precisa de pelo menos 4,5:1 (RNF-05)', () {
    const estados = ['rascunho', 'submetido', 'em_correcao', 'aprovado', 'arquivado'];

    for (final estado in estados) {
      test('selo "$estado": texto sobre o fundo do selo', () {
        // Fundo do selo = cor do status com 12% de opacidade sobre fundo branco
        final fundo = Color.alphaBlend(AppColors.getStatusColor(estado).withValues(alpha: 0.12), Colors.white);
        final razao = contraste(AppColors.getStatusTextColor(estado), fundo);
        expect(razao, greaterThanOrEqualTo(4.5), reason: '$estado: ${razao.toStringAsFixed(2)}:1');
      });
    }

    test('texto branco sobre o verde principal (barras e botões)', () {
      expect(contraste(Colors.white, AppColors.greenPrimary), greaterThanOrEqualTo(4.5));
    });

    test('texto branco sobre o verde escuro (cabeçalho do catálogo)', () {
      expect(contraste(Colors.white, AppColors.greenDark), greaterThanOrEqualTo(4.5));
    });

    test('etiqueta do tipo de produto', () {
      expect(contraste(AppColors.tipoProdutoTexto, AppColors.tipoProdutoFundo), greaterThanOrEqualTo(4.5));
    });

    test('texto secundário sobre o fundo das telas', () {
      expect(contraste(AppColors.textSecondary, AppColors.background), greaterThanOrEqualTo(4.5));
    });
  });
}
