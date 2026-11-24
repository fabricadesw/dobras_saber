from datetime import datetime, timezone
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import or_
from sqlalchemy.orm import Session

from app.db.database import get_db
from app.models.area_conhecimento import AreaConhecimento, NOMES_NIVEIS, prefixo_hierarquico
from app.models.categoria import Categoria
from app.models.projeto import Projeto
from app.models.projeto_professor import ProjetoProfessor
from app.models.publicacao import Publicacao
from app.models.usuario import Usuario
from app.schemas.projeto import MembroEquipeIn, ProjetoCreate, ProjetoUpdate, ProjetoResponse
from app.api.deps import admin_ou_professor, apenas_admin, obter_usuario_opcional
from app.api.permissoes import pode_gerir_projeto
from app.core.perfis import PapelProjeto, StatusProjeto, StatusPublicacao, StatusUsuario

router = APIRouter()


def _buscar_projeto(db: Session, projeto_id: int) -> Projeto:
    projeto = db.query(Projeto).filter(Projeto.id == projeto_id).first()
    if not projeto:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Projeto não encontrado.")
    return projeto


def _validar_classificacao(db: Session, categoria_id: Optional[int], area_codigo: Optional[str]) -> None:
    """
    Garante a classificação completa do projeto:
    - o tipo (categoria) existe;
    - a área do CNPq existe e é o ÚLTIMO nível disponível naquele ramo.
      Ex.: "Educação Física" (área sem subáreas) é válida;
           "Ciência da Computação" (tem subáreas) não é — falta escolher a subárea.
    """
    if categoria_id is None or not area_codigo:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Classificação pendente: informe o tipo do projeto e a área do conhecimento."
        )
    if not db.query(Categoria).filter(Categoria.id == categoria_id).first():
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Tipo de projeto inválido.")

    area = db.query(AreaConhecimento).filter(AreaConhecimento.codigo == area_codigo).first()
    if not area:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Área do conhecimento inexistente na tabela do CNPq.")
    if not area.folha:
        proximo = NOMES_NIVEIS.get(area.nivel + 1, "nível seguinte")
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Classificação incompleta: escolha a {proximo} de \"{area.nome}\"."
        )


def _professor_ativo(db: Session, usuario_id: Optional[int]) -> Usuario:
    """Só professores ativos entram na equipe de um projeto."""
    usuario = db.query(Usuario).filter(Usuario.id == usuario_id).first() if usuario_id else None
    if usuario is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Professor não encontrado.")
    if not usuario.is_professor:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST,
                            detail="Só professores podem fazer parte da equipe de um projeto.")
    if usuario.status != StatusUsuario.ATIVO.value:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST,
                            detail="Este professor não está ativo no sistema.")
    return usuario


def _exigir_gestao(usuario: Usuario, projeto: Projeto) -> None:
    if not pode_gerir_projeto(usuario, projeto):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Só o coordenador do projeto ou a administração podem fazer esta alteração."
        )


def _exigir_nao_arquivado(projeto: Projeto) -> None:
    if projeto.arquivado:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Projeto arquivado: desarquive-o para fazer alterações."
        )


@router.post("/", response_model=ProjetoResponse, status_code=status.HTTP_201_CREATED)
def criar_projeto(
    projeto_in: ProjetoCreate,
    db: Session = Depends(get_db),
    usuario: Usuario = Depends(admin_ou_professor)
):
    """
    Cria um novo projeto (administrador ou professor). Tipo e área do conhecimento são obrigatórios.
    O professor que cria vira o coordenador; o administrador precisa indicar o coordenador (RN-01).
    """
    _validar_classificacao(db, projeto_in.categoria_id, projeto_in.area_codigo)
    if usuario.is_admin:
        if projeto_in.coordenador_id is None:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST,
                                detail="Informe o professor coordenador do projeto.")
        coordenador = _professor_ativo(db, projeto_in.coordenador_id)
    else:
        coordenador = usuario

    novo_projeto = Projeto(
        nome=projeto_in.nome,
        descricao=projeto_in.descricao,
        status=(projeto_in.status or StatusProjeto.EM_ANDAMENTO).value,
        categoria_id=projeto_in.categoria_id,
        area_codigo=projeto_in.area_codigo,
    )
    novo_projeto.equipe.append(
        ProjetoProfessor(usuario_id=coordenador.id, papel=PapelProjeto.COORDENADOR.value)
    )
    db.add(novo_projeto)
    db.commit()
    db.refresh(novo_projeto)
    return novo_projeto


