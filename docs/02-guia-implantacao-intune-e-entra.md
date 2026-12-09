# 02 — Guia de Implantação (Microsoft Intune & Entra ID)

> [!IMPORTANT]
> Antes de iniciar as configurações abaixo, realize o **snapshot inicial** do ambiente conforme descrito em [05-versionamento-github-e-backup-politicas.md](05-versionamento-github-e-backup-politicas.md).

---

## Fase 1 — Restrições de Registro (Enrollment Restrictions)

Garanta que celulares pessoais (BYOD) possam ser registrados no Intune apenas nas modalidades modernas e seguras.

1. Acesse **Microsoft Intune admin center** > **Devices** > **Enrollment** > **Device platform restrictions**.
2. Edite a restrição padrão (*All users*) ou crie uma restrição dedicada atribuída ao grupo `GRP-Intune-BYOD-Mobile` com prioridade maior:
   - **iOS/iPadOS:**
     - Platform: `Allow`
     - Personally owned: `Allow`
   - **Android Enterprise (Work Profile):**
     - Platform: `Allow`
     - Personally owned: `Allow`
   - **Android device administrator (Legado):**
     - Platform: `Block` *(garante que nenhum Android entre no modo legado).*
3. Verifique também **Device limit restrictions** (`Devices` > `Enrollment` > `Device limit restrictions`):
   - Confirme o limite de dispositivos por usuário (padrão recomendado: **5 dispositivos**).

---

## Fase 2 — Disponibilizar Aplicativos no Portal da Empresa

Os aplicativos precisam estar publicados no Intune para aparecerem na loja do **Portal da Empresa**.

### 2.1. Aplicativos Recomendados
- **Microsoft Outlook** (E-mail e Calendário)
- **Microsoft Teams** (Chat e Reuniões)
- **Microsoft OneDrive** (Arquivos)
- **Microsoft Authenticator** *(obrigatório como broker de autenticação e conformidade no iOS)*
- **Microsoft Edge** *(opcional — recomendado caso o usuário precise abrir links internos/SharePoint via navegador móvel protegido)*

### 2.2. Como Adicionar e Atribuir

#### Para iOS/iPadOS (`Apps` > `iOS/iPadOS` > `Add`)
1. Selecione **iOS store app** (ou **iOS volume purchase program app**, caso utilize VPP do Apple Business Manager).
2. Pesquise e adicione cada aplicativo acima.
3. Em **Assignments**:
   - **Available for enrolled devices:** Adicione o grupo `GRP-Intune-BYOD-Mobile` *(o aplicativo fica disponível no catálogo do Portal da Empresa para o usuário instalar sob demanda)*.
   - *(Opcional)* Se desejar instalação automática após o registro no Portal da Empresa, atribua como **Required** em vez de *Available*.

#### Para Android (`Apps` > `Android` > `Add`)
1. Selecione **Managed Google Play app**.
2. Pesquise, aprove e sincronize os mesmos aplicativos no Managed Google Play.
3. Em **Assignments**:
   - Adicione o grupo `GRP-Intune-BYOD-Mobile` em **Available for enrolled devices** (aparecerá na Play Store corporativa do Perfil de Trabalho e no Portal da Empresa) ou **Required** (instala automaticamente dentro da pasta de Trabalho assim que o Perfil de Trabalho é criado).

---

## Fase 3 — App Protection Policies (MAM)

As políticas de proteção de aplicativo isolam os dados corporativos dentro dos apps da Microsoft e bloqueiam vazamentos para apps pessoais.

Caminho: `Apps` > `Protection` (ou `App protection policies`) > `Create policy`.

Crie **duas políticas** (uma para **iOS/iPadOS** e outra para **Android**) com a seguinte linha de base recomendada para BYOD:

- **Name:** `APP-BYOD-M365-iOS` / `APP-BYOD-M365-Android`
- **Target to apps on all device types:** `Yes` (ou filtre para *Unmanaged + Android Enterprise* conforme necessidade)
- **Apps:** Adicione os apps Microsoft (Outlook, Teams, OneDrive, Edge, Word, Excel, PowerPoint).
- **Data protection:**
  - Backup org data to iTunes/iCloud/Google backup: **Block**
  - Send org data to other apps: **Policy managed apps** *(impede compartilhar anexos/links corporativos direto para WhatsApp pessoal)*
  - Save copies of org data: **Block** (permitir apenas OneDrive/SharePoint corporativos)
  - Restrict cut, copy, and paste between other apps: **Policy managed apps with paste in** (ou **Policy managed apps** para bloqueio bidirecional)
  - Encrypt org data: **Require**
  - Allow printing org data: **Block** *(opcional conforme política interna)*
