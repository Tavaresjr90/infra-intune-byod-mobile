# 02 — Guia de Implantação (Microsoft Intune & Entra ID)

> [!IMPORTANT]
> Este guia segue o **fluxo 100% manual via portal** (em português) e não exige conexão de scripts ao tenant. Antes de editar qualquer configuração pré-existente, anote/salve o estado original conforme [01-arquitetura-e-prerequisitos.md](01-arquitetura-e-prerequisitos.md).

---

## Fase 1 — Escopo MDM e Restrições de Registro

1. **Configurar Escopo MDM (`entra.microsoft.com` > `Mobilidade (MDM e WIP)` > `Microsoft Intune`):**
   - **Escopo do usuário do MDM:** alterar de `Nenhum` para **`Algum`** -> selecionar apenas `GRP-Intune-BYOD-Mobile`.
   - **Desabilitar o registro de MDM ao adicionar uma conta corporativa ou de estudante no Windows:** marcar **`Sim`**.
   - **Escopo do WIP:** manter **`Nenhum`**.
2. **Fechar a Restrição Padrão (`Todos os Usuários`):**
   - Em `intune.microsoft.com` > **Dispositivos** > **Registro** > **Restrições da plataforma do dispositivo** *(acesse pela aba Windows/Android caso o certificado Apple ainda não esteja instalado)*.
   - Em cada aba (`Windows`, `Android`, `macOS`, `iOS`), abra **`Todos os Usuários` (Padrão)** e defina **Propriedade pessoal = `Bloquear`**.
3. **Criar Restrições Dedicadas para o Grupo (Prioridade 1):**
   - Crie uma restrição em cada plataforma atribuída a `GRP-Intune-BYOD-Mobile`:
     - **Android:** Android Enterprise (perfil de trabalho) = **`Permitir`** (pessoal `Permitir`); Administrador de dispositivos Android (legado) = **`Bloquear`**.
     - **iOS:** Plataforma = **`Permitir`** (pessoal `Permitir`).
     - **Windows e macOS:** Propriedade pessoal = **`Bloquear`**.
4. **Restrições de Limite de Dispositivos:**
   - Em **Dispositivos** > **Registro** > **Restrições de limite de dispositivos**, crie regra para `GRP-Intune-BYOD-Mobile` (Prioridade 1) limitando a **2 dispositivos** por usuário *(ou `1` se a política exigir vínculo único estrito)*.

---

## Fase 2 — Disponibilizar Aplicativos no Portal da Empresa

> [!CAUTION]
> **Regra obrigatória no Android (Perfil de Trabalho):** Todos os aplicativos Android precisam ser adicionados como **`Aplicativo da Google Play gerenciada`** (*Managed Google Play app*). Apps cadastrados com outros tipos (`Aplicativo da loja do Android` ou `Aplicativo do sistema`) **não serão exibidos/instalados** corretamente no Perfil de Trabalho BYOD.

### 2.1. Lista de Aplicativos (Android e iOS)
- **Microsoft Outlook** (E-mail e Calendário)
- **Microsoft Teams** *(atribuir como **Disponível**, pois nem todos os usuários possuem licença/uso de Teams)*
- **Microsoft OneDrive** (Arquivos)
- **Microsoft 365 (Office)** *(ou **Word**, **Excel** e **PowerPoint** individuais)*
- **Microsoft Authenticator** *(obrigatório tanto no Android quanto no iOS)*
- **Microsoft Edge** *(recomendado para links internos/SharePoint abertos no celular)*

### 2.2. Como Adicionar e Atribuir
- **Android (`Aplicativos` > `Android` > `+ Criar`):** Escolha **`Aplicativo da Google Play gerenciada`**, aprove os apps acima, sincronize e abra cada um em **Propriedades > Atribuições**.
- **iOS (`Aplicativos` > `iOS/iPadOS` > `+ Criar`):** Escolha **`Aplicativo da iOS Store`** (ou VPP se usar ABM), adicione os apps e abra **Propriedades > Atribuições**.
- **Atribuições:** Adicione `GRP-Intune-BYOD-Mobile` em **Disponível para dispositivos registrados** *(aparece no Portal da Empresa / Play Store da aba Trabalho para o usuário instalar)* ou **Obrigatório** *(instala automaticamente na aba Trabalho/iOS para apps universais como Outlook e Authenticator)*.

> [!NOTE]
> **iOS BYOD:** Este guia usa **Device Enrollment via Portal da Empresa** (perfil MDM em *Ajustes*), ideal para 15 usuários sem exigir Apple Business Manager/VPP. Caso futuramente exijam separação criptográfica nativa da Apple, avalie *Account-driven User Enrollment*. **Nunca** use ADE/Supervisionado em celulares pessoais.

---

## Fase 3 — Políticas de Proteção de Aplicativo (MAM)

Caminho: `Aplicativos` > `Proteção` > `+ Criar política`.

Crie duas políticas (`APP-BYOD-M365-Android` e `APP-BYOD-M365-iOS`) atribuídas a `GRP-Intune-BYOD-Mobile`:
- **Destino em todos os tipos de dispositivo:** **`Sim`** *(combinado à CA exigindo dispositivo em conformidade, bloqueia login corporativo no lado pessoal do Android)*.
- **Aplicativos:** Outlook, Teams, OneDrive, Word, Excel, PowerPoint, Microsoft 365, Edge.
- **Proteção de dados:**
  - Backup em nuvem pessoal (Google/iCloud): **Bloquear**
  - Enviar dados da organização para outros aplicativos: **Aplicativos gerenciados por política**
  - Salvar cópias de dados da organização: **Bloquear** *(permitir apenas OneDrive/SharePoint corporativos)*
  - Recortar, copiar e colar entre outros apps: **Aplicativos gerenciados por política**
  - Criptografar dados da organização: **Exigir**