@router.get("/", response_model=List[ProjetoResponse])
def listar_projetos(
    categoria_id: Optional[int] = Query(None, description="Filtrar pelo tipo do projeto"),
    area: Optional[str] = Query(None, description="Código CNPq de qualquer nível; inclui os níveis abaixo dele"),
    status_filtro: Optional[StatusProjeto] = Query(None, alias="status"),
    busca: Optional[str] = Query(None, description="Parte do nome ou da descrição"),
    pendentes: bool = Query(False, description="Só projetos com classificação pendente"),
    meus: bool = Query(False, description="Só projetos em que o professor logado é da equipe"),
    sem_coordenador: bool = Query(False, description="Só projetos ainda sem coordenador"),
    arquivados: bool = Query(False, description="Incluir os projetos arquivados (por padrão ficam de fora)"),
    db: Session = Depends(get_db),
    usuario: Optional[Usuario] = Depends(obter_usuario_opcional),
):
    """Lista os projetos (público), com filtros por tipo, área do conhecimento, situação, texto e equipe."""
    query = db.query(Projeto)
    if not arquivados:
        query = query.filter(Projeto.arquivado_em.is_(None))
    if meus:
        if usuario is None:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Entre no sistema para ver seus projetos.")
        query = query.filter(Projeto.equipe.any(ProjetoProfessor.usuario_id == usuario.id))
    if sem_coordenador:
        query = query.filter(~Projeto.equipe.any(ProjetoProfessor.papel == PapelProjeto.COORDENADOR.value))
    if categoria_id is not None:
        query = query.filter(Projeto.categoria_id == categoria_id)
    if area:
        item = db.query(AreaConhecimento).filter(AreaConhecimento.codigo == area).first()
        if not item:
            return []
        # Ex.: área "Ciência da Computação" (10300007) -> todos os códigos que começam com "103"
        query = query.filter(Projeto.area_codigo.like(prefixo_hierarquico(item.codigo, item.nivel) + "%"))
    if status_filtro:
        query = query.filter(Projeto.status == status_filtro.value)
    if busca:
        termo = f"%{busca}%"
        query = query.filter(or_(Projeto.nome.ilike(termo), Projeto.descricao.ilike(termo)))
    projetos = query.order_by(Projeto.nome).all()
    if pendentes:
        projetos = [p for p in projetos if not p.classificacao_completa]
    return projetos


@router.get("/{projeto_id}", response_model=ProjetoResponse)
def obter_projeto(projeto_id: int, db: Session = Depends(get_db)):
    """Obtém detalhes de um projeto específico (público)."""
    return _buscar_projeto(db, projeto_id)


@router.put("/{projeto_id}", response_model=ProjetoResponse)
def atualizar_projeto(
    projeto_id: int,
    projeto_in: ProjetoUpdate,
    db: Session = Depends(get_db),
    usuario: Usuario = Depends(admin_ou_professor)
):
    """
    Atualiza dados de um projeto existente (coordenador do projeto ou administrador).
    Depois da alteração o projeto precisa estar com a classificação completa —
    projetos antigos sem classificação precisam ser classificados ao serem editados.
    """
    projeto = _buscar_projeto(db, projeto_id)
    _exigir_gestao(usuario, projeto)
    _exigir_nao_arquivado(projeto)

    # mode="json" converte o Enum de status para o texto gravado no banco
    dados_atualizacao = projeto_in.model_dump(exclude_unset=True, mode="json")
    categoria_final = dados_atualizacao.get("categoria_id", projeto.categoria_id)
    area_final = dados_atualizacao.get("area_codigo", projeto.area_codigo)
    _validar_classificacao(db, categoria_final, area_final)

    for campo, valor in dados_atualizacao.items():
        setattr(projeto, campo, valor)

    # As publicações herdam o tipo do projeto: mantém todas sincronizadas
    db.query(Publicacao).filter(Publicacao.projeto_id == projeto.id).update(
        {Publicacao.categoria_id: projeto.categoria_id}, synchronize_session=False
    )

    db.commit()
    db.refresh(projeto)
    return projeto


@router.delete("/{projeto_id}")
def excluir_projeto(
    projeto_id: int,
    db: Session = Depends(get_db),
    _admin: Usuario = Depends(apenas_admin)
):
    """Exclui um projeto (somente administrador).

    Projetos com publicações vinculadas não podem ser excluídos (RN-01: todo
    produto deve estar vinculado a um projeto). Nesse caso, altere o status do
    projeto para 'concluido' ou 'cancelado'.
    """
    projeto = _buscar_projeto(db, projeto_id)

    em_uso = db.query(Publicacao).filter(Publicacao.projeto_id == projeto_id).count()
    if em_uso:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Projeto possui {em_uso} publicação(ões) vinculada(s). Altere o status para 'concluido' ou 'cancelado' em vez de excluir."
        )

    db.delete(projeto)
    db.commit()
    return {"mensagem": f"Projeto '{projeto.nome}' excluído com sucesso."}


# ---------------------------------------------------------------------------
# Equipe do projeto: coordenador + professores colaboradores (RN-01)
# ---------------------------------------------------------------------------

@router.post("/{projeto_id}/colaboradores", response_model=ProjetoResponse)
def adicionar_colaborador(
    projeto_id: int,
    dados: MembroEquipeIn,
    db: Session = Depends(get_db),
    usuario: Usuario = Depends(admin_ou_professor),
):
    """Adiciona um professor colaborador (coordenador do projeto ou administrador)."""
    projeto = _buscar_projeto(db, projeto_id)
    _exigir_gestao(usuario, projeto)
    _exigir_nao_arquivado(projeto)
    professor = _professor_ativo(db, dados.usuario_id)
    if projeto.membro(professor.id) is not None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT,
                            detail=f"{professor.nome} já faz parte da equipe deste projeto.")
    projeto.equipe.append(ProjetoProfessor(usuario_id=professor.id, papel=PapelProjeto.COLABORADOR.value))
    db.commit()
    db.refresh(projeto)
    return projeto


