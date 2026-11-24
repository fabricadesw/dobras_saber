import os
from datetime import datetime, timezone
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import or_
from sqlalchemy.orm import Session, Query as SAQuery

from app.core.config import settings
from app.core.perfis import PapelProjeto, StatusProjeto, StatusPublicacao, STATUS_EDITAVEIS_PELO_AUTOR
from app.db.database import get_db
from app.models.publicacao import Publicacao
from app.models.usuario import Usuario
from app.models.categoria import Categoria
from app.models.projeto import Projeto
from app.models.projeto_professor import ProjetoProfessor
from app.models.area_conhecimento import AreaConhecimento, prefixo_hierarquico
from app.schemas.publicacao import (
    PublicacaoCreate,
    PublicacaoUpdate,
    PublicacaoResponse,
    AvaliacaoPublicacao,
    ArquivamentoPublicacao,
)
from app.api.deps import (
    obter_usuario_atual,
    obter_usuario_opcional,
    admin_ou_professor,
    apenas_professor,
)
from app.api.permissoes import pode_ver, pode_editar, pode_excluir, pode_ver_parecer, pode_avaliar, pode_arquivar

router = APIRouter()


# ---------------------------------------------------------------------------
# Auxiliares
# ---------------------------------------------------------------------------

def _buscar_publicacao(db: Session, publicacao_id: int) -> Publicacao:
    publicacao = db.query(Publicacao).filter(Publicacao.id == publicacao_id).first()
    if not publicacao:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Publicação não encontrada.")
    return publicacao


def _projeto_para_publicacao(db: Session, projeto_id: Optional[int], projeto_atual_id: Optional[int] = None) -> Projeto:
    """
    Valida o projeto de uma publicação (RN-01: toda publicação pertence a um projeto).

    Para vincular um projeto NOVO à publicação, ele precisa estar classificado
    (tipo + área do CNPq) e em andamento. Manter o projeto que a publicação já
    tem é sempre permitido, mesmo que ele tenha sido concluído depois.
    """
    if projeto_id is None:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Escolha o projeto ao qual a publicação pertence."
        )
    projeto = db.query(Projeto).filter(Projeto.id == projeto_id).first()
    if not projeto:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Projeto especificado não existe.")
    if projeto.id != projeto_atual_id:
        if projeto.arquivado:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Este projeto está arquivado e não pode receber publicações."
            )
        if not projeto.classificacao_completa:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Este projeto ainda não foi classificado (tipo e área do conhecimento) e não pode receber publicações."
            )
        if projeto.status != StatusProjeto.EM_ANDAMENTO.value:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Só é possível vincular publicações a projetos em andamento."
            )
    return projeto


def _herdar_tipo(publicacao: Publicacao, projeto: Projeto) -> None:
    """A publicação usa o tipo (categoria) do projeto. Projetos antigos sem tipo mantêm o atual."""
    if projeto.categoria_id is not None:
        publicacao.categoria_id = projeto.categoria_id


def _aplicar_filtros(
    query: SAQuery,
    status_filtro: Optional[StatusPublicacao] = None,
    categoria_id: Optional[int] = None,
    projeto_id: Optional[int] = None,
    autor_id: Optional[int] = None,
    busca: Optional[str] = None,
    area: Optional[str] = None,
    db: Optional[Session] = None,
    tipo_produto: Optional[str] = None,
) -> SAQuery:
    if tipo_produto:
        query = query.filter(Publicacao.tipo_produto == tipo_produto)
    if status_filtro:
        query = query.filter(Publicacao.status == status_filtro.value)
    if categoria_id is not None:
        query = query.filter(Publicacao.categoria_id == categoria_id)
    if projeto_id is not None:
        query = query.filter(Publicacao.projeto_id == projeto_id)
    if autor_id is not None:
        query = query.filter(Publicacao.autor_id == autor_id)
    if area and db is not None:
        # Área de qualquer nível do CNPq: inclui as publicações dos projetos nos níveis abaixo
        item = db.query(AreaConhecimento).filter(AreaConhecimento.codigo == area).first()
        prefixo = prefixo_hierarquico(item.codigo, item.nivel) if item else "-"
        query = query.join(Projeto, Publicacao.projeto_id == Projeto.id).filter(
            Projeto.area_codigo.like(prefixo + "%")
        )
    if busca:
        termo = f"%{busca}%"
        query = query.filter(
            or_(
                Publicacao.titulo.ilike(termo),
                Publicacao.resumo.ilike(termo),
                Publicacao.conteudo.ilike(termo),
                Publicacao.instrucoes_uso.ilike(termo),
            )
        )
    return query


