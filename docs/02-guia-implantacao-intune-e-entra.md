# 02 — Guia de Implantação (Microsoft Intune & Entra ID)

> [!IMPORTANT]
> Antes de iniciar as configurações abaixo, realize o **snapshot inicial (`pre-piloto`)** conforme descrito em [05-versionamento-github-e-backup-politicas.md](05-versionamento-github-e-backup-politicas.md) e inventarie os modelos e versões de sistema operacional dos **15 celulares reais** do grupo.

---

## Fase 1 — Escopo MDM e Restrições de Registro (Enrollment Restrictions)

Garanta que **apenas os 15 usuários** consigam registrar celulares pessoais no Intune e que nenhum computador pessoal ou corporativo entre por engano.

1. **Validar Escopo MDM:**
   - Em `Microsoft Entra admin center` > `Mobility (MDM and MAM)` > `Microsoft Intune`:
     - **MDM user scope:** `Some` -> `GRP-Intune-BYOD-Mobile`
     - **MAM user scope:** `None` *(a proteção MAM será controlada via App Protection Policies + Conditional Access)*
   - Confirme no AD On-Premises que não existe GPO habilitando *Automatic MDM Enrollment* nos computadores.
2. **Fechar a Restrição Padrão (`All users`):**
   - Acesse `Intune admin center` > `Devices` > `Enrollment` > `Device platform restrictions`.
   - Na política padrão (**All users**), defina **Personally owned = Block** para **todas as plataformas** (iOS/iPadOS, Android Enterprise, Android Device Administrator, Windows e macOS).
   - *Motivo:* Impede que qualquer um dos outros ~165 colaboradores registre dispositivos pessoais.
3. **Criar Restrição Dedicada para o Grupo (Prioridade 1):**
   - Crie uma nova restrição para cada plataforma (ou configure as restrições atribuídas ao grupo `GRP-Intune-BYOD-Mobile` com prioridade superior à padrão):
     - **iOS/iPadOS:** Platform `Allow` | Personally owned `Allow`
     - **Android Enterprise (Work Profile):** Platform `Allow` | Personally owned `Allow`
     - **Android device administrator (Legado):** Platform `Block`
     - **Windows (MDM):** Personally owned `Block`
     - **macOS:** Personally owned `Block`
4. **Device Limit Restrictions:**
   - Em `Devices` > `Enrollment` > `Device limit restrictions`, crie uma restrição atribuída a `GRP-Intune-BYOD-Mobile` com prioridade 1 limitando para **2 dispositivos** por usuário *(permite troca eventual de aparelho sem travar o suporte antes do `Retire` do antigo; use `1` apenas se a política exigir vínculo estrito de aparelho único)*.

---

## Fase 2 — Disponibilizar Aplicativos no Portal da Empresa

Os aplicativos precisam estar publicados no Intune para aparecerem no catálogo do **Portal da Empresa**.

> [!NOTE]
> **Tipo de Enrollment no iOS:** Este guia utiliza **Device Enrollment** via Portal da Empresa (perfil MDM em *Ajustes*), que é o modelo mais direto para 15 usuários e não exige Apple Business Manager + VPP para apps gratuitos da App Store. Caso a empresa deseje separação criptográfica mais rígida no iOS futuramente, avalie **Account-driven User Enrollment** (requer ABM, Managed Apple IDs federados e licenças VPP). **Nunca** utilize ADE ou modo Supervisionado em celulares pessoais.

### 2.1. Lista Obrigatória de Aplicativos (iOS e Android)
- **Microsoft Outlook** (E-mail e Calendário)
- **Microsoft Teams** (Chat e Reuniões)
- **Microsoft OneDrive** (Arquivos)
- **Microsoft 365 (Office)** *(ou **Word**, **Excel** e **PowerPoint** individuais)*
- **Microsoft Authenticator** *(obrigatório tanto no iOS quanto no Android como broker de identidade/MFA)*
- **Microsoft Edge** *(recomendado para links internos/SharePoint abertos no celular)*

### 2.2. Como Adicionar e Atribuir

#### Para iOS/iPadOS (`Apps` > `iOS/iPadOS` > `Add`)
1. Selecione **iOS store app** (ou VPP caso utilize Apple Business Manager).
2. Adicione todos os aplicativos da lista 2.1.
3. Em **Assignments**, atribua ao grupo `GRP-Intune-BYOD-Mobile` como **Available for enrolled devices** *(aparecem no Portal da Empresa para instalação sob demanda)* ou **Required** *(instalação automática após matrícula)*.

