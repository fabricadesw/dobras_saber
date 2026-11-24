"""
Prepara o banco para a classificação de projetos (tipo + área do CNPq).

O que faz (nada é apagado):
  1. adiciona as colunas `categoria_id` e `area_codigo` na tabela `projetos`
     (o backend também faz isso sozinho ao iniciar);
  2. importa as 1.335 Áreas do Conhecimento do CNPq;
  3. cria o tipo "Indissociável", se ainda não existir;
  4. para cada projeto sem tipo: se TODAS as publicações dele têm a mesma
     categoria, usa essa categoria como tipo do projeto;
  5. faz as publicações herdarem o tipo do projeto (projetos já com tipo);
  6. lista os projetos que continuam com a classificação pendente.

Uso (na pasta backend, com o venv ativo):
    python -m scripts.migrar_classificacao            # só mostra o que faria (passos 3 e 4)
    python -m scripts.migrar_classificacao --aplicar  # grava

Recomendado: faça um backup antes, ex.:
    pg_dump -U postgres dobras_do_saber > backup_antes_classificacao.sql
"""
import sys
import unicodedata

from app.db.database import SessionLocal, engine, Base
import main  # noqa: F401  (registra os models e já aplica os passos 1 e 2)
from app.db.migracoes import aplicar_migracoes
from app.models.categoria import Categoria
from app.models.projeto import Projeto
from app.models.area_conhecimento import AreaConhecimento
from sqlalchemy import inspect

NOME_INDISSOCIAVEL = "Indissociável"
DESCRICAO_INDISSOCIAVEL = "Projetos que integram ensino, pesquisa e extensão."


def _sem_acento(texto: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", texto or "") if unicodedata.category(c) != "Mn").lower()


def executar(aplicar: bool) -> None:
    Base.metadata.create_all(bind=engine)
    aplicar_migracoes(engine)  # idempotente: o backend também faz isso ao iniciar
    colunas = {c["name"] for c in inspect(engine).get_columns("projetos")}
    print("1-2) Estrutura do banco")
    ok = {"categoria_id", "area_codigo"} <= colunas
    print(f"    colunas de classificação em 'projetos': {'OK' if ok else 'FALTANDO'}")

    db = SessionLocal()
    print(f"    áreas do CNPq no banco: {db.query(AreaConhecimento).count()} de 1335")
    db.close()

    db = SessionLocal()
    try:
        # 3) Tipo "Indissociável"
        categorias = db.query(Categoria).all()
        if any(_sem_acento(c.nome).startswith("indissoci") for c in categorias):
            print(f"\n3) Tipo '{NOME_INDISSOCIAVEL}': já existe")
        else:
            print(f"\n3) Tipo '{NOME_INDISSOCIAVEL}': {'criado' if aplicar else 'será criado'}")
            if aplicar:
                db.add(Categoria(nome=NOME_INDISSOCIAVEL, descricao=DESCRICAO_INDISSOCIAVEL))
                db.flush()

        # 4) Deduzir o tipo dos projetos antigos a partir das publicações
        print("\n4) Tipo dos projetos sem classificação")
        for projeto in db.query(Projeto).filter(Projeto.categoria_id.is_(None)).order_by(Projeto.id):
            ids = {p.categoria_id for p in projeto.publicacoes if p.categoria_id is not None}
            if len(ids) == 1:
                categoria = db.get(Categoria, ids.pop())
                print(f"    #{projeto.id} {projeto.nome}: tipo = {categoria.nome} (todas as publicações)"
                      f"{'' if aplicar else ' [simulação]'}")
                if aplicar:
                    projeto.categoria_id = categoria.id
            elif len(ids) > 1:
                print(f"    #{projeto.id} {projeto.nome}: publicações com categorias diferentes — escolha manual")
            else:
                print(f"    #{projeto.id} {projeto.nome}: sem publicações com categoria — escolha manual")

        # 5) Publicações herdam o tipo do projeto
        print("\n5) Publicações herdando o tipo do projeto")
        alteradas = 0
        for projeto in db.query(Projeto).filter(Projeto.categoria_id.isnot(None)).order_by(Projeto.id):
            for pub in projeto.publicacoes:
                if pub.categoria_id != projeto.categoria_id:
                    antes = pub.categoria.nome if pub.categoria else "sem tipo"
                    print(f"    publicação #{pub.id} \"{pub.titulo}\": {antes} -> {projeto.categoria.nome}"
                          f"{'' if aplicar else ' [simulação]'}")
                    if aplicar:
                        pub.categoria_id = projeto.categoria_id
                    alteradas += 1
        print(f"    {alteradas} publicação(ões) {'atualizada(s)' if aplicar else 'a atualizar'}")

        if aplicar:
            db.commit()
        else:
            db.rollback()

        # 6) Relatório
        pendentes = [p for p in db.query(Projeto).order_by(Projeto.id) if not p.classificacao_completa]
        print(f"\n6) Projetos com classificação pendente: {len(pendentes)}")
        for p in pendentes:
            faltam = []
            if p.categoria_id is None:
                faltam.append("tipo")
            if p.area_codigo is None:
                faltam.append("área do conhecimento")
            print(f"    #{p.id} {p.nome}: falta {', '.join(faltam) or 'completar a área'}")
        if pendentes:
            print("    -> Classifique pelo Painel > Projetos (botão Editar).")
        if not aplicar:
            print("\nNada foi gravado nos passos 3, 4 e 5. Rode com --aplicar para gravar.")
    finally:
        db.close()


if __name__ == "__main__":
    executar("--aplicar" in sys.argv)
