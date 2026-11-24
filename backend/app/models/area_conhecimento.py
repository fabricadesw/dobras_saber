"""
Áreas do Conhecimento do CNPq (tabela oficial, 4 níveis).

O código de 8 dígitos carrega a hierarquia:
    1 0 3 0 3 0 2 2
    │ └┬┘ └┬┘ └┬┘ └─ dígito verificador
    │  │   │   └──── especialidade
    │  │   └──────── subárea
    │  └──────────── área
    └─────────────── grande área
Por isso "tudo que está dentro de Ciência da Computação (10300007)" são os
códigos que começam com "103" — ver `prefixo_hierarquico`.
"""
from sqlalchemy import Boolean, Column, ForeignKey, Integer, String
from sqlalchemy.orm import relationship

from app.db.database import Base

NOMES_NIVEIS = {1: "grande área", 2: "área", 3: "subárea", 4: "especialidade"}

# Quantos dígitos iniciais identificam cada nível
_DIGITOS_POR_NIVEL = {1: 1, 2: 3, 3: 5, 4: 7}


def prefixo_hierarquico(codigo: str, nivel: int) -> str:
    """Prefixo compartilhado por um item e todos os seus descendentes."""
    return codigo[: _DIGITOS_POR_NIVEL[nivel]]


class AreaConhecimento(Base):
    __tablename__ = "areas_conhecimento"

    codigo = Column(String(8), primary_key=True)
    nome = Column(String, nullable=False, index=True)
    nivel = Column(Integer, nullable=False, index=True)  # 1 a 4
    codigo_pai = Column(String(8), ForeignKey("areas_conhecimento.codigo"), nullable=True, index=True)
    # True quando o item não tem subdivisões: é onde a classificação termina
    folha = Column(Boolean, nullable=False, default=False)

    pai = relationship("AreaConhecimento", remote_side=[codigo])

    @property
    def nome_nivel(self) -> str:
        return NOMES_NIVEIS.get(self.nivel, "")

    @property
    def caminho(self) -> list["AreaConhecimento"]:
        """Da grande área até este item, ex.: [Exatas, Computação, Metodologia, Eng. de Software]."""
        itens = []
        atual = self
        while atual is not None:
            itens.append(atual)
            atual = atual.pai
        return list(reversed(itens))