- **Access requirements:**
  - PIN for access: **Require** (6 dígitos; evitar sequências simples)
  - Biometrics (Face ID / Touch ID / Digital) instead of PIN: **Allow**
  - Work or school account credentials for access: **Require** (recheck 720 min)
- **Conditional launch:**
  - Jailbroken/rooted devices: **Block access**
  - Offline grace period (Block access): **720 minutes** / Wipe data: **90 days**
- **Assignments:** Atribua exclusivamente ao grupo `GRP-Intune-BYOD-Mobile`.

---

## Fase 4 — Políticas de Conformidade (Compliance Policies)

Caminho: `Devices` > `Compliance` > `Create policy`.

### 4.1. Política iOS/iPadOS (`COMP-BYOD-iOS`)
- **Platform:** `iOS/iPadOS`
- **Device Health:**
  - Jailbroken devices: **Block**
- **Device Properties:**
  - Minimum OS version: definir conforme política (ex.: `16.0` ou `17.0`)
- **System Security:**
  - Require a password to unlock mobile devices: **Require**
  - Minimum password length: `6`
- **Actions for noncompliance:**
  - Mark device noncompliant: **Immediately** (ou **1 day** de carência na primeira semana de rollout)
- **Assignments:** `GRP-Intune-BYOD-Mobile`

### 4.2. Política Android (`COMP-BYOD-Android-WorkProfile`)
- **Platform:** `Android Enterprise`
- **Profile type:** `Personally-owned work profile`
- **Device Health:**
  - Rooted devices: **Block**
  - Require the device to be at or under the Device Threat Level: *(se integrado ao Defender/MTD)*
  - Google Play Protect / SafetyNet device integrity: **Basic integrity** (ou **Basic and certified devices**)
- **Device Properties:**
  - Minimum OS version: definir conforme política (ex.: `12.0` ou `13.0`)
- **System Security:**
  - Require a password to unlock mobile devices: **Require**
  - Minimum password length: `6`
  - Encryption of data storage on device: **Require**
- **Actions for noncompliance:**
  - Mark device noncompliant: **Immediately**
- **Assignments:** `GRP-Intune-BYOD-Mobile`

---

## Fase 5 — Acesso Condicional (Conditional Access)

> [!CAUTION]
> **Regra de Ouro:** Nunca aplique esta política em `All users`. Ela deve atingir **apenas** `GRP-Intune-BYOD-Mobile` e filtrar **apenas** `iOS` e `Android`, iniciando obrigatoriamente em modo **Report-only**.

Acesse **Microsoft Entra admin center** > **Protection** > **Conditional Access** > **Create new policy**:

1. **Name:** `CA-BYOD-Mobile-Exigir-Intune-e-AppProtegido`
2. **Users:**
   - **Include:** Select users and groups > `GRP-Intune-BYOD-Mobile`
   - **Exclude:** Contas de emergência (**Break-Glass Accounts**)
3. **Target resources (Cloud apps):**
   - **Include:** `Office 365` *(cobre Exchange Online, Teams, SharePoint, OneDrive)*
4. **Conditions:**
   - **Device platforms:** `Yes` > Select device platforms > Marcar **APENAS `Android` e `iOS`**.
   - **Client apps:** `Yes` > Marcar `Browser` e `Mobile apps and desktop clients`.
5. **Access controls > Grant:**
   - Selecionar **Grant access**
   - Marcar:
     - `[x]` **Require device to be marked as compliant**
     - `[x]` **Require app protection policy**
   - Em *For multiple controls*, selecionar: **Require all the selected controls**.
6. **Enable policy:**
   - Etapa 1 (Validação): Deixar em **Report-only** e clicar em **Create**.

---

## Fase 6 — Validação em `Report-only` e Virada para Produção (`On`)

1. Peça a **1 ou 2 usuários piloto** (já dentro do grupo `GRP-Intune-BYOD-Mobile`) que realizem o cadastro no **Portal da Empresa** e acessem o Outlook/Teams.
2. No **Entra admin center**, acesse **Monitoring & health** > **Sign-in logs** (ou **Conditional Access** > **Insights and reporting**):
   - Filtre pelo usuário piloto e verifique a aba **Report-only** nos eventos de login.
   - Confirme que:
     - Logins via **Windows/macOS** aparecem como `Not applied` (devido ao filtro de plataforma).
     - Logins de **outros usuários** fora do grupo aparecem como `Not applied`.
     - Logins do usuário piloto no celular via **App nativo/Browser** simulam `Failure (Blocked)`.
     - Logins do usuário piloto no celular via **Outlook/Teams após registro no Portal da Empresa** simulam `Success`.
3. Após validar 100% dos cenários (recomendado: 24h a 48h de observação), altere a política de `Report-only` para **On**.
4. Gere um novo backup JSON das políticas e crie uma Tag de Release no GitHub (`v1.0.0-piloto` / `v1.1.0-producao`).
