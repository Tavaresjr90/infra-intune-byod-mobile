# 01 — Arquitetura, Baseline Manual e Pré-requisitos

## 1. Cenário Atual e Escopo

- **Identidade:** Active Directory On-Premises sincronizado com o Microsoft Entra ID via **Microsoft Entra Connect (AD Sync)**.
- **População total:** ~180 usuários.
- **Escopo da implantação:** **15 usuários** (grupo `GRP-Intune-BYOD-Mobile`) terão exigência de gerenciamento BYOD em smartphones pessoais para acessar e-mail e ferramentas do Microsoft 365.
- **Regra de isolamento:** Os demais **~165 colaboradores** fora do grupo alvo e todas as estações desktop/notebook (**Windows/macOS**) **não podem** ser impactados pelas políticas deste projeto.
- **Modelo de operação:** **100% manual via portal** (`intune.microsoft.com` e `entra.microsoft.com`), sem conexão de scripts externos ao tenant.

---

## 2. Baseline Inicial Registrada (Antes das Alterações)

Antes de alterar qualquer configuração, registre manualmente (ou via prints guardados fora do Git) o estado original do tenant:

| Componente | Estado Original (Baseline) | Ação no Projeto |
| :--- | :--- | :--- |
| **Acesso Condicional existente** | 1 política de MFA ativa (`CA-MFA-Existente`); 4 políticas gerenciadas pela Microsoft em `Desativado`; *Security Defaults* desativado. | **Não alterar** (preservar intacta). |
| **Escopo MDM (`Mobilidade`)** | `Escopo do usuário do MDM = Nenhum`; `WIP = Nenhum`. | Alterar para `Algum` (`GRP-Intune-BYOD-Mobile`) e desabilitar registro MDM ao adicionar conta no Windows. |
| **Dispositivos no Intune** | `0 dispositivos` cadastrados antes do piloto. | Ambiente limpo para rollout gradual. |
| **Restrições de Registro** | Apenas regra `Padrão (Todos os Usuários)` em todas as plataformas. | Fechar uso pessoal na padrão e abrir regra dedicada para o grupo dos 15. |
| **Google Play Gerenciado** | Conectado e ativo (`suporte-ti@<DOMINIO>`). | Manter ativo (não desconectar). |
| **Apple MDM Push Certificate** | `Não instalado` inicialmente. | Instalar com Conta Apple corporativa dedicada para habilitar iOS. |

---

## 3. Desenho de Arquitetura

```text
Usuário no grupo GRP-Intune-BYOD-Mobile (AD On-Premises — 15 usuários)
        │
        ├──► Excluído via GRP-CA-BYOD-Excluir (Cloud-Only) ou Break-Glass
        │       └─► [Kill-Switch instantâneo: sem bloqueio]
        │
        ├──► Acesso via Windows / macOS ──► Não filtrado pela CA Mobile ──► Acesso Normal
        │
        └──► Acesso via iOS / Android
                │
                ├──► Legacy Auth (EAS/IMAP/POP) ou Plataforma desconhecida/spoofada
                │       └─► [BLOQUEADO pelas CAs dedicadas]
                │
                ├──► App nativo (Apple Mail / Gmail) ou Browser pessoal
                │       └─► [BLOQUEADO pelo Acesso Condicional principal]
                │
                └──► Portal da Empresa (Intune) + Outlook / Teams / M365 gerenciados
                        ├─► Dispositivo em Conformidade (MDM) = OK
                        ├─► App Protection Policy (MAM) = OK
                        └─► [LIBERADO com container corporativo protegido]
```

---

## 4. Matriz de Impacto por Perfil

| Perfil | Acesso PC (Win/Mac) | Acesso Celular (Browser / App Nativo / Legacy) | Acesso Celular (Portal da Empresa + Apps M365) |
| :--- | :--- | :--- | :--- |
| **Demais colaboradores (~165)** | Sem alterações | Sem alterações | Não aplicável (enrollment pessoal bloqueado na regra padrão) |
| **Grupo `GRP-Intune-BYOD-Mobile` (15)** | Sem alterações | **Bloqueado** | **Liberado** (com PIN/Biometria e bloqueio de copiar/colar) |
| **Grupo `GRP-CA-BYOD-Excluir` (Cloud-Only)** | Sem alterações | Sem bloqueio da CA Mobile | Acesso normal (contingência rápida) |
| **Contas Break-Glass (Emergência)** | Sem alterações (Excluídas) | Sem alterações (Excluídas) | Sem alterações (Excluídas) |

