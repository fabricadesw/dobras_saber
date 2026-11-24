"""
Tipos de produto (RN-14, RF-VIS-02, seção 3.3 do TCC).

Fonte: FORPROEX. Extensão Universitária: Organização e Sistematização. 2007, Quadro 9 —
"Classificação de publicações e outros produtos acadêmicos de Extensão Universitária" (p. 44).
Acréscimo do TCC: "Material didático". Lista fixa (decisão D6): mudar exige alterar este arquivo.

A ordem abaixo é a ordem exibida no app ("Outros" por último).
"""
from typing import Dict, List, Optional, TypedDict


class TipoProduto(TypedDict):
    codigo: str
    nome: str
    definicao: str


TIPOS_PRODUTO: List[TipoProduto] = [
    {"codigo": "livro", "nome": "Livro",
     "definicao": "Produção efetivada (não incluir no prelo); inclui traduções de livro."},
    {"codigo": "anais", "nome": "Anais",
     "definicao": "Anais de eventos científicos publicados."},
    {"codigo": "capitulo_livro", "nome": "Capítulo de livro",
     "definicao": "Produção efetivada (não incluir no prelo); inclui composições e arranjos editados e divulgados."},
    {"codigo": "artigo", "nome": "Artigo",
     "definicao": "Inclui artigos em periódicos nacionais e estrangeiros e trabalhos completos em congressos publicados em anais."},
    {"codigo": "comunicacao", "nome": "Comunicação",
     "definicao": "Inclui comunicações e resumos publicados em anais de eventos científicos."},
    {"codigo": "manual", "nome": "Manual",
     "definicao": "Inclui cartilhas, livrete ou libreto, fascículos, cadernos."},
    {"codigo": "jornal", "nome": "Jornal",
     "definicao": "Periódico de divulgação de notícias, entrevistas, comentários e informações. Inclui boletim periódico."},
    {"codigo": "revista", "nome": "Revista",
     "definicao": "Revistas e outros periódicos semelhantes editados."},
    {"codigo": "relatorio_tecnico", "nome": "Relatório técnico",
     "definicao": "Textos completos voltados para divulgação restrita: publicações ou relatórios de produção, relatório "
                  "de tecnologias e de metodologias de extensão, teses e dissertações de docentes, memoriais de concursos, "
                  "relatórios técnicos."},
    {"codigo": "audiovisual_filme", "nome": "Produto audiovisual – filme",
     "definicao": "Filmes produzidos pelas IES."},
    {"codigo": "audiovisual_video", "nome": "Produto audiovisual – vídeo",
     "definicao": "Vídeos produzidos pelas IES."},
    {"codigo": "audiovisual_cd", "nome": "Produto audiovisual – CD",
     "definicao": "CDs produzidos pelas IES."},
    {"codigo": "audiovisual_dvd", "nome": "Produto audiovisual – DVD",
     "definicao": "DVDs criados pelas IES."},
    {"codigo": "audiovisual_outros", "nome": "Produto audiovisual – outros",
     "definicao": "Outros produtos audiovisuais não classificados nos itens anteriores. Inclui: fitas cassetes, discos, etc."},
    {"codigo": "programa_radio", "nome": "Programa de rádio",
     "definicao": "Programas produzidos com caráter de difusão em rádio."},
    {"codigo": "programa_tv", "nome": "Programa de TV",
     "definicao": "Programas produzidos com caráter de difusão em TV."},
    {"codigo": "aplicativo", "nome": "Aplicativo para computador",
     "definicao": "Softwares produzidos pelas IES."},
    {"codigo": "jogo_educativo", "nome": "Jogo educativo",
     "definicao": "Jogos educativos criados ou produzidos pelas IES."},
    {"codigo": "produto_artistico", "nome": "Produto artístico",
     "definicao": "Inclui: partituras, arranjos musicais, gravuras, textos teatrais, entre outros."},
    # Acréscimo do TCC (não consta no Quadro 9 do FORPROEX)
    {"codigo": "material_didatico", "nome": "Material didático",
     "definicao": "Atividades, sequências didáticas, algoritmos e outros materiais de apoio ao ensino."},
    {"codigo": "outros", "nome": "Outros",
     "definicao": "Outras publicações e produtos acadêmicos não classificados nos itens anteriores."},
]

_POR_CODIGO: Dict[str, TipoProduto] = {t["codigo"]: t for t in TIPOS_PRODUTO}
CODIGOS_TIPO_PRODUTO = list(_POR_CODIGO)


def nome_tipo_produto(codigo: Optional[str]) -> Optional[str]:
    tipo = _POR_CODIGO.get(codigo or "")
    return tipo["nome"] if tipo else None


def validar_tipo_produto(codigo: Optional[str]) -> Optional[str]:
    """Para os schemas: aceita None (campo ausente) ou um código da lista."""
    if codigo is None:
        return None
    codigo = str(codigo).strip().lower()
    if codigo not in _POR_CODIGO:
        raise ValueError("Tipo de produto inválido. Consulte GET /tipos-produto/ para a lista.")
    return codigo
