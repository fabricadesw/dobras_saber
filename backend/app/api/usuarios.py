import secrets
from datetime import datetime, timedelta, timezone
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import or_
from sqlalchemy.orm import Session

from app.api.deps import obter_usuario_atual, obter_usuario_opcional, apenas_admin, admin_ou_professor
from app.core.perfis import Perfil, StatusUsuario, PERFIS_AUTOCADASTRO
from app.db.database import get_db
from app.models.usuario import Usuario
from app.models.publicacao import Publicacao
from app.schemas.usuario import (
    UsuarioCreate,
    UsuarioUpdate,
    UsuarioAutoUpdate,
    UsuarioResponse,
    EsqueciSenhaRequest,
    RedefinirSenhaRequest
)
from app.core.security import gerar_hash_senha

router = APIRouter()

# Recuperação de senha em MODO DE DESENVOLVIMENTO (decisão D2, opção a):
# o código fica em memória e é exibido no terminal do servidor; o envio por e-mail
# é trabalho futuro (opção a2). Cada código vale VALIDADE_CODIGO e só pode ser usado uma vez.
VALIDADE_CODIGO = timedelta(minutes=30)
tokens_recuperacao: dict[str, tuple[str, datetime]] = {}  # e-mail -> (código, expira_em)

MENSAGEM_CODIGO_GERADO = "Se o e-mail estiver cadastrado, um código de recuperação foi gerado."
MENSAGEM_CODIGO_INVALIDO = "Código inválido ou expirado. Solicite um novo código."


def _agora() -> datetime:
    return datetime.now(timezone.utc)


def _buscar_usuario(db: Session, usuario_id: int) -> Usuario:
    usuario = db.query(Usuario).filter(Usuario.id == usuario_id).first()
    if not usuario:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Usuário não encontrado")
    return usuario


# ---------------------------------------------------------------------------
# Rotas do próprio usuário
# ---------------------------------------------------------------------------

@router.get("/me", response_model=UsuarioResponse)
def obter_perfil_logado(usuario_atual: Usuario = Depends(obter_usuario_atual)):
    """Retorna os dados do usuário atualmente autenticado no sistema."""
    return usuario_atual


@router.put("/me", response_model=UsuarioResponse)
def atualizar_perfil_logado(
    dados: UsuarioAutoUpdate,
    db: Session = Depends(get_db),
    usuario_atual: Usuario = Depends(obter_usuario_atual),
):
    """Permite ao usuário logado alterar o próprio nome e senha (não altera perfil)."""
    if dados.nome is not None:
        usuario_atual.nome = dados.nome
    if dados.senha is not None:
        usuario_atual.senha_hash = gerar_hash_senha(dados.senha)
    db.commit()
    db.refresh(usuario_atual)
    return usuario_atual


# ---------------------------------------------------------------------------
# Cadastro (público ou feito pelo admin)
# ---------------------------------------------------------------------------

@router.post("/", response_model=UsuarioResponse, status_code=status.HTTP_201_CREATED)
def criar_usuario(
    usuario: UsuarioCreate,
    db: Session = Depends(get_db),
    usuario_logado: Optional[Usuario] = Depends(obter_usuario_opcional),
):
    """
    Cadastro de usuário.
    - Cadastro público (tela de cadastro):
        * estudante -> conta ativa na hora;
        * professor -> conta **pendente** até o administrador aprovar;
        * administrador -> não permitido.
    - Administrador logado ("Novo usuário" no painel): qualquer perfil, conta já ativa.
    """
    db_usuario = db.query(Usuario).filter(Usuario.email == usuario.email).first()
    if db_usuario:
        raise HTTPException(status_code=400, detail="Email já registado")

    perfil = usuario.perfil or Perfil.ESTUDANTE

    if usuario_logado is not None and usuario_logado.is_admin:
        status_inicial = StatusUsuario.ATIVO
    else:
        if perfil not in PERFIS_AUTOCADASTRO:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Não é permitido se cadastrar com este perfil."
            )
        status_inicial = StatusUsuario.PENDENTE if perfil == Perfil.PROFESSOR else StatusUsuario.ATIVO

    novo_usuario = Usuario(
        nome=usuario.nome,
        email=usuario.email,
        senha_hash=gerar_hash_senha(usuario.senha),
        perfil=perfil.value,
        status=status_inicial.value,
    )
    db.add(novo_usuario)
    db.commit()
    db.refresh(novo_usuario)

    return novo_usuario


# ---------------------------------------------------------------------------
# Gestão de usuários (somente administrador)
# ---------------------------------------------------------------------------

