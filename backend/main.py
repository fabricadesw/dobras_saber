import logging
import os
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles

from app.core.config import settings
from app.core.registro_erros import configurar_registro, registrar_excecao, registrar_resposta_500
from app.db.database import engine, Base

# Modelos
from app.models.usuario import Usuario
from app.models.categoria import Categoria
from app.models.projeto import Projeto
from app.models.projeto_professor import ProjetoProfessor  # equipe do projeto (tabela criada ao iniciar)
from app.models.publicacao import Publicacao
from app.models.produto import Produto
from app.models.area_conhecimento import AreaConhecimento

# Roteadores
from app.api import usuarios, auth, publicacoes, categorias, projetos, produtos, dashboard, areas, tipos_produto
from app.db.migracoes import aplicar_migracoes

Base.metadata.create_all(bind=engine)
# Colunas novas em tabelas existentes + tabela de áreas do CNPq + tipos de projeto fixos (idempotente, não apaga nada)
_migracoes = aplicar_migracoes(engine)
if _migracoes["tipos_de_projeto"]["extras"]:
    # Categorias antigas fora da lista fixa (R13) não são apagadas: o administrador decide o que fazer
    logging.getLogger("dobras.migracoes").warning(
        "Categorias fora da lista fixa de tipos de projeto: %s", _migracoes["tipos_de_projeto"]["extras"]
    )

app = FastAPI(title=settings.PROJECT_NAME)

# Registro de erros (RNF-08): erros 500 e exceções inesperadas vão para LOG_DIR/erros.log
configurar_registro(settings.LOG_DIR, settings.LOG_MAX_MB, settings.LOG_ARQUIVOS)

MENSAGEM_ERRO_INTERNO = "Ocorreu um erro interno. O problema foi registrado; tente novamente mais tarde."


@app.middleware("http")
async def registrar_erros(request: Request, call_next):
    """Registra erros 5xx e devolve uma mensagem compreensível (RNF-09) no lugar do erro genérico."""
    try:
        resposta = await call_next(request)
    except Exception as erro:  # exceção não tratada em qualquer rota
        registrar_excecao(request, erro)
        return JSONResponse(status_code=500, content={"detail": MENSAGEM_ERRO_INTERNO})
    if resposta.status_code >= 500:
        registrar_resposta_500(request, resposta.status_code)
    return resposta


# CORS (RNF-03): só as origens configuradas (BACKEND_CORS_ORIGINS) e, se definido,
# o padrão de localhost (BACKEND_CORS_ORIGIN_REGEX). O token vai no cabeçalho
# Authorization, então não há cookies: allow_credentials=False.
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.BACKEND_CORS_ORIGINS,
    allow_origin_regex=settings.BACKEND_CORS_ORIGIN_REGEX or None,
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

os.makedirs(settings.UPLOADS_DIR, exist_ok=True)
app.mount("/static/uploads", StaticFiles(directory=settings.UPLOADS_DIR), name="uploads")

# Roteadores
app.include_router(auth.router, prefix="/auth", tags=["Autenticação"])
app.include_router(usuarios.router, prefix="/usuarios", tags=["Usuários"])
app.include_router(categorias.router, prefix="/categorias", tags=["Categorias"])
app.include_router(projetos.router, prefix="/projetos", tags=["Projetos"])
app.include_router(areas.router, prefix="/areas", tags=["Áreas do Conhecimento (CNPq)"])
app.include_router(publicacoes.router, prefix="/publicacoes", tags=["Publicações"])
app.include_router(tipos_produto.router, prefix="/tipos-produto", tags=["Tipos de produto (FORPROEX)"])
app.include_router(produtos.router, tags=["Produtos e Arquivos"])
app.include_router(dashboard.router, prefix="/dashboard", tags=["Dashboard / Painel"])

@app.get("/")
def read_root():
    return {"message": f"Bem-vindo à {settings.PROJECT_NAME}!"}