class Paginacao:
    """Aceita tanto 'skip' (usado pelo Flutter) quanto 'pagina'."""

    def __init__(
        self,
        pagina: Optional[int] = Query(None, ge=1, description="Número da página"),
        limite: int = Query(50, ge=1, le=100, description="Itens por página"),
        skip: Optional[int] = Query(None, ge=0, description="Registros a ignorar (offset)"),
    ):
        self.limite = limite
        if skip is not None:
            self.offset = skip
        elif pagina is not None:
            self.offset = (pagina - 1) * limite
        else:
            self.offset = 0

    def aplicar(self, query: SAQuery, mais_recentes_primeiro: bool = True) -> list:
        ordem = Publicacao.data_criacao.desc() if mais_recentes_primeiro else Publicacao.data_criacao.asc()
        return query.order_by(ordem).offset(self.offset).limit(self.limite).all()


def _versao_publica(publicacao: Publicacao) -> PublicacaoResponse:
    """Publicação sem os dados internos da avaliação (parecer, avaliador e motivo do arquivamento).
    Gera uma cópia da resposta: o registro no banco não é alterado."""
    return PublicacaoResponse.model_validate(publicacao).model_copy(
        update={"parecer_professor": None, "avaliador_id": None, "motivo_arquivamento": None}
    )


def _sem_email_do_autor(resposta: PublicacaoResponse) -> PublicacaoResponse:
    """Resposta sem o e-mail do autor, para visitantes não autenticados (LGPD: minimização)."""
    return resposta.model_copy(update={"autor": resposta.autor.model_copy(update={"email": None})})


def _remover_arquivos_fisicos(publicacao: Publicacao) -> None:
    for produto in publicacao.produtos:
        caminho = os.path.join(settings.UPLOADS_DIR, produto.nome_salvo)
        if os.path.exists(caminho):
            os.remove(caminho)


# ---------------------------------------------------------------------------
# Listagens
# ---------------------------------------------------------------------------

@router.get("/", response_model=List[PublicacaoResponse])
def listar_publicacoes_publicas(
    categoria_id: Optional[int] = Query(None, description="Filtrar por categoria"),
    projeto_id: Optional[int] = Query(None, description="Filtrar por projeto"),
    area: Optional[str] = Query(None, description="Código CNPq de qualquer nível (inclui os níveis abaixo)"),
    busca: Optional[str] = Query(None, description="Buscar termo no título, resumo, conteúdo ou instruções de uso"),
    tipo_produto: Optional[str] = Query(None, description="Código do tipo de produto (GET /tipos-produto/)"),
    paginacao: Paginacao = Depends(),
    db: Session = Depends(get_db),
):
    """
    Consulta pública (RF-VIS-01 / RN-03): retorna **somente publicações aprovadas**.
    Não exige login.
    """
    query = db.query(Publicacao).filter(Publicacao.status == StatusPublicacao.APROVADO.value)
    query = _aplicar_filtros(query, categoria_id=categoria_id, projeto_id=projeto_id, busca=busca, area=area, db=db,
                             tipo_produto=tipo_produto)
    # Catálogo público: nunca expõe o parecer do professor nem o e-mail do autor
    return [_sem_email_do_autor(_versao_publica(p)) for p in paginacao.aplicar(query)]


@router.get("/minhas", response_model=List[PublicacaoResponse])
def listar_minhas_publicacoes(
    status_filtro: Optional[StatusPublicacao] = Query(None, alias="status", description="Filtrar por status"),
    busca: Optional[str] = Query(None),
    tipo_produto: Optional[str] = Query(None),
    paginacao: Paginacao = Depends(),
    db: Session = Depends(get_db),
    usuario_atual: Usuario = Depends(obter_usuario_atual),
):
    """Publicações do usuário logado, em qualquer status (RF-EST-04)."""
    query = db.query(Publicacao).filter(Publicacao.autor_id == usuario_atual.id)
    query = _aplicar_filtros(query, status_filtro=status_filtro, busca=busca, tipo_produto=tipo_produto)
    return paginacao.aplicar(query)