@router.get("/", response_model=List[UsuarioResponse])
def listar_usuarios(
    perfil: Optional[Perfil] = Query(None, description="Filtrar por perfil"),
    status_filtro: Optional[StatusUsuario] = Query(None, alias="status", description="ativo ou inativo"),
    busca: Optional[str] = Query(None, description="Busca por nome ou e-mail"),
    db: Session = Depends(get_db),
    _admin: Usuario = Depends(apenas_admin),
):
    """Lista os usuários cadastrados (somente administrador)."""
    query = db.query(Usuario)
    if status_filtro:
        query = query.filter(Usuario.status == status_filtro.value)
    if busca:
        termo = f"%{busca}%"
        query = query.filter(or_(Usuario.nome.ilike(termo), Usuario.email.ilike(termo)))

    usuarios = query.order_by(Usuario.nome).all()
    # Filtro de perfil feito em Python para também pegar registros com nomes
    # legados ainda não migrados (ex.: "bolsista" conta como estudante).
    if perfil:
        usuarios = [u for u in usuarios if u.perfil_enum == perfil]
    return usuarios


@router.get("/professores", response_model=List[UsuarioResponse])
def listar_professores(
    busca: Optional[str] = Query(None, description="Parte do nome ou do e-mail"),
    db: Session = Depends(get_db),
    _usuario: Usuario = Depends(admin_ou_professor),
):
    """
    Professores ativos, para montar a equipe de um projeto (coordenador e colaboradores).
    Disponível para professores e administradores. Fica antes de "/{usuario_id}".
    """
    query = db.query(Usuario).filter(Usuario.status == StatusUsuario.ATIVO.value)
    if busca:
        termo = f"%{busca.strip()}%"
        query = query.filter(or_(Usuario.nome.ilike(termo), Usuario.email.ilike(termo)))
    # O filtro de perfil é feito em Python para aceitar também perfis antigos ainda não migrados
    return [u for u in query.order_by(Usuario.nome).all() if u.is_professor]


@router.get("/{usuario_id}", response_model=UsuarioResponse)
def obter_usuario_por_id(
    usuario_id: int,
    db: Session = Depends(get_db),
    _admin: Usuario = Depends(apenas_admin),
):
    return _buscar_usuario(db, usuario_id)


@router.put("/{usuario_id}", response_model=UsuarioResponse)
def atualizar_usuario(
    usuario_id: int,
    usuario_in: UsuarioUpdate,
    db: Session = Depends(get_db),
    admin: Usuario = Depends(apenas_admin),
):
    """Altera dados, perfil, status ou senha de um usuário (somente administrador)."""
    usuario = _buscar_usuario(db, usuario_id)

    # Evita que o admin tire o próprio acesso por engano
    if usuario.id == admin.id:
        if usuario_in.perfil is not None and usuario_in.perfil != Perfil.ADMINISTRADOR:
            raise HTTPException(status_code=400, detail="Você não pode remover o seu próprio perfil de administrador.")
        if usuario_in.status == StatusUsuario.INATIVO:
            raise HTTPException(status_code=400, detail="Você não pode desativar a sua própria conta.")

    # Validação para evitar colisão de e-mail com outro usuário cadastrado
    if usuario_in.email and usuario_in.email != usuario.email:
        email_existente = db.query(Usuario).filter(Usuario.email == usuario_in.email).first()
        if email_existente:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="E-mail já está em uso por outro usuário"
            )
        usuario.email = usuario_in.email

    if usuario_in.nome is not None:
        usuario.nome = usuario_in.nome
    if usuario_in.perfil is not None:
        usuario.perfil = usuario_in.perfil.value
    if usuario_in.status is not None:
        usuario.status = usuario_in.status.value
    if usuario_in.senha is not None:
        usuario.senha_hash = gerar_hash_senha(usuario_in.senha)

    db.commit()
    db.refresh(usuario)
    return usuario


@router.delete("/{usuario_id}")
def desativar_usuario(
    usuario_id: int,
    db: Session = Depends(get_db),
    admin: Usuario = Depends(apenas_admin),
):
    """
    "Exclui" um usuário (somente administrador).

    A exclusão é lógica: o usuário fica com status 'inativo' e não consegue mais
    entrar, mas as publicações dele continuam com o autor preservado no histórico.
    Use POST /usuarios/{id}/reativar para desfazer.
    """
    usuario = _buscar_usuario(db, usuario_id)
    if usuario.id == admin.id:
        raise HTTPException(status_code=400, detail="Você não pode desativar a sua própria conta.")

    usuario.status = StatusUsuario.INATIVO.value
    db.commit()

    return {"mensagem": f"Usuário '{usuario.nome}' desativado com sucesso"}


