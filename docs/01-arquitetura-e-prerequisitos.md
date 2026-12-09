# 01 — Arquitetura e Pré-requisitos

## 1. Cenário Atual e Escopo

- **Identidade:** Active Directory On-Premises sincronizado com o Microsoft Entra ID via **Microsoft Entra Connect (AD Sync)**.
- **População total:** ~180 usuários.
- **Escopo da implantação:** **15 usuários** (grupo `GRP-Intune-BYOD-Mobile`) terão exigência de gerenciamento BYOD em smartphones pessoais para acessar e-mail e ferramentas do Microsoft 365.
- **Regra de isolamento:** Os demais **~165 colaboradores** fora do grupo alvo e todas as estações desktop/notebook (**Windows/macOS**) **não podem** ser impactados pelas políticas deste projeto.

---

## 2. Desenho de Arquitetura

```text
Usuário no grupo GRP-Intune-BYOD-Mobile (AD On-Premises)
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

## 3. Matriz de Impacto por Perfil

| Perfil | Acesso PC (Win/Mac) | Acesso Celular (Browser / App Nativo / Legacy) | Acesso Celular (Portal da Empresa + Apps M365) |
| :--- | :--- | :--- | :--- |
| **Demais colaboradores (~165)** | Sem alterações | Sem alterações | Não aplicável (enrollment pessoal bloqueado na regra padrão) |
| **Grupo `GRP-Intune-BYOD-Mobile` (15)** | Sem alterações | **Bloqueado** | **Liberado** (com PIN/Biometria e bloqueio de copiar/colar) |
| **Grupo `GRP-CA-BYOD-Excluir` (Cloud-Only)** | Sem alterações | Sem bloqueio da CA Mobile | Acesso normal (contingência rápida) |
| **Contas Break-Glass (Emergência)** | Sem alterações (Excluídas) | Sem alterações (Excluídas) | Sem alterações (Excluídas) |

---

## 4. Pré-requisitos Obrigatórios

### 4.1. Licenciamento (15 licenças)
- Cada um dos 15 usuários do grupo `GRP-Intune-BYOD-Mobile` precisa de licença que inclua **Microsoft Intune Plan 1** + **Microsoft Entra ID P1** *(obrigatório para Conditional Access)* + aplicativos Microsoft 365:
  - **Microsoft 365 E3** *(já contempla Office Apps, Intune Plan 1 e Entra ID P1)*, **ou**
  - **Office 365 E3 + EMS E3**, **ou** **Microsoft 365 Business Premium**.
  - *Atenção:* Caso possua apenas o add-on **EMS E3**, confirme se os usuários já possuem licença base com os aplicativos Microsoft 365.
- **Boa prática:** Faça a **atribuição de licença por grupo** diretamente no grupo `GRP-Intune-BYOD-Mobile`. Como há exatamente 15 licenças, caso um 16º usuário seja inserido acidentalmente, o Entra ID gerará erro explícito de licença em vez de deixar o usuário entrar sem licença/conformidade.
- **Piloto:** Como não há licenças excedentes para contas de teste dedicadas, selecione **2 ou 3 usuários dentre os próprios 15** para a fase piloto de 48h.

### 4.2. Contas de Emergência (Break-Glass)
- Garanta **2 contas Global Administrator exclusivas da nuvem** (`@tenant.onmicrosoft.com`), sem dependência do AD On-Premises, com senhas fortes armazenadas em cofre seguro.
- Essas contas **devem estar explicitamente na lista de exclusão (`Exclude`)** de todas as políticas de Acesso Condicional.

### 4.3. Conectores e Escopo MDM no Intune / Entra ID
1. **Escopo MDM (`Entra admin center` > `Mobility (MDM and MAM)` > `Microsoft Intune`):**
   - Configure **MDM user scope** como **`Some`** e selecione apenas o grupo **`GRP-Intune-BYOD-Mobile`**.
   - **Nunca** deixe como `All` neste projeto, pois computadores Windows ingressados no Entra ID poderiam entrar em auto-enrollment se houver GPO ou configuração local ativa. Confirme também no AD On-Premises que **não há GPO de Auto-Enrollment MDM** aplicada às estações de trabalho.
2. **Apple MDM Push Certificate (APNs):**
   - Caminho: `Intune admin center` > `Tenant administration` > `Connectors and tokens` > `Apple MDM Push certificate`.
   - **Regra crítica:** Utilizar uma conta Apple corporativa dedicada (ex.: `apple-mdm@suaempresa.com.br`), nunca um Apple ID pessoal. O certificado vence a cada **365 dias** e precisa ser renovado com o **mesmo** Apple ID.
3. **Managed Google Play (Android Enterprise):**
   - Caminho: `Intune admin center` > `Devices` > `Enrollment` > `Android` > `Managed Google Play`.
   - Vincular uma conta Google corporativa para habilitar o **Perfil de Trabalho (Work Profile)** nos aparelhos Android pessoais.

### 4.4. Grupos de Segurança (Inclusão On-Premises + Kill-Switch Cloud-Only)
1. **Grupo de Inclusão (`GRP-Intune-BYOD-Mobile`):**
   - Criado no **AD On-Premises** em OU sincronizada pelo Entra Connect.
   - **Regras:** Sem grupos aninhados (*nested groups*) para evitar falhas de avaliação no Intune/licenciamento. Após alterações no AD, force o delta com `Start-ADSyncSyncCycle -PolicyType Delta` (ou aguarde o ciclo padrão de ~30 min).
2. **Grupo Kill-Switch de Exclusão (`GRP-CA-BYOD-Excluir`):**
   - Criado **diretamente no Microsoft Entra ID (Cloud-Only)** como *Security Group* (`Assigned`).
   - **Por que isso é crítico:** Como `GRP-Intune-BYOD-Mobile` vem do AD On-Premises (somente leitura na nuvem), em um incidente com queda do AD ou do Entra Connect você não conseguiria remover um usuário rapidamente. Adicionando o usuário em `GRP-CA-BYOD-Excluir`, o bloqueio da CA cessa em minutos sem depender do ambiente local.
