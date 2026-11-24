import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from main import app
from app.db.database import Base, get_db
from app.core.security import obter_hash_senha
from app.models.usuario import Usuario
from app.models.categoria import Categoria
from app.db.migracoes import importar_areas, sincronizar_tipos_projeto

SQLALCHEMY_DATABASE_URL = "sqlite:///:memory:"

engine = create_engine(
    SQLALCHEMY_DATABASE_URL,
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


@pytest.fixture(scope="function")
def db_session():
    Base.metadata.create_all(bind=engine)
    importar_areas(engine)  # tabela oficial do CNPq, usada na classificação dos projetos
    sincronizar_tipos_projeto(engine)  # os 4 tipos de projeto fixos (R13), como no backend real
    db = TestingSessionLocal()
    try:
        yield db
    finally:
        db.close()
        Base.metadata.drop_all(bind=engine)


@pytest.fixture(scope="function")
def client(db_session):
    def override_get_db():
        try:
            yield db_session
        finally:
            pass

    app.dependency_overrides[get_db] = override_get_db
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()


@pytest.fixture
def criar_usuario(db_session):
    def _criar(nome: str, email: str, senha: str, perfil: str):
        usuario = Usuario(
            nome=nome,
            email=email,
            senha_hash=obter_hash_senha(senha),
            perfil=perfil,
            status="ativo"
        )
        db_session.add(usuario)
        db_session.commit()
        db_session.refresh(usuario)
        return usuario
    return _criar


def _login(client, email, senha="senha123"):
    res = client.post("/auth/login", data={"username": email, "password": senha})
    assert res.status_code == 200, res.text
    return res.json()["access_token"]


def auth(token):
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def token_estudante(client, criar_usuario):
    criar_usuario("Aluno Estudante", "estudante@teste.com", "senha123", "estudante")
    return _login(client, "estudante@teste.com")


@pytest.fixture
def token_estudante2(client, criar_usuario):
    criar_usuario("Outro Estudante", "estudante2@teste.com", "senha123", "estudante")
    return _login(client, "estudante2@teste.com")


@pytest.fixture
def token_professor(client, criar_usuario):
    criar_usuario("Prof Orientador", "professor@teste.com", "senha123", "professor")
    return _login(client, "professor@teste.com")


@pytest.fixture
def token_admin(client, criar_usuario):
    criar_usuario("Administrador", "admin@teste.com", "senha123", "administrador")
    return _login(client, "admin@teste.com")


# Mantido por compatibilidade: "bolsista" é um perfil legado que vira "estudante"
@pytest.fixture
def token_bolsista(client, criar_usuario):
    criar_usuario("Aluno Bolsista", "bolsista@teste.com", "senha123", "bolsista")
    return _login(client, "bolsista@teste.com")


# Área do CNPq usada nos testes: Ciências Exatas > Ciência da Computação >
# Metodologia e Técnicas da Computação > Engenharia de Software (último nível)
AREA_FOLHA = "10303022"


@pytest.fixture
def classificacao(db_session):
    """Dados mínimos para criar um projeto: um tipo (categoria) e uma área final do CNPq."""
    tipo = db_session.query(Categoria).filter(Categoria.nome == "Pesquisa").first()
    if tipo is None:
        tipo = Categoria(nome="Pesquisa")
        db_session.add(tipo)
        db_session.commit()
        db_session.refresh(tipo)
    return {"categoria_id": tipo.id, "area_codigo": AREA_FOLHA}


def projeto_padrao_id() -> int:
    """
    Projeto classificado e em andamento usado pelos testes que só precisam de
    "algum projeto" para criar publicações (desde a RN-01 o projeto é obrigatório).
    Criado na primeira vez que for pedido em cada teste.
    """
    from app.models.projeto import Projeto
    db = TestingSessionLocal()
    try:
        projeto = db.query(Projeto).filter(Projeto.nome == "Projeto padrão dos testes").first()
        if projeto is None:
            tipo = db.query(Categoria).filter(Categoria.nome == "Pesquisa").first()
            if tipo is None:
                tipo = Categoria(nome="Pesquisa")
                db.add(tipo)
                db.flush()
            projeto = Projeto(nome="Projeto padrão dos testes", status="em_andamento",
                              categoria_id=tipo.id, area_codigo=AREA_FOLHA)
            db.add(projeto)
            db.commit()
        return projeto.id
    finally:
        db.close()


@pytest.fixture
def projeto_padrao(db_session):
    return projeto_padrao_id()


def professor_teste_id() -> int:
    """
    Id do professor dos testes (professor@teste.com), usado como coordenador quando
    o administrador cria um projeto (RN-01). Se o fixture token_professor já criou
    esse usuário, reaproveita; senão cria com a mesma senha.
    """
    db = TestingSessionLocal()
    try:
        prof = db.query(Usuario).filter(Usuario.email == "professor@teste.com").first()
        if prof is None:
            prof = Usuario(nome="Prof Orientador", email="professor@teste.com",
                           senha_hash=obter_hash_senha("senha123"), perfil="professor", status="ativo")
            db.add(prof)
            db.commit()
            db.refresh(prof)
        return prof.id
    finally:
        db.close()
