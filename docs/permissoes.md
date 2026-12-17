# Usuários e permissões

Cada pessoa entra com usuário e senha próprios. O que ela vê e edita depende de duas coisas:

- o **setor**, que define quais módulos existem para ela;
- o **perfil**, que define o que ela pode fazer nesses módulos.

| Perfil | Vê | Edita |
|---|---|---|
| Leitor | Módulos liberados ao setor | Nada |
| Leitor-editor | Módulos liberados ao setor | Só os módulos do próprio setor |
| Editor | Módulos liberados ao setor | Todos os que vê |
| Administrador | Tudo, inclusive auditoria e usuários | Tudo |

## Matriz setor × módulo (exemplo)

| Módulo | Produção | Qualidade | Escritório |
|---|---|---|---|
| Lotes e caixas | editar | ver | ver |
| Coletas e pesagens | ver | editar | ver |
| BOD e tubetes | editar | ver | ver |
| Vendas e clientes | ver | sem acesso | editar |
| Qualidade e ensaios | sem acesso | editar | sem acesso |
| Financeiro | sem acesso | sem acesso | só gerência |
| Dashboards | ver | ver | ver |

A matriz fica no banco (tabela `permissao_setor`) e o administrador ajusta pela tela, sem mexer no código.

## Regras

- Senhas são guardadas só como hash.
- Quem não tem acesso a um módulo não o vê no menu, e o servidor também recusa a ação. Esconder na tela não basta.
- Toda criação, correção ou cancelamento vai para a auditoria com autor, data, valor anterior e motivo.
