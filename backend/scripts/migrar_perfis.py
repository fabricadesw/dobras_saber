"""
Padroniza os perfis já gravados no banco para o novo Enum.

    admin, professor coordenador, bolsista, aluno ...  ->  administrador | professor | estudante

Uso (na pasta backend, com o venv ativo):
    python -m scripts.migrar_perfis            # mostra o que vai mudar
    python -m scripts.migrar_perfis --aplicar  # grava no banco
"""
import sys

from app.db.database import SessionLocal
import main  # noqa: F401  (registra todos os models)
from app.models.usuario import Usuario
from app.core.perfis import normalizar_perfil


def executar(aplicar: bool) -> int:
    db = SessionLocal()
    alterados, invalidos = 0, []
    try:
        for usuario in db.query(Usuario).all():
            atual = usuario.perfil
            try:
                novo = normalizar_perfil(atual).value
            except ValueError:
                invalidos.append((usuario.id, usuario.email, atual))
                continue
            if novo != atual:
                alterados += 1
                print(f"  #{usuario.id:<4} {usuario.email:<35} '{atual}' -> '{novo}'")
                if aplicar:
                    usuario.perfil = novo
        if aplicar:
            db.commit()
    finally:
        db.close()

    print(f"\n{alterados} usuário(s) {'atualizado(s)' if aplicar else 'a atualizar'}.")
    if invalidos:
        print("\nPerfis desconhecidos (ajuste manualmente ou pelo painel do admin):")
        for uid, email, perfil in invalidos:
            print(f"  #{uid} {email}: '{perfil}'")
    if not aplicar and alterados:
        print("Rode novamente com --aplicar para gravar.")
    return 1 if invalidos else 0


if __name__ == "__main__":
    sys.exit(executar("--aplicar" in sys.argv))
