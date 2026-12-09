# 04 — Plano de Rollback (Contingência e Reversão)

Este documento define os procedimentos de reversão rápida caso ocorra bloqueio indevido de usuários, falha de autenticação no Microsoft 365 ou decisão de suspender o piloto BYOD.

---

## Critérios de Acionamento (Gatilhos)

Acione o Rollback imediatamente se ocorrer qualquer um dos cenários abaixo:
- Usuário **fora** do grupo `GRP-Intune-BYOD-Mobile` sofre bloqueio de acesso.
- Acesso via **PC Windows/macOS** é bloqueado pela política mobile.
- Falha generalizada de avaliação de conformidade impedindo trabalho crítico de usuários piloto (ex.: falha no broker Authenticator/Portal da Empresa em lote).
- Solicitação formal de suspensão pela diretoria/gestão.

---

## Níveis de Rollback

### Nível 1 — Rollback Emergencial de Acesso (RTO: 1 a 5 minutos)
*Objetivo: Restaurar imediatamente o acesso ao e-mail e Microsoft 365 sem remover o registro dos aparelhos.*

#### Opção 1A — Rollback para apenas 1 usuário afetado (Cirúrgico)
1. Acesse **Microsoft Entra admin center** > **Groups** > `GRP-Intune-BYOD-Mobile`.
2. Remova o usuário afetado do grupo (se o grupo for sincronizado do AD On-Premises, remova no AD e execute `Start-ADSyncSyncCycle -PolicyType Delta`).
3. O usuário recupera o acesso normal em até **5 a 15 minutos** (após expiração do cache de token; caso urgente, peça para fechar e reabrir o app ou revogar sessões no Entra ID).

#### Opção 1B — Rollback Global da Trava (Toda a política)
1. Acesse **Microsoft Entra admin center** > **Protection** > **Conditional Access** > **Policies**.
2. Abra a política `CA-BYOD-Mobile-Exigir-Intune-e-AppProtegido`.
3. Em **Enable policy**, altere de `On` para **`Report-only`** (preferencial para manter telemetria de investigação) ou **`Off`**.
4. Clique em **Save**.
5. **Efeito:** O bloqueio cessa em até **5 minutos** para todos os usuários do grupo.

> [!TIP]
> Se o portal principal estiver inacessível por qualquer bloqueio acidental de admin, faça login usando uma das **Contas Break-Glass** (que não sofrem impacto das políticas de Conditional Access).

---

### Nível 2 — Rollback de Proteção de Aplicativos e Compliance (RTO: 15 a 30 minutos)
*Objetivo: Remover restrições de PIN, copiar/colar e regras de conformidade sem desinstalar tudo abruptamente.*

1. **App Protection Policies (MAM):**
   - Acesse `Intune admin center` > `Apps` > `Protection`.
   - Abra `APP-BYOD-M365-iOS` e `APP-BYOD-M365-Android`.
   - Em **Assignments**, remova o grupo `GRP-Intune-BYOD-Mobile` e salve.
   - *(Opcional)* Caso precise limpar dados corporativos apenas dos apps em aparelhos desvinculados, utilize `Apps` > `App selective wipe`.
2. **Compliance Policies:**
   - Acesse `Intune admin center` > `Devices` > `Compliance`.
   - Abra `COMP-BYOD-iOS` e `COMP-BYOD-Android-WorkProfile`.
   - Em **Assignments**, remova o grupo `GRP-Intune-BYOD-Mobile` e salve.
3. **Atribuição de Apps:**
   - Caso apps tenham sido colocados como `Required`, remova a atribuição em `Apps` > `iOS` / `Android` para interromper novas instalações forçadas.

---

### Nível 3 — Rollback Completo / Desligamento do Dispositivo BYOD (RTO: 30 a 60 minutos)
*Objetivo: Desvincular os aparelhos pessoais do Intune e retornar o aparelho ao estado original do colaborador.*

> [!CAUTION]
> **ATENÇÃO CRÍTICA EM BYOD — NUNCA USE `WIPE` EM CELULAR PESSOAL!**
> - **`Wipe` (Apagar):** Restaura o aparelho às configurações de fábrica, **apagando fotos, contatos e dados pessoais do colaborador**. Nunca execute `Wipe` em dispositivo marcado como `Personal`!
> - **`Retire` (Desativar/Remover da empresa):** Remove **apenas** o perfil MDM/Work Profile, apps gerenciados e dados corporativos, **preservando 100% dos dados pessoais**.

#### Procedimento Seguro de Desligamento (`Retire`):
1. Confirme antes que o **Nível 1** (Conditional Access em `Off`) já foi executado, para que o usuário não seja bloqueado novamente ao perder o perfil MDM.
2. No **Intune admin center**, acesse **Devices** > **All devices**.
3. Filtre pelos dispositivos dos usuários do grupo (verifique sempre se a coluna **Ownership** está como `Personal`).
4. Selecione o dispositivo e clique em **Retire** (confirmando a ação).
5. **No aparelho do usuário:**
   - **Android:** A aba/pasta **Trabalho** e os apps com cadeado serão removidos automaticamente. O usuário pode desinstalar o app *Portal da Empresa*.
   - **iOS:** O perfil de gerenciamento (`Ajustes` > `Geral` > `VPN e Gerenciamento de Dispositivo`) e os apps instalados pelo Portal da Empresa serão removidos. O usuário pode desinstalar o *Portal da Empresa*.

---

## Restauração de Estado Anterior via GitHub (Configuração)

Caso alguma política existente no tenant tenha sido alterada por engano durante a implantação:
1. Consulte o histórico de commits/tags no repositório GitHub (ex.: `v1.0.0-baseline`) conforme descrito em [05-versionamento-github-e-backup-politicas.md](05-versionamento-github-e-backup-politicas.md).
2. Abra o arquivo JSON da política na versão anterior (`backups/<data-baseline>/...`).
3. Reaplique os parâmetros exatos no portal do Intune/Entra ID (ou via Microsoft Graph API) e registre a ação com uma branch/commit de rollback (`rollback/<motivo>`).

---

## Checklist de Validação Pós-Rollback

- [ ] Política `CA-BYOD-Mobile-Exigir-Intune-e-AppProtegido` está em `Off` ou `Report-only` (ou usuário removido do grupo).
- [ ] Teste de login realizado pelo usuário afetado no app nativo/browser do celular com sucesso (`Sign-in logs` = `Success`).
- [ ] Teste de login no PC Windows/macOS validado.
- [ ] Nenhum dispositivo pessoal sofreu `Wipe` (apenas `Retire`, se Nível 3 acionado).
- [ ] Incidente documentado no repositório (tag/PR de rollback e post-mortem).
