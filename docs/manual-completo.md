# 📘 Manual Completo do Usuário — Hub Conexão

> Documento consolidado que descreve o que é a aplicação, como ela funciona e o que cada papel (role) pode fazer, com passos operacionais. Este manual reúne e atualiza o conteúdo de `docs/manual-cadastro.md`, `docs/manual-cliente.md`, `docs/manual-gestor.md` e `docs/manual-admin.md`, e acrescenta funcionalidades presentes no código mas ainda não documentadas nos manuais anteriores (seleção de ambiente, permissões granulares, auditoria, manutenção e onboarding).
>
> Referências no formato `arquivo:linha` apontam para o código-fonte correspondente.

---

## Índice

1. [O que é o Hub Conexão](#1-o-que-é-o-hub-conexão)
2. [Como a aplicação funciona (visão técnica resumida)](#2-como-a-aplicação-funciona-visão-técnica-resumida)
3. [Papéis (roles) e o que cada um pode fazer](#3-papéis-roles-e-o-que-cada-um-pode-fazer)
4. [Cadastro e acesso](#4-cadastro-e-acesso)
5. [Seleção de ambiente](#5-seleção-de-ambiente)
6. [Onboarding (boas-vindas e tour guiado)](#6-onboarding-boas-vindas-e-tour-guiado)
7. [Jornada do Cliente / Consultor / Distribuidor](#7-jornada-do-cliente--consultor--distribuidor)
8. [Jornada do Gestor (Manager)](#8-jornada-do-gestor-manager)
9. [Jornada do Super Admin](#9-jornada-do-super-admin)
10. [Idioma (i18n)](#10-idioma-i18n)
11. [Gamificação](#11-gamificação)
12. [Permissões granulares](#12-permissões-granulares)
13. [Auditoria](#13-auditoria)
14. [Métricas](#14-métricas)
15. [Manutenção por ambiente](#15-manutenção-por-ambiente)
16. [Configurações e identidade visual](#16-configurações-e-identidade-visual)
17. [Atalhos de teclado](#17-atalhos-de-teclado)
18. [Problemas comuns](#18-problemas-comuns)
19. [Documentos relacionados](#19-documentos-relacionados)

---

## 1. O que é o Hub Conexão

O **Hub Conexão** (Conexão Digital Implant) é uma plataforma multi-idioma de compartilhamento de conhecimento e materiais educacionais (PDF, vídeo, áudio, imagem e páginas HTML interativas) voltada ao ecossistema odontológico de implantes. `docs/SPEC.md:1-16`

Principais capacidades:
- Trilhas de aprendizagem (coleções de materiais em sequência) com progresso e XP.
- Gamificação por pontos de experiência (XP) e níveis/patentes configuráveis.
- Painéis de Administração e Gestão com métricas em tempo real.
- Cadastro **exclusivo por convite**, com o papel (role) do usuário já embutido no link.
- Identidade visual (marca, cores, efeitos) customizável sem alterar código.
- Suporte a três idiomas: Português (pt-br), Inglês (en-us) e Espanhol (es-es).

Stack: React 18 + Vite 5 + TypeScript + Tailwind + shadcn/ui, com backend em Lovable Cloud (Postgres/Supabase, Auth, Storage e Edge Functions). `docs/SPEC.md:13`

---

## 2. Como a aplicação funciona (visão técnica resumida)

- **Frontend**: SPA React Router com rotas principais `/`, `/auth`, `/dashboard`, `/admin`. `src/App.tsx`
- **Contextos globais**: `AuthContext` (sessão/usuário), `BrandContext` (identidade visual/config), `EnvironmentContext` (ambiente ativo), `LanguageContext` (idioma), `PermissionsContext` (permissões efetivas), `ThemeContext`, `ShortcutContext`. `src/contexts/`
- **Modo escuro permanente** — não existe alternância clara/escuro; a interface opera sempre em dark mode. `docs/SPEC.md:48`
- **Banco de dados**: Postgres com Row Level Security (RLS) ativo em todas as tabelas. Papéis vivem exclusivamente em `user_roles` (nunca em `profiles`), validados por `has_role()`. `docs/database-schema.md:25,64-73`
- **Edge Functions**: `delete-user` (exclusão definitiva de usuário), `generate-trail-cover` (capa de trilha via IA), `translate-title` (tradução automática de título). `docs/SPEC.md:96-104`
- **Auditoria**: ações administrativas relevantes (criar, editar, excluir, aprovar, rejeitar, ativar/desativar, exportar, etc.) são registradas em `audit_logs`, exceto ações do Super Admin e contas de demonstração. `src/lib/audit.ts:27-52`
- **Permissões**: além do papel do usuário, o sistema possui uma camada de permissões granulares por chave (`role_permissions` e `user_permissions`), calculadas pela função `get_effective_permissions`. `src/contexts/PermissionsContext.tsx:64-79`

---

## 3. Papéis (roles) e o que cada um pode fazer

| Papel | Resumo | Ambientes que pode acessar |
|---|---|---|
| **super_admin** | Acesso total: CRUD em materiais, trilhas, usuários, convites, permissões, temas, gamificação, manutenção e auditoria. | Admin, Gestor e Usuário (sempre todos). `src/lib/environments.ts:80-82` |
| **manager (Gestor)** | Leitura ampla por padrão (materiais, usuários, trilhas, métricas); permissões granulares podem liberar ações extras. Não pode excluir registros — exclusão é exclusiva do Super Admin. | Gestor (e, conforme permissões concedidas, Usuário). |
| **consultant (Consultor)** | Consome materiais e trilhas liberados para o papel `consultant`. | Ambiente do Usuário. |
| **distributor (Distribuidor)** | Consome materiais e trilhas liberados para o papel `distributor`. | Ambiente do Usuário. |
| **client (Cliente)** | Consome materiais liberados para `client`; único papel com campo de CRO (registro profissional). | Ambiente do Usuário. |

Cada usuário pode acumular acesso a **mais de um ambiente** dependendo das permissões efetivas que possui (papel + concessões/revogações individuais). `src/lib/environments.ts:41-71`

---

## 4. Cadastro e acesso

### 4.1 Convite
O cadastro só é possível por link de convite gerado por um administrador (ou por quem tiver a permissão `invites.create`/`invites.generate_link`). O convite já define o papel do futuro usuário. `docs/manual-cadastro.md:21-38`

Passos:
1. Administrador acessa **Configurações → Convites**, escolhe o papel e a validade (padrão 7 dias) e gera o link.
2. O link (`/auth?invite=<token>` ou `/?token=<token>`) é enviado ao convidado por WhatsApp, e-mail etc.
3. O convidado abre o link; o token é validado automaticamente.
4. Preenche o formulário: Nome completo, Email, Senha, WhatsApp e, se o papel for Cliente, o CRO (opcional).
5. Ao confirmar, a conta é criada com status **Pendente**.
6. O administrador aprova (ativa), rejeita (com motivo obrigatório) ou mantém pendente.
7. Após aprovação, o usuário faz login normalmente com email e senha.

### 4.2 Login
Tela `/auth`: campos de email e senha, botão "Entrar na Plataforma", recuperação de senha via fluxo nativo do Supabase. `docs/requirements.md:16`

### 4.3 Ambiente de teste (contas demo)
Contas `@demo.com` permitem explorar o sistema com dados fictícios (mock), sem afetar o banco real. `docs/manual-cadastro.md:152-170`

---

## 5. Seleção de ambiente

Quando um usuário tem permissões que dão acesso a mais de um ambiente (Admin, Gestor, Usuário), a plataforma exibe a tela **"Selecione o ambiente de acesso"** logo após o login, com um cartão para cada ambiente elegível. `src/pages/EnvironmentSelector.tsx:38-44`

- **Painel Administrativo** — gestão de materiais, trilhas, usuários, convites e configurações (somente Super Admin). `src/lib/environments.ts:14-19`
- **Painel do Gestor** — visão consolidada de usuários, convites e métricas. `src/lib/environments.ts:20-25`
- **Ambiente do Usuário** — acesso a materiais, trilhas e gamificação. `src/lib/environments.ts:26-31`

O ambiente escolhido é lembrado por usuário (armazenado localmente) até que ele troque manualmente ou faça logout. `src/lib/environments.ts:107-126`

---

## 6. Onboarding (boas-vindas e tour guiado)

Na primeira visita a um ambiente, o sistema pode exibir, em sequência:
1. **Seleção de idioma** (apenas no primeiro acesso ao Ambiente do Usuário), para carregar o tour no idioma escolhido. `src/components/onboarding/OnboardingProvider.tsx:68-83`
2. **Modal de boas-vindas**, com opção de iniciar o tour guiado ou marcar "não mostrar novamente".
3. **Tour guiado** (tooltips destacando elementos da tela), específico para cada ambiente e papel.

O usuário pode reabrir o tour manualmente a qualquer momento (botão de ajuda/onboarding disponível na interface). `src/components/onboarding/OnboardingProvider.tsx:105-110`

---

## 7. Jornada do Cliente / Consultor / Distribuidor

A interface de dashboard é a mesma para os três papéis — o que muda são os materiais e trilhas liberados pelo administrador via `allowed_roles`. `docs/manual-cliente.md:1-3`

### 7.1 Estrutura da tela
- **Sidebar**: cartão de nível/XP, alternância Materiais ↔ Trilhas, filtros por tipo e por tags.
- **Área principal**: busca, grade de cards, paginação.
- **Header**: seletor de idioma (PT/EN/ES), nível e XP, logout.

### 7.2 Consumir um material
1. Filtrar por tipo (PDF, Imagem, Vídeo, Áudio, Página Interativa) ou por tag.
2. Buscar pelo título (`Ctrl+F` foca a busca).
3. Clicar no card do material — abre o **Visualizador Modal**.
4. Ao abrir pela primeira vez, 30% do XP do material é creditado; ao fechar o modal, os 70% restantes são creditados e o material é marcado como concluído. `docs/manual-cliente.md:143-154`

### 7.3 Trilhas de aprendizagem
1. Alternar para a aba "Trilhas".
2. Selecionar uma trilha para ver o banner e a timeline ordenada de materiais.
3. Cada item mostra status (não iniciado / em andamento / concluído) e botão de ação ("Iniciar", "Continuar" ou "Revisar").
4. Ao concluir todos os materiais da trilha, há uma celebração em tela cheia e o XP bônus da trilha é creditado automaticamente. `docs/manual-cliente.md:207-216`

### 7.4 Progresso e XP
O cartão de nível na sidebar mostra o nível atual, XP acumulado e quanto falta para o próximo nível, conforme as patentes configuradas pelo administrador. `docs/manual-cliente.md:156-164`

---

## 8. Jornada do Gestor (Manager)

Por padrão, o Gestor tem acesso de leitura ampla, mas o alcance exato depende das **permissões granulares** atribuídas ao papel `manager` (seção 12). `docs/manual-gestor.md:1-3`

Abas típicas do painel: Materiais, Usuários, Trilhas e Métricas — todas em modo de visualização (sem criar/editar/excluir/exportar por padrão). `docs/manual-gestor.md:24-35`

- **Materiais**: busca e filtro por tipo; tabela com título, tipo, status, permissões, idiomas disponíveis e XP.
- **Usuários**: busca e filtro por papel; tabela com dados de contato, papel, permissões de tipo e status (Ativo/Pendente/Inativo/Recusado).
- **Trilhas**: cards com metadados da trilha e timeline informativa de materiais.
- **Métricas**: KPIs (visualizações totais, usuários únicos, material mais acessado, trilhas iniciadas/concluídas, taxa de conclusão), rankings de materiais e usuários, e gráficos (área, pizza, barras). `docs/manual-gestor.md:150-194`

> Se concessões extras forem atribuídas ao papel `manager` (via Permissões por papel), botões de criação/edição/exportação e o acesso ao Ambiente do Usuário podem aparecer. `src/lib/environments.ts:41-62`

---

## 9. Jornada do Super Admin

O Super Admin tem acesso total e é o único papel que pode configurar permissões, excluir registros definitivamente e ativar manutenção. `docs/manual-admin.md:1-5`, `src/components/hub/PermissionsPanel.tsx:16-24`

Abas do painel administrativo (`src/pages/Admin.tsx:865-2061`):

| Aba | Descrição |
|---|---|
| **Materiais** | CRUD completo: criar, editar, ativar/desativar, excluir, gerenciar assets por idioma. |
| **Trilhas (Coleções)** | CRUD de trilhas, seleção e reordenação de materiais, geração de capa por IA. |
| **Métricas / Analytics** | KPIs, rankings, gráficos, filtros avançados por tipo/papel, exportação CSV e PDF. |
| **Usuários** | Aprovar, rejeitar (com motivo), ativar/desativar, editar, comunicar, excluir, exportar CSV. |
| **Configurações** | Identidade visual, integrações (webhook), temas, gamificação, convites. |
| **Permissões** | Matriz de permissões por papel e por usuário (seção 12). |
| **Auditoria** | Histórico de ações administrativas (seção 13). |
| **Manutenção** | Bloqueio temporário de ambientes (seção 15). |

### 9.1 Gestão de materiais
1. "+ Adicionar Material" → título (PT/EN/ES), tipo, XP, tags, papéis permitidos, assets por idioma, status de tradução.
2. Editar (ícone lápis) ou excluir (ícone lixeira, com confirmação) a qualquer momento. `docs/manual-admin.md:71-98`

### 9.2 Gestão de trilhas
1. "+ Nova Coleção" → título/descrição multi-idioma, capa (URL ou gerada por IA), XP bônus, papéis permitidos, seleção/ordem de materiais.
2. Timeline expansível mostra a sequência de materiais da trilha. `docs/manual-admin.md:192-216`

### 9.3 Gestão de usuários
- Aprovar (ativa a conta), Rejeitar (exige motivo), Desativar/Reativar, Comunicar (mensagem ao usuário), Editar (dados/perfil/permissões de tipo), Excluir (definitivo, via Edge Function `delete-user`), Exportar CSV. `docs/manual-admin.md:123-166`

### 9.4 Convites
- Selecionar papel e validade → gerar link → compartilhar (WhatsApp) → acompanhar status (Ativo/Usado/Expirado) → copiar ou excluir convite. `docs/manual-admin.md:443-476`

---

## 10. Idioma (i18n)

A plataforma suporta PT-BR, EN-US e ES-ES. O seletor de idioma no header troca a interface e os títulos de materiais/trilhas quando disponíveis nesse idioma (com fallback para PT-BR). `docs/requirements.md:52-55` A tradução de títulos pode ser gerada automaticamente por IA na criação/edição de materiais (`translate-title`). `docs/SPEC.md:102`

---

## 11. Gamificação

- Cada material tem um valor de XP definido pelo administrador; 30% é creditado ao abrir pela primeira vez e 70% ao concluir (fechar o visualizador). `docs/manual-cliente.md:143-154`
- Trilhas concluídas geram um **XP bônus** adicional e uma celebração visual.
- **Patentes/níveis** (`gamification_levels`) são configuráveis pelo Super Admin: nome, XP mínimo, cor e ordem. `docs/manual-admin.md:403-439`

---

## 12. Permissões granulares

Além do papel (role), o sistema possui uma camada de **permissões por chave** (ex.: `materials.create`, `users.approve_pending`, `analytics.export`), organizada por módulo (Materiais, Trilhas, Usuários, Convites, Gamificação, Configurações, Analytics). `src/components/hub/PermissionsPanel.tsx:63-71`

Somente o **Super Admin** acessa a aba **Permissões**, com duas visões:

1. **Por papel** — matriz com uma coluna por papel (exceto Super Admin, que tem tudo e não é editável) e uma linha por permissão; marcar/desmarcar caixas e salvar por papel ou salvar tudo. A cada papel é exibido também quais ambientes ele passa a acessar com aquele conjunto de permissões. `src/components/hub/PermissionsPanel.tsx:73-231, 337`
2. **Por usuário** — concede (`grant`) ou revoga (`revoke`) permissões específicas para um usuário individual, sobrepondo o que o papel já concede. `src/contexts/PermissionsContext.tsx:33-38, 146-162`

A permissão efetiva de um usuário é a união das permissões do papel com suas concessões, descontando revogações — calculada pela função de banco `get_effective_permissions`. `src/contexts/PermissionsContext.tsx:69-79`

---

## 13. Auditoria

A aba **Auditoria** (Super Admin) lista o histórico de ações administrativas relevantes: criar, editar, excluir, ativar/desativar, compartilhar, aprovar, rejeitar, login/logout, exportar. `src/lib/audit.ts:3-15`, `src/components/hub/AuditLogPanel.tsx:6-42`

- Cada registro traz usuário responsável, módulo, ação, tipo/identificador/rótulo da entidade afetada, detalhes e data/hora.
- Ações do **Super Admin** e de **contas de demonstração** não aparecem na auditoria, por decisão de produto. `src/lib/audit.ts:34-35, 87-90`
- É possível buscar e filtrar por módulo e por ação.

---

## 14. Métricas

Alimentadas pelos registros imutáveis de `access_logs` (toda visualização de material é logada), `user_progress` (conclusão por material) e `collection_progress` (conclusão por trilha). `docs/SPEC.md:118-125`

KPIs disponíveis: Total de Visualizações, Usuários Únicos, Material Mais Acessado, Trilhas Iniciadas, Trilhas Concluídas, Taxa de Conclusão. Também há rankings de materiais e de usuários, e gráficos de área, pizza e barras. `docs/manual-admin.md:229-276`

Exclusivo do Super Admin: filtros avançados por tipo de material e por papel de usuário, exportação em CSV e em PDF (paisagem, screenshot da aba). `docs/manual-admin.md:240-289`

---

## 15. Manutenção por ambiente

Exclusivo do Super Admin. Permite bloquear temporariamente o acesso a um ambiente específico (Painel Administrativo, Painel do Gestor ou Ambiente do Usuário), definindo data/hora prevista de retorno e mensagem opcional exibida aos usuários. `src/components/hub/MaintenancePanel.tsx:117-136`

- O Super Admin nunca fica bloqueado, mesmo com a manutenção ativa. `src/components/hub/MaintenancePanel.tsx:132-133`
- Passos: ativar o interruptor do ambiente desejado → preencher retorno previsto e mensagem → "Salvar configuração".

---

## 16. Configurações e identidade visual

Sub-seções da aba **Configurações** (Super Admin): `docs/manual-admin.md:293-306`

1. **Identidade Visual** — nome do app e logo (URL ou upload).
2. **Integrações** — URL de webhook para notificar sistemas externos.
3. **Temas** — editor de ~42 tokens de cor (base, tipografia, bordas, marca, gradientes, feedback, componentes) e efeitos visuais (blobs, grão, glassmorphism) por ambiente (Global, Auth, Client, Manager, Admin). A plataforma opera em dark mode permanente. `docs/manual-admin.md:342-401`
4. **Gamificação** — CRUD de patentes/níveis de XP.
5. **Convites** — geração, listagem, cópia e exclusão de links de convite.

---

## 17. Atalhos de teclado

| Atalho | Ação |
|---|---|
| `Ctrl + F` | Focar na barra de busca |
| `Escape` | Fechar modal aberto / limpar busca e filtros |
| `?` | Abrir o painel de ajuda com os atalhos disponíveis |

Atalhos são desativados enquanto o cursor está em um campo de texto. `docs/manual-cliente.md:243-256`

---

## 18. Problemas comuns

| Situação | Causa/solução |
|---|---|
| "Tabelas do banco de dados não encontradas" / "Banco Incompleto" | Configuração do backend incompleta; administrador do sistema deve aplicar o SQL indicado no modal. `docs/manual-cadastro.md:174-183` |
| Link de convite não funciona | Verificar expiração (padrão 7 dias) e se já foi usado (uso único); solicitar novo link. `docs/manual-cadastro.md:185-188` |
| "Email ou senha incorretos" | Conferir credenciais digitadas. |
| "Este e-mail já está cadastrado" | Já existe conta — usar a tela de login. |
| Cadastro recusado | Ler o motivo informado pelo administrador e solicitar esclarecimento/novo convite. `docs/manual-cadastro.md:107-118` |

---

## 19. Documentos relacionados

- `docs/SPEC.md` — Especificação técnica consolidada
- `docs/requirements.md` — Requisitos funcionais e não-funcionais
- `docs/database-schema.md` — Schema de banco de dados e RLS
- `docs/design.md`, `docs/branding-guide.md`, `docs/design-system-dark.md` — Identidade visual
- `docs/manual-cadastro.md` — Manual de cadastro e acesso
- `docs/manual-cliente.md` — Manual do Cliente/Distribuidor/Consultor
- `docs/manual-gestor.md` — Manual do Gestor
- `docs/manual-admin.md` — Manual do Super Admin
- `docs/deploy-vps.md` — Deploy alternativo
- `docs/demo-credentials.md` — Contas de demonstração
