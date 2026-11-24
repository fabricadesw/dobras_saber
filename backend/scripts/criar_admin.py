"""
Cria (ou promove) um usuário administrador.

Como o cadastro público agora só cria estudantes, este script é a forma de
gerar o primeiro admin do sistema.

Uso (na pasta backend, com o venv ativo):
    python -m scripts.criar_admin --email admin@ifrs.edu.br --nome "Administrador"
    (a senha é pedida no terminal, sem aparecer na tela)
"""
import argparse
import getpass

from app.db.database import SessionLocal, engine, Base
import main  # noqa: F401  (registra todos os models)
from app.models.usuario import Usuario
from app.core.perfis import Perfil, StatusUsuario
from app.core.security import gerar_hash_senha


def main_cli():
    parser = argparse.ArgumentParser(description="Cria ou promove um administrador.")
    parser.add_argument("--email", required=True)
    parser.add_argument("--nome", default="Administrador")
    parser.add_argument("--senha", help="Se omitida, será pedida no terminal.")
    args = parser.parse_args()

    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        usuario = db.query(Usuario).filter(Usuario.email == args.email).first()
        if usuario:
            usuario.perfil = Perfil.ADMINISTRADOR.value
            usuario.status = StatusUsuario.ATIVO.value
            if args.senha:
                usuario.senha_hash = gerar_hash_senha(args.senha)
            db.commit()
            print(f"Usuário '{args.email}' promovido a administrador.")
            return

        senha = args.senha or getpass.getpass("Senha do novo administrador: ")
        if len(senha) < 6:
            raise SystemExit("A senha precisa ter pelo menos 6 caracteres.")
        db.add(Usuario(
            nome=args.nome,
            email=args.email,
            senha_hash=gerar_hash_senha(senha),
            perfil=Perfil.ADMINISTRADOR.value,
            status=StatusUsuario.ATIVO.value,
        ))
        db.commit()
        print(f"Administrador '{args.email}' criado com sucesso.")
    finally:
        db.close()


if __name__ == "__main__":
    main_cli()