#### Para Android (`Apps` > `Android` > `Add`)
1. Selecione **Managed Google Play app**.
2. Aprove e sincronize todos os aplicativos da lista 2.1 (incluindo **Microsoft Authenticator**, **Word/Excel/PowerPoint** ou **Microsoft 365**).
3. Em **Assignments**, atribua ao grupo `GRP-Intune-BYOD-Mobile` como **Available for enrolled devices** ou **Required** *(instala dentro da pasta isolada de Trabalho)*.

---

## Fase 3 — App Protection Policies (MAM)

Caminho: `Apps` > `Protection` (ou `App protection policies`) > `Create policy`.

Crie **duas políticas** (**iOS/iPadOS** e **Android**) atribuídas ao grupo `GRP-Intune-BYOD-Mobile`:

- **Name:** `APP-BYOD-M365-iOS` / `APP-BYOD-M365-Android`
- **Target to apps on all device types:** `Yes`
  - *Validação Android:* Com essa opção em `Yes` combinada ao Acesso Condicional exigindo `Device compliant`, caso o usuário tente logar com a conta corporativa no Outlook/Teams do **lado pessoal** do Android, o acesso será bloqueado porque apenas o Perfil de Trabalho é avaliado como conforme. Teste esse cenário no piloto.
- **Apps:** Outlook, Teams, OneDrive, Word, Excel, PowerPoint, Microsoft 365, Edge.
- **Data protection:**
  - Backup org data to iTunes/iCloud/Google backup: **Block**
  - Send org data to other apps: **Policy managed apps**
  - Save copies of org data: **Block** *(permitir apenas OneDrive/SharePoint corporativos)*
  - Restrict cut, copy, and paste between other apps: **Policy managed apps with paste in** (ou **Policy managed apps**)
  - Encrypt org data: **Require**
  - Allow printing org data: **Block** *(opcional)*
- **Access requirements:**
  - PIN for access: **Require** (6 dígitos; bloquear sequências simples)
  - Biometrics (Face ID / Touch ID / Digital) instead of PIN: **Allow**
  - Work or school account credentials for access: **Require** (recheck 720 min)
- **Conditional launch:**
  - Jailbroken/rooted devices: **Block access**
  - Offline grace period (Block access): **720 minutes** / Wipe data: **90 days**

---

## Fase 4 — Políticas de Conformidade (Compliance Policies)

Caminho: `Devices` > `Compliance` > `Create policy`.

### 4.1. Política iOS/iPadOS (`COMP-BYOD-iOS`)
- **Platform:** `iOS/iPadOS`
- **Device Health:** Jailbroken devices = **Block**
- **Device Properties:** Minimum OS version = **definir conforme inventário real dos 15 aparelhos e versões suportadas pela Apple**
- **System Security:**
  - Require a password to unlock mobile devices: **Require**
  - Minimum password length: `6`
- **Actions for noncompliance:**
  - Mark device noncompliant: **1 day** durante a primeira semana de rollout *(reduzir para `Immediately` após estabilização)*
- **Assignments:** `GRP-Intune-BYOD-Mobile`

### 4.2. Política Android (`COMP-BYOD-Android-WorkProfile`)
- **Platform:** `Android Enterprise` (`Personally-owned work profile`)
- **Device Health:**
  - Rooted devices: **Block**
  - **Google Play Integrity:** **Basic integrity** *(ou **Basic and device integrity**; substitui o antigo SafetyNet, descontinuado pelo Google)*
- **Device Properties:** Minimum OS version = **definir conforme inventário real dos 15 aparelhos e versões com suporte de segurança ativo**
- **System Security:**
  - Require a password to unlock mobile devices: **Require**
  - Minimum password length: `6`
  - Encryption of data storage on device: **Require**
- **Actions for noncompliance:**
  - Mark device noncompliant: **1 day** durante a primeira semana de rollout *(reduzir para `Immediately` após estabilização)*
- **Assignments:** `GRP-Intune-BYOD-Mobile`

---

## Fase 5 — Acesso Condicional (3 Políticas em `Report-only`)

> [!CAUTION]
> **Regra de Ouro:** Nunca aplique estas políticas em `All users`. Todas devem atingir **apenas** `GRP-Intune-BYOD-Mobile`, excluir **Break-Glass Accounts** + **`GRP-CA-BYOD-Excluir`**, e iniciar obrigatoriamente em **`Report-only`**.

