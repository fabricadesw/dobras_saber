"""R13: tipos de projeto fixos (Ensino, Pesquisa, Extensão, Indissociável) e sincronização da tabela."""
from sqlalchemy import create_engine, text

from app.core.tipos_projeto import TipoProjeto, normalizar, tipo_pelo_nome
from app.db.database import Base
from app.db.migracoes import sincronizar_tipos_projeto


def _banco(tmp_path):
    banco = create_engine(f"sqlite:///{tmp_path / 'tipos.db'}")
    Base.metadata.create_all(bind=banco)
    return banco


def _categorias(banco):
    with banco.connect() as conn:
        return conn.execute(text("SELECT id, nome, descricao FROM categorias ORDER BY id")).fetchall()


def test_reconhece_nomes_com_e_sem_acento_e_grafias_proximas():
    assert normalizar("Extensão") == "extensao"
    assert tipo_pelo_nome("Extenção") == TipoProjeto.EXTENSAO
    assert tipo_pelo_nome("indissociavel") == TipoProjeto.INDISSOCIAVEL
    assert tipo_pelo_nome("ENSINO") == TipoProjeto.ENSINO
    assert tipo_pelo_nome("Cultura") is None


def test_banco_vazio_recebe_os_quatro_tipos(tmp_path):
    banco = _banco(tmp_path)
    resultado = sincronizar_tipos_projeto(banco)
    assert resultado["criados"] == ["Ensino", "Pesquisa", "Extensão", "Indissociável"]
    assert [c.nome for c in _categorias(banco)] == ["Ensino", "Pesquisa", "Extensão", "Indissociável"]
    # Segunda vez: nada a fazer (idempotente)
    assert sincronizar_tipos_projeto(banco) == {"criados": [], "corrigidos": [], "extras": []}


def test_corrige_nome_sem_trocar_o_id_e_sem_soltar_os_projetos(tmp_path):
    banco = _banco(tmp_path)
    with banco.begin() as conn:
        conn.execute(text("INSERT INTO categorias (id, nome, descricao) VALUES (3, 'Extenção', 'Projetos de Extenção')"))
        conn.execute(text("INSERT INTO projetos (titulo, status, categoria_id) VALUES ('Projeto Gaia', 'em_andamento', 3)"))

    resultado = sincronizar_tipos_projeto(banco)
    assert "Extenção -> Extensão" in resultado["corrigidos"]
    with banco.connect() as conn:
        assert conn.execute(text("SELECT nome FROM categorias WHERE id = 3")).scalar() == "Extensão"
        # O projeto continua apontando para o mesmo id, agora com o nome corrigido
        assert conn.execute(text(
            "SELECT c.nome FROM projetos p JOIN categorias c ON c.id = p.categoria_id WHERE p.titulo = 'Projeto Gaia'"
        )).scalar() == "Extensão"
    assert len(_categorias(banco)) == 4


def test_categoria_fora_da_lista_nao_e_apagada(tmp_path):
    banco = _banco(tmp_path)
    with banco.begin() as conn:
        conn.execute(text("INSERT INTO categorias (nome) VALUES ('Cultura')"))
    resultado = sincronizar_tipos_projeto(banco)
    assert resultado["extras"] == ["Cultura"]
    assert "Cultura" in [c.nome for c in _categorias(banco)]  # fica para o administrador decidir