---

## 5. Pré-requisitos Obrigatórios

### 5.1. Licenciamento (`M365 E3 (no Teams)` + `Teams Enterprise` separado)
- **Licença base do grupo BYOD:** **`Microsoft 365 E3 (no Teams)`** (contempla **Intune Plan 1**, **Entra ID P1**, Exchange Online, OneDrive e apps Office: Word, Excel, PowerPoint e Outlook).
- **Licença de Teams separada:** Como nem todos os colaboradores utilizam Teams, o **`Microsoft Teams Enterprise`** permanece atribuído **apenas aos usuários que utilizam Teams** (não misturar no mesmo licenciamento obrigatório de quem não usa Teams).
- **Cuidado na migração de `Microsoft 365 Business Standard` para `M365 E3 (no Teams)`:** O `Business Standard` inclui Teams; ao migrar um usuário que utiliza Teams, atribua `M365 E3 (no Teams)` **+** `Microsoft Teams Enterprise` antes de remover o `Business Standard`.
- **Demais colaboradores (~165):** Permanecem com `Microsoft 365 Business Standard` / licenças atuais sem impacto.

### 5.2. Contas de Emergência (Break-Glass)
- Utilizar **2 contas Global Administrator exclusivas da nuvem** (`admin@<TENANT>.onmicrosoft.com` e `adm-emergencia@<TENANT>.onmicrosoft.com`), sem dependência do AD On-Premises, com senhas fortes guardadas em cofre seguro.
- Ambas devem estar na aba **Excluir** de todas as políticas de Acesso Condicional do projeto.

### 5.3. Conectores e Escopo MDM
1. **Escopo MDM (`Entra admin center` > `Mobilidade (MDM e WIP)` > `Microsoft Intune`):**
   - **Escopo do usuário do MDM:** **`Algum`** -> `GRP-Intune-BYOD-Mobile`.
   - **Desabilitar o registro de MDM ao adicionar uma conta corporativa ou de estudante no Windows:** **`Sim`** *(impede que Windows pessoal entre em MDM via Configurações)*.
   - **WIP:** **`Nenhum`**. Confirmar também que **não há GPO de Auto-Enrollment MDM** nos computadores do AD.
2. **Apple MDM Push Certificate (APNs):**
   - Caminho: `Intune` > `Dispositivos` > `Registro` > `Apple` > `Certificado de push do MDM da Apple`.
   - Criar Conta Apple corporativa dedicada em `account.apple.com` usando e-mail de serviço da TI (`suporte-ti@<DOMINIO>`) e 2FA em telefone da TI guardado em cofre. Vence a cada **365 dias** e deve ser renovado com a **mesma** Conta Apple.
3. **Google Play Gerenciado (Android Enterprise):**
   - Caminho: `Intune` > `Dispositivos` > `Registro` > `Android` > `Google Play Gerenciado`.
   - Vinculado a uma conta institucional de TI (`suporte-ti@<DOMINIO>`).

### 5.4. Grupos de Segurança (Inclusão On-Premises + Kill-Switch Cloud-Only)
1. **Grupo de Inclusão (`GRP-Intune-BYOD-Mobile`):**
   - Criado no **AD On-Premises** em OU sincronizada pelo Entra Connect, **sem grupos aninhados**.
2. **Grupo Kill-Switch de Exclusão (`GRP-CA-BYOD-Excluir`):**
   - Criado **diretamente no Microsoft Entra ID (Cloud-Only)** como *Grupo de Segurança* (`Atribuída`).
   - Permite remover o bloqueio de um usuário em até 5 minutos sem depender do AD On-Premises ou do ciclo de sync do Entra Connect (~30 min).