Acesse **Microsoft Entra admin center** > **Protection** > **Conditional Access** > **Create new policy**:

### Política 1 (Principal): `CA-BYOD-Mobile-Exigir-Intune-e-AppProtegido`
- **Users:**
  - **Include:** `GRP-Intune-BYOD-Mobile`
  - **Exclude:** Contas Break-Glass + **`GRP-CA-BYOD-Excluir`**
- **Target resources (Cloud apps):** `Office 365`
- **Conditions:**
  - **Device platforms:** `Yes` > Include **APENAS `Android` e `iOS`**
  - **Client apps:** `Yes` > Marcar `Browser` e `Mobile apps and desktop clients`
- **Access controls > Grant:**
  - **Grant access** + Marcar **ambos**:
    - `[x]` **Require device to be marked as compliant**
    - `[x]` **Require app protection policy**
  - *For multiple controls:* **Require all the selected controls**
- **Enable policy:** **`Report-only`**

### Política 2 (Autenticação Legada): `CA-BYOD-Mobile-Bloquear-Legacy-Auth`
*Fecha brecha de protocolos antigos (IMAP/POP/SMTP/Exchange ActiveSync) que não são cobertos pela Política 1.*
- **Users:** Include `GRP-Intune-BYOD-Mobile` | Exclude: Break-Glass + `GRP-CA-BYOD-Excluir`
- **Target resources (Cloud apps):** `Office 365`
- **Conditions > Client apps:** `Yes` > Marcar **APENAS `Exchange ActiveSync clients` e `Other clients`**
- **Access controls > Grant:** **Block access**
- **Enable policy:** **`Report-only`**

### Política 3 (Anti-Bypass de Plataforma): `CA-BYOD-Mobile-Bloquear-Plataformas-Nao-Mapeadas`
*Impede que um usuário troque o User-Agent do navegador móvel para Linux/outro SO para driblar o filtro `iOS/Android`.*
- **Pré-requisito:** Confirme antes que **nenhum dos 15 usuários utiliza Linux ou ChromeOS** para trabalhar.
- **Users:** Include `GRP-Intune-BYOD-Mobile` | Exclude: Break-Glass + `GRP-CA-BYOD-Excluir`
- **Target resources (Cloud apps):** `Office 365`
- **Conditions > Device platforms:** `Yes` > Include **`Any device`** | Exclude **`Android`, `iOS`, `Windows`, `macOS`**
- **Access controls > Grant:** **Block access**
- **Enable policy:** **`Report-only`** *(monitorar rigorosamente nos logs antes de ligar para descartar falsos positivos com plataforma `Unknown`)*

---

## Fase 6 — Piloto de 48h em `Report-only` e Virada para Produção

1. Selecione **2 ou 3 usuários dentre os 15** (cobrindo pelo menos 1 iOS e 1 Android) e execute o guia de onboarding [03-guia-usuario-final-byod.md](03-guia-usuario-final-byod.md).
2. **Aviso aos usuários piloto:** Durante a fase `Report-only` e validação de conformidade, alguns navegadores móveis podem exibir um **prompt de seleção de certificado** devido à condição *Require compliant device* — oriente os usuários a ignorar/cancelar caso ocorra no navegador pessoal e usar os apps oficiais.
3. Acompanhe por **48 horas** no **Entra admin center** > **Monitoring & health** > **Sign-in logs** (aba **Report-only**) e valide **na prática** (não presuma):
   - Acesso via Windows/macOS dos 15 usuários = `Not applied` (sem impacto).
   - Acesso dos outros ~165 colaboradores = `Not applied` (sem impacto).
   - Tentativa de login no **Apple Mail** / **Gmail** / **Safari** / **Chrome pessoal** = `Failure (Blocked)` nos logs de `Report-only`.
   - Tentativa de login no **lado pessoal do Android** = `Failure (Blocked)`.
   - Login via **Outlook / Teams / OneDrive / M365** após matrícula no **Portal da Empresa** = `Success`.
   - Política 3 sem falsos positivos em fluxos legítimos.
4. Após 100% validado, mude as políticas de `Report-only` para **`On`**, gere o snapshot `producao-on` e crie a tag `v1.3.0-producao` conforme [05-versionamento-github-e-backup-politicas.md](05-versionamento-github-e-backup-politicas.md).