@router.get("/gestao", response_model=List[PublicacaoResponse])
def listar_publicacoes_gestao(
    status_filtro: Optional[StatusPublicacao] = Query(None, alias="status", description="Filtrar por status"),
    categoria_id: Optional[int] = Query(None),
    projeto_id: Optional[int] = Query(None),
    autor_id: Optional[int] = Query(None),
    area: Optional[str] = Query(None, description="Código CNPq de qualquer nível"),
    busca: Optional[str] = Query(None),
    tipo_produto: Optional[str] = Query(None),
    paginacao: Paginacao = Depends(),
    db: Session = Depends(get_db),
    _usuario: Usuario = Depends(admin_ou_professor),
):
    """Todas as publicações, em qualquer status (administrador e professor — RF-ADM-03)."""
    query = _aplicar_filtros(
        db.query(Publicacao),
        tipo_produto=tipo_produto,
        status_filtro=status_filtro,
        categoria_id=categoria_id,
        projeto_id=projeto_id,
        autor_id=autor_id,
        busca=busca,
        area=area,
        db=db,
    )
    return paginacao.aplicar(query)


@router.get("/pendentes", response_model=List[PublicacaoResponse])
def listar_publicacoes_pendentes(
    paginacao: Paginacao = Depends(),
    db: Session = Depends(get_db),
    usuario: Usuario = Depends(admin_ou_professor),
):
    """
    Fila de revisão: publicações com status 'submetido', das mais antigas para as mais novas.
    O professor vê só as dos projetos da sua equipe (e, na transição, as de projetos ainda
    sem coordenador). O administrador vê a fila inteira, só para consulta (RN-07).
    """
    query = db.query(Publicacao).filter(Publicacao.status == StatusPublicacao.SUBMETIDO.value)
    if not usuario.is_admin:
        sem_coordenador = ~Projeto.equipe.any(ProjetoProfessor.papel == PapelProjeto.COORDENADOR.value)
        da_equipe = Projeto.equipe.any(ProjetoProfessor.usuario_id == usuario.id)
        query = query.filter(or_(
            Publicacao.projeto_id.is_(None),
            Publicacao.projeto.has(or_(da_equipe, sem_coordenador)),
        ))
    return paginacao.aplicar(query, mais_recentes_primeiro=False)


# ---------------------------------------------------------------------------
# CRUD
# ---------------------------------------------------------------------------

@router.post("/", response_model=PublicacaoResponse, status_code=status.HTTP_201_CREATED)
def criar_publicacao(
    publicacao_in: PublicacaoCreate,
    db: Session = Depends(get_db),
    usuario_atual: Usuario = Depends(obter_usuario_atual)
):
    """
    Cria uma nova publicação com status inicial 'rascunho' vinculada ao autor autenticado.
    O projeto é obrigatório (classificado e em andamento); o tipo é herdado dele.
    """
    projeto = _projeto_para_publicacao(db, publicacao_in.projeto_id)

    nova_publicacao = Publicacao(
        titulo=publicacao_in.titulo,
        resumo=publicacao_in.resumo,
        conteudo=publicacao_in.conteudo,
        instrucoes_uso=publicacao_in.instrucoes_uso,
        tipo_produto=publicacao_in.tipo_produto,
        autor_id=usuario_atual.id,
        projeto_id=projeto.id,
        status=StatusPublicacao.RASCUNHO.value,
    )
    _herdar_tipo(nova_publicacao, projeto)
    db.add(nova_publicacao)
    db.commit()
    db.refresh(nova_publicacao)
    return nova_publicacao


@router.get("/{publicacao_id}", response_model=PublicacaoResponse)
def obter_publicacao(
    publicacao_id: int,
    db: Session = Depends(get_db),
    usuario: Optional[Usuario] = Depends(obter_usuario_opcional),
):
    """
    Detalhes de uma publicação.
    Aprovadas são públicas; as demais só aparecem para o autor, professores e administradores
    (para os outros, a resposta é 404, sem revelar que a publicação existe).
    O parecer do professor só é enviado ao autor, a professores e a administradores.
    O e-mail do autor só é enviado a quem está autenticado (LGPD: minimização de dados).
    """
    publicacao = _buscar_publicacao(db, publicacao_id)
    if not pode_ver(usuario, publicacao):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Publicação não encontrada.")
    # Parecer só para o autor, professores e administradores
    resposta = (
        PublicacaoResponse.model_validate(publicacao)
        if pode_ver_parecer(usuario, publicacao)
        else _versao_publica(publicacao)
    )
    # Visitante (sem login) não recebe o e-mail do autor
    return _sem_email_do_autor(resposta) if usuario is None else resposta


