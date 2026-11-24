"""
Regras de quem pode ver / editar / excluir uma publicação.

Ficam centralizadas aqui para que publicações e produtos (anexos) usem
exatamente a mesma regra.

| Ação                         | Estudante (autor)                 | Professor                  | Administrador |
|------------------------------|-----------------------------------|----------------------------|---------------|
| Ver publicação não aprovada  | só as próprias                    | todas                      | todas         |
| Editar / anexar arquivos     | próprias, em rascunho/em_correcao | dos projetos da sua equipe | todas         |
| Excluir                      | próprias, em rascunho/em_correcao | dos projetos da sua equipe | todas         |
| Submeter para avaliação      | próprias                          | próprias                   | próprias      |
| Aprovar / devolver           | não                               | dos projetos da sua equipe | não (RN-07)   |
| Ver parecer do professor     | só nas próprias                   | todas                      | todas         |
| Arquivar / desarquivar       | não                               | dos projetos da sua equipe | todas         |
| Ver motivo do arquivamento   | só nas próprias                   | todas                      | todas         |

Publicação arquivada (RN-06) sai do catálogo e fica congelada: ninguém edita,
anexa ou exclui até ser desarquivada (volta a "aprovado"). Descartar = excluir.

Regra de transição: projeto ainda SEM coordenador (projetos antigos) é tratado
como se todos os professores fossem da equipe, para que nenhuma publicação fique
travada. Quando o admin define o coordenador, passa a valer a regra da equipe.
O professor também edita as próprias publicações como autor (rascunho/em_correcao).

Projeto: editar, gerenciar colaboradores e arquivar/desarquivar -> coordenador e admin;
trocar o coordenador -> só admin. Projeto arquivado fica congelado: nem ele nem suas
publicações podem ser alterados (nem pelo admin) até ser desarquivado.
"""
from typing import Optional

from app.core.perfis import Perfil, PapelProjeto, StatusPublicacao, STATUS_EDITAVEIS_PELO_AUTOR
from app.models.projeto import Projeto
from app.models.publicacao import Publicacao
from app.models.usuario import Usuario

PERFIS_GESTORES = {Perfil.ADMINISTRADOR, Perfil.PROFESSOR}


def eh_gestor(usuario: Optional[Usuario]) -> bool:
    return usuario is not None and usuario.perfil_enum in PERFIS_GESTORES


def eh_autor(usuario: Optional[Usuario], publicacao: Publicacao) -> bool:
    return usuario is not None and publicacao.autor_id == usuario.id


def pode_ver(usuario: Optional[Usuario], publicacao: Publicacao) -> bool:
    if publicacao.status == StatusPublicacao.APROVADO.value:
        return True
    return eh_gestor(usuario) or eh_autor(usuario, publicacao)


# --- Equipe do projeto ------------------------------------------------------

def eh_da_equipe(usuario: Optional[Usuario], projeto: Optional[Projeto]) -> bool:
    """Professor da equipe do projeto. Projeto sem coordenador (ou publicação antiga
    sem projeto) vale para qualquer professor — regra de transição."""
    if usuario is None or not usuario.is_professor:
        return False
    if projeto is None or not projeto.tem_coordenador:
        return True
    return projeto.membro(usuario.id) is not None


def eh_coordenador(usuario: Optional[Usuario], projeto: Projeto) -> bool:
    if usuario is None:
        return False
    vinculo = projeto.membro(usuario.id)
    return vinculo is not None and vinculo.papel == PapelProjeto.COORDENADOR.value


def pode_gerir_projeto(usuario: Optional[Usuario], projeto: Projeto) -> bool:
    """Editar os dados do projeto e adicionar/remover colaboradores."""
    if usuario is None:
        return False
    return usuario.is_admin or eh_coordenador(usuario, projeto)


# --- Publicações -------------------------------------------------------------

def projeto_arquivado(publicacao: Publicacao) -> bool:
    return publicacao.projeto is not None and publicacao.projeto.arquivado


def pode_editar(usuario: Optional[Usuario], publicacao: Publicacao) -> bool:
    if usuario is None:
        return False
    # Projeto arquivado: publicações congeladas para todos (decisão do autor, 09/11).
    # Para corrigir, desarquive o projeto, corrija e arquive de novo.
    if projeto_arquivado(publicacao):
        return False
    # Publicação arquivada: congelada para todos; desarquive para alterar ou excluir.
    if publicacao.status == StatusPublicacao.ARQUIVADO.value:
        return False
    if usuario.is_admin:
        return True
    if eh_autor(usuario, publicacao) and publicacao.status in STATUS_EDITAVEIS_PELO_AUTOR:
        return True
    return eh_da_equipe(usuario, publicacao.projeto)


def pode_arquivar(usuario: Optional[Usuario], publicacao: Publicacao) -> bool:
    """Arquivar (aprovada -> arquivada) ou desarquivar: professor da equipe do projeto
    ou administrador. Publicações de projeto arquivado ficam congeladas."""
    if usuario is None or projeto_arquivado(publicacao):
        return False
    return usuario.is_admin or eh_da_equipe(usuario, publicacao.projeto)


def pode_avaliar(usuario: Optional[Usuario], publicacao: Publicacao) -> bool:
    """Aprovar/devolver: só professor da equipe do projeto (RN-07: o admin não avalia)."""
    return eh_da_equipe(usuario, publicacao.projeto)


def pode_ver_parecer(usuario: Optional[Usuario], publicacao: Publicacao) -> bool:
    """O parecer da avaliação é interno: só o autor, professores e administradores o veem.
    Visitantes e outros estudantes recebem a publicação sem o parecer."""
    return eh_gestor(usuario) or eh_autor(usuario, publicacao)


# Hoje a regra de exclusão é a mesma da edição; fica separada para poder mudar depois.
pode_excluir = pode_editar
pode_gerenciar_arquivos = pode_editar
