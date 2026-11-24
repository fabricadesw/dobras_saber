import os
import uuid
from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form, status
from sqlalchemy.orm import Session

from app.core.config import settings
from app.db.database import get_db
from app.models.publicacao import Publicacao
from app.models.produto import Produto
from app.models.usuario import Usuario
from app.schemas.produto import ProdutoResponse
from app.api.deps import obter_usuario_atual
from app.api.permissoes import pode_ver, pode_gerenciar_arquivos

router = APIRouter()


def _validar_arquivo(nome: str, tamanho: int) -> str:
    """Aplica as regras de upload (RNF-06). Devolve a extensão em minúsculas."""
    extensao = os.path.splitext(nome or "")[1].lower()
    if extensao not in settings.UPLOAD_EXTENSOES:
        aceitas = ", ".join(e.lstrip(".").upper() for e in settings.UPLOAD_EXTENSOES)
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Tipo de arquivo não permitido. Formatos aceitos: {aceitas}."
        )
    if tamanho == 0:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="O arquivo está vazio.")
    if tamanho > settings.UPLOAD_MAX_MB * 1024 * 1024:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"Arquivo maior que o limite de {settings.UPLOAD_MAX_MB} MB."
        )
    return extensao


@router.post("/publicacoes/{publicacao_id}/produtos/", response_model=ProdutoResponse, status_code=status.HTTP_201_CREATED)
def anexar_produto(
    publicacao_id: int,
    arquivo: UploadFile = File(...),
    declaracao_autorizacao: bool = Form(False),
    db: Session = Depends(get_db),
    usuario_atual: Usuario = Depends(obter_usuario_atual)
):
    """Anexa um arquivo a uma publicação (autor em rascunho/em_correcao, professor ou administrador).

    Aceita PDF, PNG, JPG, DOCX, PPTX, XLSX e ZIP de até 20 MB (configurável no .env).
    RN-08: exige `declaracao_autorizacao=true` (quem envia declara ter autorização para divulgar
    o arquivo); a data do aceite fica gravada no arquivo.
    """
    publicacao = db.query(Publicacao).filter(Publicacao.id == publicacao_id).first()
    if not publicacao:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Publicação não encontrada.")

    # Autor (em rascunho/em_correcao), professor ou administrador
    if not pode_ver(usuario_atual, publicacao):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Publicação não encontrada.")
    if not pode_gerenciar_arquivos(usuario_atual, publicacao):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Você não tem permissão para anexar arquivos nesta publicação."
        )

    # RN-08: a declaração de autorização de divulgação é obrigatória
    if not declaracao_autorizacao:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="É preciso aceitar a declaração de autorização de divulgação (RN-08)."
        )

    # Lê no máximo 1 byte além do limite: basta para saber se passou, sem carregar arquivos enormes
    limite = settings.UPLOAD_MAX_MB * 1024 * 1024
    conteudo = arquivo.file.read(limite + 1)
    extensao = _validar_arquivo(arquivo.filename, len(conteudo))

    os.makedirs(settings.UPLOADS_DIR, exist_ok=True)
    nome_unico = f"{uuid.uuid4()}{extensao}"
    caminho_destino = os.path.join(settings.UPLOADS_DIR, nome_unico)

    try:
        with open(caminho_destino, "wb") as buffer:
            buffer.write(conteudo)
    except OSError as e:
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail=f"Erro ao salvar arquivo: {e}")

    novo_produto = Produto(
        nome_original=arquivo.filename,
        nome_salvo=nome_unico,
        caminho_arquivo=f"/static/uploads/{nome_unico}",
        tipo_mime=arquivo.content_type,
        tamanho_bytes=len(conteudo),
        publicacao_id=publicacao_id,
        # UTC sem fuso (a coluna é TIMESTAMP sem fuso); o app converte para o horário local
        autorizacao_divulgacao_em=datetime.now(timezone.utc).replace(tzinfo=None),
    )
    db.add(novo_produto)
    db.commit()
    db.refresh(novo_produto)
    return novo_produto


@router.delete("/produtos/{produto_id}", status_code=status.HTTP_204_NO_CONTENT)
def remover_produto(
    produto_id: int,
    db: Session = Depends(get_db),
    usuario_atual: Usuario = Depends(obter_usuario_atual)
):
    """Remove o arquivo anexado (autor em rascunho/em_correcao, professor ou administrador)."""
    produto = db.query(Produto).filter(Produto.id == produto_id).first()
    if not produto:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Produto não encontrado.")

    if not pode_gerenciar_arquivos(usuario_atual, produto.publicacao):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Você não tem permissão para excluir este anexo."
        )

    caminho_fisico = os.path.join(settings.UPLOADS_DIR, produto.nome_salvo)
    if os.path.exists(caminho_fisico):
        os.remove(caminho_fisico)

    db.delete(produto)
    db.commit()
    return None
