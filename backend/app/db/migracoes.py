"""
Ajustes de banco que o `create_all` não faz sozinho.

O SQLAlchemy cria tabelas novas, mas NÃO adiciona colunas em tabelas que já
existem. Como o projeto não usa uma ferramenta de migração (ex.: Alembic),
este módulo faz o mínimo necessário, sempre de forma idempotente e sem apagar
nada:

1. adiciona `categoria_id`, `area_codigo` e `arquivado_em` na tabela `projetos`, e
   `motivo_arquivamento`, `arquivado_em`, `instrucoes_uso` e `tipo_produto` na tabela `publicacoes`, e
   `autorizacao_divulgacao_em` na tabela `produtos`, se faltarem;
2. importa as Áreas do Conhecimento do CNPq (data/areas_cnpq.json), se faltarem;
3. sincroniza a tabela `categorias` com a lista fixa de tipos de projeto (R13): cria os que faltarem e
   corrige nome e descrição dos existentes (ex.: "Extenção" -> "Extensão"), sem trocar ids e sem apagar.

É chamado na inicialização do backend (main.py) e pelo script
`python -m scripts.migrar_classificacao`.
"""
import json
from pathlib import Path

from sqlalchemy import inspect, text
from sqlalchemy.engine import Engine

from app.core.tipos_projeto import DADOS_TIPOS_PROJETO, tipo_pelo_nome
from app.models.area_conhecimento import AreaConhecimento
from app.models.categoria import Categoria

ARQUIVO_AREAS = Path(__file__).resolve().parents[2] / "data" / "areas_cnpq.json"

_COLUNAS_PROJETO = {
    "categoria_id": "INTEGER REFERENCES categorias(id)",
    "area_codigo": "VARCHAR(8) REFERENCES areas_conhecimento(codigo)",
    # Etapa 3 (09/11): arquivamento do projeto
    "arquivado_em": "TIMESTAMP",
}


# Etapa 4 (09/11): arquivamento de publicações
_COLUNAS_PUBLICACAO = {
    "motivo_arquivamento": "TEXT",
    "arquivado_em": "TIMESTAMP",
    # Etapa E5 (16/11): instruções de uso (opcional)
    "instrucoes_uso": "TEXT",
    # Etapa E7a (16/11): tipo de produto (FORPROEX)
    "tipo_produto": "VARCHAR(40)",
}

# Etapa R5 (19/11): data do aceite da declaração de autorização de divulgação (RN-08)
_COLUNAS_PRODUTO = {
    "autorizacao_divulgacao_em": "TIMESTAMP",
}


def carregar_areas_cnpq() -> list[dict]:
    with open(ARQUIVO_AREAS, encoding="utf-8") as f:
        return json.load(f)["areas"]


def adicionar_colunas_projeto(engine: Engine) -> list[str]:
    """Adiciona as colunas novas em `projetos` (classificação e arquivamento). Devolve as que foram criadas."""
    existentes = {c["name"] for c in inspect(engine).get_columns("projetos")}
    criadas = []
    with engine.begin() as conn:
        for nome, tipo in _COLUNAS_PROJETO.items():
            if nome not in existentes:
                conn.execute(text(f"ALTER TABLE projetos ADD COLUMN {nome} {tipo}"))
                criadas.append(nome)
    return criadas


def adicionar_colunas_publicacao(engine: Engine) -> list[str]:
    """Adiciona as colunas novas em `publicacoes` (arquivamento, instruções de uso e tipo de produto). Devolve as criadas."""
    existentes = {c["name"] for c in inspect(engine).get_columns("publicacoes")}
    criadas = []
    with engine.begin() as conn:
        for nome, tipo in _COLUNAS_PUBLICACAO.items():
            if nome not in existentes:
                conn.execute(text(f"ALTER TABLE publicacoes ADD COLUMN {nome} {tipo}"))
                criadas.append(nome)
    return criadas


def adicionar_colunas_produto(engine: Engine) -> list[str]:
    """Adiciona as colunas novas em `produtos` (aceite da RN-08). Devolve as criadas."""
    existentes = {c["name"] for c in inspect(engine).get_columns("produtos")}
    criadas = []
    with engine.begin() as conn:
        for nome, tipo in _COLUNAS_PRODUTO.items():
            if nome not in existentes:
                conn.execute(text(f"ALTER TABLE produtos ADD COLUMN {nome} {tipo}"))
                criadas.append(nome)
    return criadas


def importar_areas(engine: Engine) -> int:
    """Insere as áreas que ainda não estão no banco. Devolve quantas foram inseridas."""
    areas = carregar_areas_cnpq()
    tabela = AreaConhecimento.__table__
    with engine.begin() as conn:
        existentes = {linha[0] for linha in conn.execute(tabela.select().with_only_columns(tabela.c.codigo))}
        # Insere em ordem de nível para o pai sempre existir antes do filho
        novas = sorted((a for a in areas if a["codigo"] not in existentes), key=lambda a: a["nivel"])
        if novas:
            conn.execute(tabela.insert(), novas)
    return len(novas)


def sincronizar_tipos_projeto(engine: Engine) -> dict:
    """Deixa a tabela `categorias` igual à lista fixa de tipos de projeto (R13).

    - tipo que falta: é criado;
    - tipo existente com outro nome ou descrição: é corrigido no lugar (mantém o id, então projetos e
      publicações continuam ligados a ele);
    - categoria que não corresponde a nenhum tipo: NÃO é apagada (pode estar em uso) — volta em "extras"
      para o administrador decidir.
    """
    tabela = Categoria.__table__
    resultado = {"criados": [], "corrigidos": [], "extras": []}
    with engine.begin() as conn:
        linhas = conn.execute(tabela.select()).mappings().all()
        por_tipo = {}
        for linha in linhas:
            tipo = tipo_pelo_nome(linha["nome"])
            if tipo is None or tipo in por_tipo:
                resultado["extras"].append(linha["nome"])
            else:
                por_tipo[tipo] = linha
        for tipo, dados in DADOS_TIPOS_PROJETO.items():
            linha = por_tipo.get(tipo)
            if linha is None:
                conn.execute(tabela.insert().values(nome=dados["nome"], descricao=dados["descricao"]))
                resultado["criados"].append(dados["nome"])
            elif linha["nome"] != dados["nome"] or linha["descricao"] != dados["descricao"]:
                conn.execute(tabela.update().where(tabela.c.id == linha["id"])
                             .values(nome=dados["nome"], descricao=dados["descricao"]))
                resultado["corrigidos"].append(f'{linha["nome"]} -> {dados["nome"]}')
    return resultado


def aplicar_migracoes(engine: Engine) -> dict:
    return {
        "colunas_criadas": adicionar_colunas_projeto(engine),
        "colunas_criadas_publicacoes": adicionar_colunas_publicacao(engine),
        "colunas_criadas_produtos": adicionar_colunas_produto(engine),
        "areas_importadas": importar_areas(engine),
        "tipos_de_projeto": sincronizar_tipos_projeto(engine),
    }