@router.delete("/{projeto_id}/colaboradores/{usuario_id}", response_model=ProjetoResponse)
def remover_colaborador(
    projeto_id: int,
    usuario_id: int,
    db: Session = Depends(get_db),
    usuario: Usuario = Depends(admin_ou_professor),
):
    """
    Remove um professor colaborador (coordenador do projeto ou administrador).
    O colaborador não sai por conta própria, e o coordenador só é trocado pelo admin.
    """
    projeto = _buscar_projeto(db, projeto_id)
    _exigir_gestao(usuario, projeto)
    _exigir_nao_arquivado(projeto)
    vinculo = projeto.membro(usuario_id)
    if vinculo is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND,
                            detail="Este professor não faz parte da equipe do projeto.")
    if vinculo.papel == PapelProjeto.COORDENADOR.value:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST,
                            detail="O coordenador não pode ser removido; a administração pode trocá-lo.")
    projeto.equipe.remove(vinculo)
    db.commit()
    db.refresh(projeto)
    return projeto


@router.put("/{projeto_id}/coordenador", response_model=ProjetoResponse)
def trocar_coordenador(
    projeto_id: int,
    dados: MembroEquipeIn,
    db: Session = Depends(get_db),
    _admin: Usuario = Depends(apenas_admin),
):
    """
    Define ou troca o coordenador (somente administrador).
    O coordenador anterior sai da equipe; se o novo já era colaborador, é promovido.
    """
    projeto = _buscar_projeto(db, projeto_id)
    _exigir_nao_arquivado(projeto)
    novo = _professor_ativo(db, dados.usuario_id)

    for membro in list(projeto.equipe):
        if membro.papel == PapelProjeto.COORDENADOR.value and membro.usuario_id != novo.id:
            projeto.equipe.remove(membro)

    vinculo = projeto.membro(novo.id)
    if vinculo is None:
        projeto.equipe.append(ProjetoProfessor(usuario_id=novo.id, papel=PapelProjeto.COORDENADOR.value))
    else:
        vinculo.papel = PapelProjeto.COORDENADOR.value
    db.commit()
    db.refresh(projeto)
    return projeto


# ---------------------------------------------------------------------------
# Arquivamento (RF-PRO-03): projeto congelado, publicações aprovadas continuam públicas
# ---------------------------------------------------------------------------

_ROTULOS_STATUS = {
    StatusPublicacao.RASCUNHO.value: "rascunho",
    StatusPublicacao.SUBMETIDO.value: "enviada para avaliação",
    StatusPublicacao.EM_CORRECAO.value: "em correção",
}


@router.post("/{projeto_id}/arquivar", response_model=ProjetoResponse)
def arquivar_projeto(
    projeto_id: int,
    db: Session = Depends(get_db),
    usuario: Usuario = Depends(admin_ou_professor),
):
    """
    Arquiva o projeto (coordenador ou administrador). O projeto fica congelado:
    não pode ser editado nem receber publicações, e as publicações dele também
    não podem ser alteradas. As aprovadas continuam no catálogo público.

    Bloqueado (409) enquanto houver publicações em rascunho, enviadas ou em correção;
    a mensagem lista quais são.
    """
    projeto = _buscar_projeto(db, projeto_id)
    _exigir_gestao(usuario, projeto)
    if projeto.arquivado:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="O projeto já está arquivado.")

    em_andamento = (
        db.query(Publicacao)
        .filter(Publicacao.projeto_id == projeto.id, Publicacao.status.in_(list(_ROTULOS_STATUS)))
        .order_by(Publicacao.titulo)
        .all()
    )
    if em_andamento:
        itens = "; ".join(f"\"{p.titulo}\" ({_ROTULOS_STATUS[p.status]})" for p in em_andamento)
        qtd = len(em_andamento)
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=(f"Não é possível arquivar: {'há 1 publicação' if qtd == 1 else f'há {qtd} publicações'} "
                    f"em andamento neste projeto: {itens}. "
                    "Elas precisam ser aprovadas ou excluídas antes do arquivamento.")
        )

    projeto.arquivado_em = datetime.now(timezone.utc)
    db.commit()
    db.refresh(projeto)
    return projeto


@router.post("/{projeto_id}/desarquivar", response_model=ProjetoResponse)
def desarquivar_projeto(
    projeto_id: int,
    db: Session = Depends(get_db),
    usuario: Usuario = Depends(admin_ou_professor),
):
    """Desarquiva o projeto (coordenador ou administrador). Ele volta ao status que tinha."""
    projeto = _buscar_projeto(db, projeto_id)
    _exigir_gestao(usuario, projeto)
    if not projeto.arquivado:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="O projeto não está arquivado.")
    projeto.arquivado_em = None
    db.commit()
    db.refresh(projeto)
    return projeto