@router.put("/{publicacao_id}", response_model=PublicacaoResponse)
def atualizar_publicacao(
    publicacao_id: int,
    publicacao_in: PublicacaoUpdate,
    db: Session = Depends(get_db),
    usuario_atual: Usuario = Depends(obter_usuario_atual)
):
    """
    Altera os dados de uma publicação.
    - Autor: somente enquanto estiver em 'rascunho' ou 'em_correcao'.
    - Professor e administrador: em qualquer status.
    """
    publicacao = _buscar_publicacao(db, publicacao_id)

    if not pode_ver(usuario_atual, publicacao):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Publicação não encontrada.")
    if not pode_editar(usuario_atual, publicacao):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Você não pode alterar esta publicação no status '{publicacao.status}'."
        )

    dados_atualizacao = publicacao_in.model_dump(exclude_unset=True)
    dados_atualizacao.pop("categoria_id", None)  # o tipo vem do projeto

    # Projeto final: o enviado ou o atual. Publicações antigas sem projeto
    # precisam escolher um ao serem editadas.
    projeto_id_final = dados_atualizacao.get("projeto_id", publicacao.projeto_id)
    projeto = _projeto_para_publicacao(db, projeto_id_final, projeto_atual_id=publicacao.projeto_id)

    # Tipo de produto (RN-14): não pode ser apagado; publicação antiga precisa escolher um
    if "tipo_produto" in dados_atualizacao and dados_atualizacao["tipo_produto"] is None:
        dados_atualizacao.pop("tipo_produto")
    if publicacao.tipo_produto is None and not dados_atualizacao.get("tipo_produto"):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Escolha o tipo de produto da publicação."
        )

    for campo, valor in dados_atualizacao.items():
        setattr(publicacao, campo, valor)
    _herdar_tipo(publicacao, projeto)

    db.commit()
    db.refresh(publicacao)
    return publicacao


@router.delete("/{publicacao_id}")
def deletar_publicacao(
    publicacao_id: int,
    db: Session = Depends(get_db),
    usuario_atual: Usuario = Depends(obter_usuario_atual)
):
    """
    Remove uma publicação e seus arquivos.
    - Autor: somente enquanto estiver em 'rascunho' ou 'em_correcao'.
    - Professor e administrador: em qualquer status.
    """
    publicacao = _buscar_publicacao(db, publicacao_id)

    if not pode_ver(usuario_atual, publicacao):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Publicação não encontrada.")
    if not pode_excluir(usuario_atual, publicacao):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Sem permissão para remover esta publicação."
        )

    _remover_arquivos_fisicos(publicacao)
    db.delete(publicacao)
    db.commit()
    return {"mensagem": "Publicação removida com sucesso."}


# ---------------------------------------------------------------------------
# Fluxo de publicação
# ---------------------------------------------------------------------------

@router.post("/{publicacao_id}/submeter", response_model=PublicacaoResponse)
def submeter_publicacao(
    publicacao_id: int,
    db: Session = Depends(get_db),
    usuario_atual: Usuario = Depends(obter_usuario_atual)
):
    """Autor envia a publicação ('rascunho' ou 'em_correcao') para avaliação do professor."""
    publicacao = _buscar_publicacao(db, publicacao_id)

    if publicacao.autor_id != usuario_atual.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Apenas o autor pode submeter esta publicação."
        )

    if publicacao.status not in STATUS_EDITAVEIS_PELO_AUTOR:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Não é possível submeter uma publicação com status '{publicacao.status}'."
        )

    publicacao.status = StatusPublicacao.SUBMETIDO.value
    db.commit()
    db.refresh(publicacao)
    return publicacao