@router.post("/{usuario_id}/reativar", response_model=UsuarioResponse)
def reativar_usuario(
    usuario_id: int,
    db: Session = Depends(get_db),
    _admin: Usuario = Depends(apenas_admin),
):
    """Reativa um usuário desativado (somente administrador)."""
    usuario = _buscar_usuario(db, usuario_id)
    usuario.status = StatusUsuario.ATIVO.value
    db.commit()
    db.refresh(usuario)
    return usuario


@router.post("/{usuario_id}/aprovar", response_model=UsuarioResponse)
def aprovar_cadastro(
    usuario_id: int,
    db: Session = Depends(get_db),
    _admin: Usuario = Depends(apenas_admin),
):
    """Aprova um cadastro pendente (ex.: professor que se cadastrou pela tela de login)."""
    usuario = _buscar_usuario(db, usuario_id)
    if usuario.status != StatusUsuario.PENDENTE.value:
        raise HTTPException(status_code=400, detail="Este cadastro não está pendente de aprovação.")
    usuario.status = StatusUsuario.ATIVO.value
    db.commit()
    db.refresh(usuario)
    return usuario


@router.delete("/{usuario_id}/recusar")
def recusar_cadastro(
    usuario_id: int,
    db: Session = Depends(get_db),
    _admin: Usuario = Depends(apenas_admin),
):
    """
    Recusa um cadastro pendente, **apagando** a conta.
    Só vale para contas pendentes: elas nunca entraram no sistema e não têm
    publicações, então não há histórico a preservar.
    """
    usuario = _buscar_usuario(db, usuario_id)
    if usuario.status != StatusUsuario.PENDENTE.value:
        raise HTTPException(
            status_code=400,
            detail="Só é possível recusar cadastros pendentes. Para contas em uso, use desativar."
        )
    if db.query(Publicacao).filter(Publicacao.autor_id == usuario.id).count():
        raise HTTPException(status_code=409, detail="Este usuário possui publicações e não pode ser apagado.")

    nome = usuario.nome
    db.delete(usuario)
    db.commit()
    return {"mensagem": f"Cadastro de '{nome}' recusado e removido."}


# ---------------------------------------------------------------------------
# Recuperação de senha (público)
# ---------------------------------------------------------------------------

@router.post("/esqueci-senha")
def esqueci_senha(payload: EsqueciSenhaRequest, db: Session = Depends(get_db)):
    """Gera um código de recuperação (válido por 30 minutos, uso único).
    A resposta é a mesma para e-mail cadastrado ou não, para não revelar quem tem conta."""
    usuario = db.query(Usuario).filter(Usuario.email == payload.email).first()
    if not usuario:
        return {"mensagem": MENSAGEM_CODIGO_GERADO}

    codigo = secrets.token_urlsafe(9)  # 12 caracteres, fácil de copiar
    expira_em = _agora() + VALIDADE_CODIGO
    tokens_recuperacao[usuario.email] = (codigo, expira_em)  # um novo pedido substitui o anterior

    # MODO DE DESENVOLVIMENTO: o código aparece no terminal do servidor (não vai para o arquivo de erros)
    print("\n" + "=" * 60, flush=True)
    print(" [MODO DE DESENVOLVIMENTO] RECUPERAÇÃO DE SENHA", flush=True)
    print(f" Usuário: {usuario.email}", flush=True)
    print(f" Código: {codigo}", flush=True)
    print(f" Válido até: {expira_em.astimezone().strftime('%d/%m/%Y %H:%M')} (uso único)", flush=True)
    print(" Informe este código na tela \"Esqueci minha senha\" do aplicativo.", flush=True)
    print("=" * 60 + "\n", flush=True)

    return {"mensagem": MENSAGEM_CODIGO_GERADO}


@router.post("/redefinir-senha")
def redefinir_senha(payload: RedefinirSenhaRequest, db: Session = Depends(get_db)):
    """Troca a senha com o código recebido. O código vale uma vez e expira em 30 minutos."""
    registro = tokens_recuperacao.get(payload.email)
    if registro is None:
        raise HTTPException(status_code=400, detail=MENSAGEM_CODIGO_INVALIDO)
    codigo, expira_em = registro
    if _agora() > expira_em:
        tokens_recuperacao.pop(payload.email, None)
        raise HTTPException(status_code=400, detail=MENSAGEM_CODIGO_INVALIDO)
    if not secrets.compare_digest(codigo, payload.token.strip()):
        raise HTTPException(status_code=400, detail=MENSAGEM_CODIGO_INVALIDO)

    usuario = db.query(Usuario).filter(Usuario.email == payload.email).first()
    if not usuario:
        raise HTTPException(status_code=404, detail="Usuário não encontrado.")

    usuario.senha_hash = gerar_hash_senha(payload.nova_senha)
    db.commit()
    tokens_recuperacao.pop(payload.email, None)  # uso único

    return {"mensagem": "Senha redefinida com sucesso. Entre com a nova senha."}
