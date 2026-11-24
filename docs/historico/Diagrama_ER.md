# Diagrama ER #

    USUARIO ||--o{ PROJETO : coordena
    USUARIO ||--o{ PRODUTO : cadastra
    PROJETO ||--o{ PRODUTO : origina
    PRODUTO ||--o{ ARQUIVO : contem
    PRODUTO }|--|{ CATEGORIA : possui 


    USUARIO {
        int id PK
        string nome
        string email
        string senha_hash
        string perfil
        string status
    }

    PROJETO {
        int id PK
        string titulo
        string resumo
        int id_coordenador FK
    }

    PRODUTO {
        int id PK
        string titulo
        string resumo
        string descricao_detalhada
        string instrucoes_uso
        string status
        string motivo_devolucao
        int id_projeto FK
        int id_autor FK
        timestamp data_criacao
        timestamp data_publicacao
    }

    ARQUIVO {
        int id PK
        string nome_original
        string caminho_arquivo
        string mimetype
        int tamanho_bytes
        int id_produto FK
    }

    CATEGORIA {
        int id PK
        string nome
        string descricao
    }   