@router.post("/{publicacao_id}/avaliar", response_model=PublicacaoResponse)
def avaliar_publicacao(
    publicacao_id: int,
    avaliacao: AvaliacaoPublicacao,
    db: Session = Depends(get_db),
    professor: Usuario = Depends(apenas_professor)
):
    """
    Professor aprova ou devolve uma publicação submetida (RF-PRO-02).
    - acao = "aprovar": publicação fica visível ao público.
    - acao = "devolver": volta ao aluno como 'em_correcao'; o parecer é obrigatório.

    Pela RN-07, a decisão acadêmica é do professor — o administrador não avalia.
    Só a equipe do projeto (coordenador e colaboradores) avalia; projeto ainda sem
    coordenador aceita qualquer professor (regra de transição).
    """
    publicacao = _buscar_publicacao(db, publicacao_id)

    if not pode_avaliar(professor, publicacao):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Só os professores da equipe do projeto podem avaliar esta publicação."
        )

    if publicacao.status != StatusPublicacao.SUBMETIDO.value:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Apenas publicações com status 'submetido' podem ser avaliadas."
        )

    acao = avaliacao.acao.strip().lower()
    parecer = (avaliacao.parecer or "").strip() or None

    if acao == "aprovar":
        publicacao.status = StatusPublicacao.APROVADO.value
    elif acao == "devolver":
        if not parecer:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="É obrigatório fornecer um parecer explicando as correções necessárias ao devolver."
            )
        publicacao.status = StatusPublicacao.EM_CORRECAO.value
    else:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Ação inválida. Use 'aprovar' ou 'devolver'."
        )

    publicacao.parecer_professor = parecer
    publicacao.avaliador_id = professor.id

    db.commit()
    db.refresh(publicacao)
    return publicacao


# ---------------------------------------------------------------------------
# Arquivamento de publicação aprovada (RN-06, RF-PRO-03)
# ---------------------------------------------------------------------------

def _publicacao_para_arquivar(db: Session, publicacao_id: int, usuario: Usuario) -> Publicacao:
    publicacao = _buscar_publicacao(db, publicacao_id)
    if not pode_ver(usuario, publicacao):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Publicação não encontrada.")
    if publicacao.projeto is not None and publicacao.projeto.arquivado:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="O projeto desta publicação está arquivado: desarquive o projeto primeiro."
        )
    if not pode_arquivar(usuario, publicacao):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Só os professores da equipe do projeto ou a administração podem arquivar esta publicação."
        )
    return publicacao


@router.post("/{publicacao_id}/arquivar", response_model=PublicacaoResponse)
def arquivar_publicacao(
    publicacao_id: int,
    dados: ArquivamentoPublicacao,
    db: Session = Depends(get_db),
    usuario: Usuario = Depends(admin_ou_professor),
):
    """
    Retira uma publicação APROVADA do catálogo público (RN-06). O motivo é obrigatório
    e só o autor, professores e administradores o veem. A publicação fica congelada
    (sem edição, anexos ou exclusão) até ser desarquivada.
    """
    publicacao = _publicacao_para_arquivar(db, publicacao_id, usuario)
    if publicacao.status != StatusPublicacao.APROVADO.value:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Só publicações aprovadas podem ser arquivadas."
        )
    motivo = (dados.motivo or "").strip()
    if not motivo:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Informe o motivo do arquivamento.")

    publicacao.status = StatusPublicacao.ARQUIVADO.value
    publicacao.motivo_arquivamento = motivo
    publicacao.arquivado_em = datetime.now(timezone.utc)
    db.commit()
    db.refresh(publicacao)
    return publicacao


@router.post("/{publicacao_id}/desarquivar", response_model=PublicacaoResponse)
def desarquivar_publicacao(
    publicacao_id: int,
    db: Session = Depends(get_db),
    usuario: Usuario = Depends(admin_ou_professor),
):
    """Desarquiva: a publicação volta a 'aprovado' e reaparece no catálogo. O motivo é apagado."""
    publicacao = _publicacao_para_arquivar(db, publicacao_id, usuario)
    if publicacao.status != StatusPublicacao.ARQUIVADO.value:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="A publicação não está arquivada.")
    publicacao.status = StatusPublicacao.APROVADO.value
    publicacao.motivo_arquivamento = None
    publicacao.arquivado_em = None
    db.commit()
    db.refresh(publicacao)
    return publicacao
