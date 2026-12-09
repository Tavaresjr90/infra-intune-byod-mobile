# 01 — Arquitetura e Pré-requisitos

## 1. Cenário Atual e Escopo

- **Identidade:** Active Directory On-Premises sincronizado com o Microsoft Entra ID via **Microsoft Entra Connect (AD Sync)**.
- **População total:** ~180 usuários.
- **Escopo da implantação:** Apenas um subconjunto definido de usuários (grupo de segurança dedicado) terá exigência de gerenciamento BYOD em smartphones pessoais.
- **Regra de isolamento:** Usuários fora do grupo alvo e dispositivos desktop/notebook (Windows/macOS) **não podem** ser impactados pelas políticas deste projeto.

---

## 2. Desenho de Arquitetura

```text
Usuário no grupo GRP-Intune-BYOD-Mobile
        │
        ├──► Acesso via Windows / macOS ──► Não filtrado pela CA Mobile ──► Acesso Normal
        │
        └──► Acesso via iOS / Android
                │
                ├──► App nativo (Apple Mail / Gmail) ou Browser pessoal
                │       └─► [BLOQUEADO pelo Acesso Condicional]
                │
                └──► Portal da Empresa (Intune) + Outlook / Teams gerenciados
                        ├─► Dispositivo em Conformidade (MDM) = OK
                        ├─► App Protection Policy (MAM) = OK
                        └─► [LIBERADO com container corporativo protegido]
```

---

## 3. Matriz de Impacto por Perfil

| Perfil | Acesso PC (Win/Mac) | Acesso Celular (Browser / App Nativo) | Acesso Celular (Portal da Empresa + Apps M365) |
| :--- | :--- | :--- | :--- |
| **Demais colaboradores (~170+)** | Sem alterações | Sem alterações | Opcional (não exigido) |
| **Grupo `GRP-Intune-BYOD-Mobile`** | Sem alterações | **Bloqueado** | **Liberado** (com PIN/Biometria e bloqueio de copiar/colar) |
| **Contas Break-Glass (Emergência)** | Sem alterações (Excluídas) | Sem alterações (Excluídas) | Sem alterações (Excluídas) |

---

## 4. Pré-requisitos Obrigatórios

### 4.1. Licenciamento
- Cada usuário incluído no grupo `GRP-Intune-BYOD-Mobile` deve possuir licença que contemple:
  - **Microsoft Intune Plan 1**
  - **Microsoft Entra ID P1** *(obrigatório para Conditional Access)*
- Exemplos compatíveis: **Microsoft 365 Business Premium**, **Microsoft 365 E3** ou **E5** (ou add-ons equivalentes).

### 4.2. Contas de Emergência (Break-Glass)
- Antes de criar qualquer política de **Conditional Access**, certifique-se de possuir **2 contas Global Administrator exclusivas da nuvem** (`@tenant.onmicrosoft.com`), sem dependência do AD On-Premises, com senhas longas armazenadas em cofre seguro.
- Essas contas **devem estar explicitamente na lista de exclusão (`Exclude`)** de todas as políticas de Acesso Condicional.

### 4.3. Conectores no Microsoft Intune
1. **Apple MDM Push Certificate (APNs):**
   - Caminho: `Intune admin center` > `Tenant administration` > `Connectors and tokens` > `Apple MDM Push certificate`.
   - **Regra crítica:** Utilizar uma conta Apple corporativa dedicada (ex.: `apple-mdm@suaempresa.com.br`), nunca um Apple ID pessoal de colaborador. O certificado vence a cada **365 dias** e precisa ser renovado com o **mesmo** Apple ID.
2. **Managed Google Play (Android Enterprise):**
   - Caminho: `Intune admin center` > `Devices` > `Enrollment` > `Android` > `Managed Google Play`.
   - Vincular uma conta Google corporativa para habilitar a criação do **Perfil de Trabalho (Work Profile)** nos aparelhos Android pessoais.

### 4.4. Grupo de Segurança de Escopo
- Criar o grupo `GRP-Intune-BYOD-Mobile`:
  - **Opção A (Cloud-Only — mais ágil para piloto):** Criado direto no Microsoft Entra ID como *Security Group* com associação `Assigned`.
  - **Opção B (AD On-Premises):** Criado em OU sincronizada pelo Entra Connect e sincronizado via `Start-ADSyncSyncCycle -PolicyType Delta`.
- **Importante:** Criar também um grupo de exclusão para emergências/testes ou usar as contas Break-Glass diretamente na exclusão da política de Acesso Condicional.