- **Requisitos de acesso:**
  - PIN de acesso: **Exigir** (6 dígitos; bloquear sequências simples)
  - Biometria em vez de PIN: **Permitir**
  - Credenciais corporativas para acesso: **Exigir** (revalidação 720 min)
- **Inicialização condicional:**
  - Dispositivos com root/jailbreak: **Bloquear acesso**
  - Período de carência offline: **720 min** (bloquear) / **90 dias** (limpar dados corporativos)

---

## Fase 4 — Políticas de Conformidade (Compliance)

Caminho: `Dispositivos` > `Conformidade` > `Políticas` > `+ Criar política`.

### 4.1. Android (`COMP-BYOD-Android-WorkProfile`)
- **Plataforma:** **`Android Enterprise`**
- **Tipo de perfil:** **`Perfil de trabalho de propriedade pessoal`** *(obrigatório para evitar o erro `65001`)*
- **Integridade do dispositivo:**
  - Dispositivos com raiz: **`Bloquear`**
  - O Google Play Services está configurado: **`Exigir`**
  - Provedor de segurança atualizado: **`Exigir`**
  - **Veredito de Integridade de Reprodução** *(Google Play Integrity)*: **`Integridade básica`**
- **Propriedades do dispositivo:** Versão mínima do SO conforme inventário real dos 15 aparelhos.
- **Segurança do sistema:** Exigir senha = **`Exigir`** (mín. **`6`**, **`Pelo menos numérica`**); Criptografia = **`Exigir`**.
- **Ações para não compatibilidade:** Marcar não compatível em **`1` dia** na semana 1 (depois mudar para **`0`**).
- **Atribuições:** `GRP-Intune-BYOD-Mobile`.

### 4.2. iOS/iPadOS (`COMP-BYOD-iOS`)
- **Plataforma:** **`iOS/iPadOS`**
- **Integridade do dispositivo:** Dispositivos com Jailbreak = **`Bloquear`**.
- **Propriedades do dispositivo:** Versão mínima do SO conforme inventário real dos iPhones.
- **Segurança do sistema:** Exigir senha = **`Exigir`** (mín. **`6`**).
- **Ações para não compatibilidade:** **`1` dia** na semana 1 (depois **`0`**).
- **Atribuições:** `GRP-Intune-BYOD-Mobile`.

---

## Fase 5 — Acesso Condicional (3 Políticas em `Somente relatório`)

> [!CAUTION]
> **Nunca** aplique em `Todos os usuários`. Todas as políticas abaixo devem incluir apenas `GRP-Intune-BYOD-Mobile`, excluir **Break-Glass Accounts** + **`GRP-CA-BYOD-Excluir`**, e iniciar em **`Somente relatório`**.

Acesse `entra.microsoft.com` > **Acesso Condicional** > **+ Nova política**:

1. **`CA-BYOD-Mobile-Exigir-Intune-e-AppProtegido`** *(Principal)*
   - **Usuários:** Incluir `GRP-Intune-BYOD-Mobile` | Excluir: Break-Glass + `GRP-CA-BYOD-Excluir`
   - **Recursos de destino:** `Office 365`
   - **Condições:** Plataformas = **Apenas `Android` e `iOS`**; Aplicativos cliente = **`Navegador`** e **`Aplicativos móveis e clientes de área de trabalho`**
   - **Conceder:** Conceder acesso exigindo **TODOS os controles selecionados**:
     - `[x]` **Exigir que o dispositivo seja marcado como compatível**
     - `[x]` **Exigir política de proteção de aplicativo**
   - **Habilitar política:** `Somente relatório`

2. **`CA-BYOD-Mobile-Bloquear-Legacy-Auth`** *(Protocolos legados)*
   - **Usuários:** Incluir `GRP-Intune-BYOD-Mobile` | Excluir: Break-Glass + `GRP-CA-BYOD-Excluir`
   - **Recursos de destino:** `Office 365`
   - **Condições > Aplicativos cliente:** **`Clientes do Exchange ActiveSync`** e **`Outros clientes`**
   - **Conceder:** **Bloquear acesso**
   - **Habilitar política:** `Somente relatório`

3. **`CA-BYOD-Mobile-Bloquear-Plataformas-Nao-Mapeadas`** *(Anti-bypass de User-Agent)*
   - **Pré-requisito:** Confirmar que nenhum dos 15 usuários utiliza Linux ou ChromeOS.
   - **Usuários:** Incluir `GRP-Intune-BYOD-Mobile` | Excluir: Break-Glass + `GRP-CA-BYOD-Excluir`
   - **Recursos de destino:** `Office 365`
   - **Condições > Plataformas:** Incluir **`Qualquer dispositivo`** | Excluir **`Android`, `iOS`, `Windows`, `macOS`**
   - **Conceder:** **Bloquear acesso**
   - **Habilitar política:** `Somente relatório`

---

## Fase 6 — Piloto de 48h e Virada para Produção (`Ativado`)

1. Valide com **2 ou 3 usuários dentre os 15** (cobrindo Android e iOS) por **48 horas** em `Somente relatório`.
2. Verifique nos **Logs de entrada** do Entra ID (aba **Somente relatório**):
   - PCs Windows/macOS e demais ~165 usuários = `Não aplicado`.
   - Apple Mail, Gmail, Safari/Chrome pessoal e lado pessoal do Android = `Falha (Bloqueado)`.
   - Outlook, Teams, OneDrive e M365 após matrícula no Portal da Empresa = `Êxito`.
3. Confirmado 100%, mude as políticas para **`Ativado`** e registre o marco no GitHub conforme [05-versionamento-github-e-backup-politicas.md](05-versionamento-github-e-backup-politicas.md).
