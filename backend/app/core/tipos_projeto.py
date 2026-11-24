"""
Tipos de projeto (categorias) — lista FIXA (R13, 22/11/2026).

Ensino, Pesquisa e Extensão são as três dimensões da atuação acadêmica dos Institutos Federais, e
"Indissociável" é o projeto que articula as três (Lei 11.892/2008, art. 6º e 7º). Por isso a lista não
é editável pelo painel: mudar a lista exige alterar este arquivo.

A tabela `categorias` continua no banco (projetos e publicações apontam para ela por `categoria_id`),
mas só como tabela de referência: ao iniciar, o backend a sincroniza com este enum
(`app.db.migracoes.sincronizar_tipos_projeto`).
"""
import unicodedata
from enum import Enum
from typing import Optional


class TipoProjeto(str, Enum):
    ENSINO = "ensino"
    PESQUISA = "pesquisa"
    EXTENSAO = "extensao"
    INDISSOCIAVEL = "indissociavel"


# Nome oficial e descrição de cada tipo, na ordem de exibição
DADOS_TIPOS_PROJETO: dict[TipoProjeto, dict[str, str]] = {
    TipoProjeto.ENSINO: {
        "nome": "Ensino",
        "descricao": "Projetos voltados ao processo de ensino e aprendizagem.",
    },
    TipoProjeto.PESQUISA: {
        "nome": "Pesquisa",
        "descricao": "Projetos de investigação científica, tecnológica ou de inovação.",
    },
    TipoProjeto.EXTENSAO: {
        "nome": "Extensão",
        "descricao": "Projetos de interação entre o Instituto e a comunidade externa.",
    },
    TipoProjeto.INDISSOCIAVEL: {
        "nome": "Indissociável",
        "descricao": "Projetos que articulam ensino, pesquisa e extensão.",
    },
}


def normalizar(nome: str) -> str:
    """Minúsculas e sem acentos: "Extenção" -> "extencao"; "Extensão" -> "extensao"."""
    sem_acento = unicodedata.normalize("NFKD", nome).encode("ascii", "ignore").decode("ascii")
    return sem_acento.strip().lower()


def tipo_pelo_nome(nome: str) -> Optional[TipoProjeto]:
    """Reconhece um nome já cadastrado, tolerando acentos e grafias próximas ("Extenção", "Indissociavel")."""
    n = normalizar(nome)
    if n.startswith("ensino"):
        return TipoProjeto.ENSINO
    if n.startswith("pesquisa"):
        return TipoProjeto.PESQUISA
    if n.startswith("exten"):
        return TipoProjeto.EXTENSAO
    if n.startswith("indissoci"):
        return TipoProjeto.INDISSOCIAVEL
    return None


def ordem_de_exibicao(nome: str) -> int:
    """Posição do tipo na lista oficial (tipos desconhecidos vão para o fim)."""
    tipo = tipo_pelo_nome(nome)
    return list(DADOS_TIPOS_PROJETO).index(tipo) if tipo else len(DADOS_TIPOS_PROJETO)
