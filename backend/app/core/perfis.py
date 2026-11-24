"""
Enums centrais do domínio: perfis de usuário e estados.

As colunas no banco continuam como texto (VARCHAR), então nenhuma migração de
schema é necessária. Os Enums garantem que só valores válidos entrem pela API,
e `normalizar_perfil` converte os nomes antigos ("admin", "bolsista",
"professor coordenador"...) para os novos.
"""
from enum import Enum


class Perfil(str, Enum):
    ADMINISTRADOR = "administrador"
    PROFESSOR = "professor"
    ESTUDANTE = "estudante"


class StatusUsuario(str, Enum):
    ATIVO = "ativo"
    INATIVO = "inativo"
    PENDENTE = "pendente"  # cadastro de professor aguardando aprovação do admin


class StatusProjeto(str, Enum):
    EM_ANDAMENTO = "em_andamento"
    CONCLUIDO = "concluido"
    CANCELADO = "cancelado"


class PapelProjeto(str, Enum):
    """Papel do professor na equipe de um projeto."""
    COORDENADOR = "coordenador"
    COLABORADOR = "colaborador"


# Perfis que podem ser escolhidos no cadastro público (nunca administrador)
PERFIS_AUTOCADASTRO = {Perfil.ESTUDANTE, Perfil.PROFESSOR}


class StatusPublicacao(str, Enum):
    RASCUNHO = "rascunho"
    SUBMETIDO = "submetido"
    EM_CORRECAO = "em_correcao"
    APROVADO = "aprovado"
    # Publicação aprovada retirada do catálogo público (RN-06). Fica congelada;
    # ao desarquivar volta a "aprovado". Descartar NÃO é um estado: é excluir.
    ARQUIVADO = "arquivado"


# Nomes usados em versões anteriores do sistema -> perfil atual
PERFIS_LEGADOS = {
    "admin": Perfil.ADMINISTRADOR,
    "adm": Perfil.ADMINISTRADOR,
    "professor coordenador": Perfil.PROFESSOR,
    "professor_coordenador": Perfil.PROFESSOR,
    "coordenador": Perfil.PROFESSOR,
    "docente": Perfil.PROFESSOR,
    "bolsista": Perfil.ESTUDANTE,
    "aluno": Perfil.ESTUDANTE,
}

# Status em que o próprio autor ainda pode editar/excluir/anexar arquivos
STATUS_EDITAVEIS_PELO_AUTOR = {StatusPublicacao.RASCUNHO.value, StatusPublicacao.EM_CORRECAO.value}


def normalizar_perfil(valor) -> Perfil:
    """Converte qualquer grafia aceita (inclusive legada) para o Enum Perfil.

    Lança ValueError para valores desconhecidos.
    """
    if isinstance(valor, Perfil):
        return valor
    texto = str(valor or "").strip().lower()
    if texto in PERFIS_LEGADOS:
        return PERFIS_LEGADOS[texto]
    return Perfil(texto)


def perfil_seguro(valor) -> Perfil:
    """Como normalizar_perfil, mas valores desconhecidos viram ESTUDANTE
    (o perfil com menos privilégios). Usado na leitura de dados já gravados,
    para que um registro inválido no banco não derrube listagens inteiras."""
    try:
        return normalizar_perfil(valor)
    except ValueError:
        return Perfil.ESTUDANTE
