# 06 — Troubleshooting Validado no Piloto (Runbook)

Este documento reúne erros reais observados durante a fase piloto BYOD (Android Work Profile) e suas respectivas soluções definitivas.

---

## 1. Erro `65001 (Não aplicável)` em `Default Device Compliance Policy`

- **Sintoma:** O dispositivo Android pessoal aparece registrado como `Android (perfil de trabalho de propriedade pessoal)`, porém em **Conformidade do dispositivo > Default Device Compliance Policy** exibe:
  - `Tem uma política de conformidade atribuída` -> **`Erro` | `65001 (Não aplicável)`**.
- **Causa Raiz:** Não existe nenhuma política de conformidade criada especificamente para a plataforma **`Android Enterprise`** e tipo de perfil **`Perfil de trabalho de propriedade pessoal`** atribuída ao grupo do usuário registrado (ex.: política criada para *Administrador de dispositivos* ou *Totalmente gerenciado*, ou usuário de teste fora do grupo).
- **Solução:**
  1. Acesse `Intune > Dispositivos > Conformidade > Políticas > + Criar política`.
  2. Selecione **Plataforma = `Android Enterprise`** e **Tipo de perfil = `Perfil de trabalho de propriedade pessoal`**.
  3. Configure integridade (`Dispositivos com raiz = Bloquear`, `Google Play Services = Exigir`, `Provedor de segurança atualizado = Exigir`, `Veredito de Integridade de Reprodução = Integridade básica`) e senha/criptografia.
  4. Em **Atribuições**, selecione o grupo onde está o usuário de teste.
  5. Abra o dispositivo no Intune e clique em **Sincronizar** (aguarde 5–10 minutos).

---

## 2. Aplicativos Corporativos Não Aparecem no Celular Android (Work Profile)

- **Sintoma:** O celular conclui o registro no Portal da Empresa e cria o Perfil de Trabalho, mas os aplicativos (Outlook, Teams, Word, PowerPoint, OneDrive, Authenticator) não aparecem no aparelho.
- **Causa Raiz:**
  1. Os apps adicionados via **`Aplicativo da Google Play gerenciada`** estavam com **`Atribuído = Não`**; e/ou
  2. Os demais apps foram cadastrados com tipo incompatível com instalação no Work Profile (ex.: *Aplicativo da loja do Android* / *Aplicativo interno* em vez de **Google Play Gerenciada**).
- **Solução:**
  1. Em `Intune > Aplicativos > Android > + Criar`, adicione **todos** os apps corporativos exclusivamente como **`Aplicativo da Google Play gerenciada`**.
  2. Em **Propriedades > Atribuições** de cada app, atribua ao grupo do usuário em **Obrigatório** (instala automaticamente na aba Trabalho) ou **Disponível para dispositivos registrados** (aparece na Google Play Store da aba Trabalho e no Portal da Empresa).
  3. Remova duplicados criados com tipos incorretos.

---

## 3. Navegador Pessoal do Celular Ainda Abre o E-mail Corporativo

- **Sintoma:** O aparelho já está no Intune, mas o usuário ainda consegue abrir o Webmail/Microsoft 365 pelo navegador comum (Chrome/Samsung Internet/Safari).
- **Causa Raiz:** A política de **Conformidade** do Intune apenas *avalia* o celular — **ela não bloqueia navegadores sozinha**. O bloqueio exige a atuação conjunta da **App Protection Policy (MAM)** + **Acesso Condicional (CA)** em modo **`Ativado`**.
- **Solução / Checklist:**
  1. Confirmar em `Intune > Aplicativos > Proteção` que existem políticas `APP-BYOD-M365-Android` / `iOS` atribuídas ao grupo do usuário.
  2. Confirmar em `Entra ID > Acesso Condicional` que `CA-BYOD-Mobile-Exigir-Intune-e-AppProtegido` está:
     - Em **`Ativado`** (em `Somente relatório` ela apenas registra nos logs sem bloquear);
     - Incluindo o grupo do usuário e **NÃO** excluindo o usuário de teste na aba **Excluir**;
     - Com `Condições > Aplicativos cliente` marcando **`Navegador`** e **`Aplicativos móveis e clientes de área de trabalho`**;
     - Com `Conceder` exigindo **TODOS**: **`Exigir que o dispositivo seja marcado como compatível`** + **`Exigir política de proteção de aplicativo`**.
  3. Confirmar que o usuário de teste possui licença que inclui **Entra ID P1 + Intune Plan 1** (ex.: `Microsoft 365 E3 (no Teams)`).

---

## 4. Opções da Aba `Apple` Aparecem Desabilitadas (Cinza) no Intune

- **Sintoma:** Em `Dispositivos > Registro > Apple`, itens como *Restrições da plataforma*, *Restrições de limite* e *Tipos de registro* ficam desabilitados.
- **Causa Raiz:** O **Certificado de push do MDM da Apple (APNs)** ainda está `Não instalado`.
- **Solução:** Instalar o certificado usando uma Conta Apple corporativa dedicada em `Dispositivos > Registro > Apple > Certificado de push do MDM da Apple`. Enquanto isso, as restrições globais podem ser visualizadas pelas abas **Windows** ou **Android**.
