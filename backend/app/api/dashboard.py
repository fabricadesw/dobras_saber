from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from sqlalchemy import func

from app.db.database import get_db
from app.models.publicacao import Publicacao
from app.models.projeto import Projeto
from app.models.categoria import Categoria
from app.models.usuario import Usuario
from app.models.produto import Produto
from app.schemas.dashboard import EstatisticasResponse
from app.api.deps import admin_ou_professor

router = APIRouter()


@router.get("/estatisticas", response_model=EstatisticasResponse)
def obter_estatisticas(
    db: Session = Depends(get_db),
    usuario_atual: Usuario = Depends(admin_ou_professor)
):
    """
    Retorna estatísticas consolidadas e métricas do sistema para o painel administrativo.
    """
    total_publicacoes = db.query(Publicacao).count()

    status_counts = {
        "rascunho": db.query(Publicacao).filter(Publicacao.status == "rascunho").count(),
        "submetido": db.query(Publicacao).filter(Publicacao.status == "submetido").count(),
        "em_correcao": db.query(Publicacao).filter(Publicacao.status == "em_correcao").count(),
        "aprovado": db.query(Publicacao).filter(Publicacao.status == "aprovado").count(),
        "arquivado": db.query(Publicacao).filter(Publicacao.status == "arquivado").count(),
    }

    total_projetos = db.query(Projeto).count()
    total_categorias = db.query(Categoria).count()
    total_usuarios = db.query(Usuario).filter(Usuario.status == "ativo").count()
    usuarios_pendentes = db.query(Usuario).filter(Usuario.status == "pendente").count()
    total_produtos = db.query(Produto).count()

    # Cálculo do espaço físico total consumido pelos anexos (.pdf, .zip, etc.)
    soma_bytes = db.query(func.sum(Produto.tamanho_bytes)).scalar() or 0
    espaco_mb = round(soma_bytes / (1024 * 1024), 2)

    return EstatisticasResponse(
        total_publicacoes=total_publicacoes,
        publicacoes_por_status=status_counts,
        total_projetos=total_projetos,
        total_categorias=total_categorias,
        total_usuarios=total_usuarios,
        usuarios_pendentes=usuarios_pendentes,
        total_produtos=total_produtos,
        espaco_armazenamento_bytes=soma_bytes,
        espaco_armazenamento_mb=espaco_mb
    )