# Requisitos Funcionais:

| Código| Requisitos Funcionais|
:---:|:---:|
RF01 | Cadastra Professor
RF02 | Cadastra Aluno
RF03 | Cadastra Produto
RF04 | Login Professor
RF05 | Login Estudante
RF06 | Vizuaçização Produtos
RF07 | Cada Produto deve está vinculado a um ou mais projetos do campus

# Requisitos Não Funcionais:

|Código| Requisitos Não Funcionais|
|:---:|:---:|
RFN01 | Sistema deve ser uma aplicção Web híbrida
RFN02 | Sistema irá possuir um armazanamento dos dados
RFN03 | Modelagem em diagramas UML
RFN04 | Sistema é de código aberto

# Regras de Negócio:
Código| Regras de Negócio
|:---:|:---:|
RN01 | Vizualizar Produtos

# História de Usuário:

## Perfil Usuário Administrador - este usuário terá total acesso ao sistema e suas responsabilidades incluem:
+ Cadastrar, acessar e gerenciar outros usuários.
+ Cadastrar e gerenciar projetos.
+ Definir e gerenciar permissões de usuários.
+ Perfil Usuário Membro O usuário membro pode acessar seu perfil e seus projetos,
realizando ações conforme as permissões atribuídas a ele.

## Perfil Usuário Membro - este usuário membro pode acessar seu perfil e seus projetos,
realizando ações conforme as permissões atribuídas a ele. Existem três tipos de usuários
membros:
+ Discentes: Podem ser membros de um projeto ou gestores.
+ Docentes: Podem atuar como coordenadores, gestores ou administradores do sistema.
+ Colaboradores Externos: Podem ser membros de um projeto.

## Perfil Usuário Visitante - este usuário visitante tem acesso apenas aos produtos e realizar downloads dos arquivos:
**O perfil visitante deve vizualizar os projetos existentes e seus produtos podendo realizar o donwload se disponível.**