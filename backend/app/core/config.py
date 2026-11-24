from typing import List
from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    PROJECT_NAME: str = "Dobras do Saber API"
    
    # Configurações do Banco de Dados PostgreSQL
    DATABASE_URL: str = "postgresql://postgres:postgres@localhost:5432/dobras_do_saber"
    
    # Autenticação JWT
    SECRET_KEY: str = "c2VjcmV0X2tleV9kb2JyYXNfZG9fc2FiZXJfMjAyNg=="
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 120

    # CORS (RNF-03): origens do navegador que podem chamar a API.
    # Em produção, coloque no .env o endereço onde o app foi publicado, por exemplo:
    #   BACKEND_CORS_ORIGINS=["https://dobras.osorio.ifrs.edu.br"]
    #   BACKEND_CORS_ORIGIN_REGEX=
    BACKEND_CORS_ORIGINS: List[str] = [
        "http://localhost:3000",
        "http://localhost:5173",
        "http://localhost:8080",
        "http://127.0.0.1:8080",
        "http://10.0.2.2:8000",  # IP padrão do Emulador Android
    ]
    # Padrão aceito além da lista: localhost/127.0.0.1 em qualquer porta, porque o
    # "flutter run -d chrome" abre o app numa porta diferente a cada vez.
    # Deixe vazio no .env (BACKEND_CORS_ORIGIN_REGEX=) para desligar em produção.
    BACKEND_CORS_ORIGIN_REGEX: str = r"^https?://(localhost|127\.0\.0\.1)(:\d+)?$"

    # Diretório de Uploads
    UPLOADS_DIR: str = "uploads"

    # Registro de erros (RNF-08): LOG_DIR/erros.log, com rotação
    LOG_DIR: str = "logs"
    LOG_MAX_MB: int = 1      # tamanho de cada arquivo
    LOG_ARQUIVOS: int = 5    # quantos arquivos antigos guardar

    # Regras de upload (RNF-06): tamanho máximo por arquivo e extensões aceitas
    UPLOAD_MAX_MB: int = 20
    UPLOAD_EXTENSOES: List[str] = [".pdf", ".png", ".jpg", ".jpeg", ".docx", ".pptx", ".xlsx", ".zip"]

    model_config = SettingsConfigDict(
        env_file=".env", 
        env_file_encoding="utf-8",
        extra="ignore"
    )

settings = Settings()