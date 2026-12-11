# 04 — Plano de Rollback (Contingência e Reversão)

Este documento define os procedimentos de reversão rápida caso ocorra bloqueio indevido de usuários, falha do broker de autenticação (Authenticator/Portal da Empresa) ou decisão de suspender a implantação BYOD.

---

## Critérios de Acionamento (Gatilhos)

Acione o Rollback imediatamente se ocorrer qualquer um dos cenários abaixo:
- Qualquer um dos ~165 usuários **fora** do grupo `GRP-Intune-BYOD-Mobile` sofre bloqueio de acesso.
- Acesso via **PC Windows/macOS** é bloqueado pela política mobile.
- Falha generalizada de avaliação de conformidade ou queda em massa do broker (**Microsoft Authenticator / Portal da Empresa**) impedindo trabalho crítico dos usuários do grupo.
- Falso positivo em fluxos legítimos causado pela política anti-bypass de plataformas.
- Solicitação formal de suspensão pela diretoria/gestão.

---

## Níveis de Rollback

### Nível 1 — Rollback Emergencial de Acesso (RTO: 1 a 5 minutos)
*Objetivo: Restaurar imediatamente o acesso ao e-mail e Microsoft 365 sem remover o registro dos aparelhos.*

#### Opção 1A — Rollback Cirúrgico para 1 ou poucos usuários (Kill-Switch Cloud-Only)
*Como o grupo `GRP-Intune-BYOD-Mobile` é sincronizado do AD On-Premises, não dependa do servidor local ou do ciclo de sync do Entra Connect em uma emergência:*
1. Acesse **Microsoft Entra admin center** > **Groups** > **`GRP-CA-BYOD-Excluir`** *(grupo Cloud-Only)*.
2. Adicione o(s) usuário(s) afetado(s) diretamente nesse grupo de exclusão.
3. O usuário recupera o acesso normal em até **5 minutos** *(sem esperar o AD Sync; se necessário, peça para fechar e reabrir o aplicativo)*.
4. **Higiene posterior:** Com o ambiente estável, remova também o usuário do grupo `GRP-Intune-BYOD-Mobile` no AD On-Premises caso ele saia definitivamente do projeto.

#### Opção 1B — Rollback Global das Travas (Toda a política)
1. Acesse **Microsoft Entra admin center** > **Protection** > **Conditional Access** > **Policies**.
2. Abra as políticas do projeto:
   - `CA-BYOD-Mobile-Exigir-Intune-e-AppProtegido`
   - `CA-BYOD-Mobile-Bloquear-Legacy-Auth`
   - `CA-BYOD-Mobile-Bloquear-Plataformas-Nao-Mapeadas`
3. Em **Enable policy**, altere de `On` para **`Report-only`** *(preferencial para manter telemetria nos logs)* ou **`Off`**.
4. Clique em **Save**.
5. **Efeito:** Todos os bloqueios cessam em até **5 minutos** para todos os usuários do grupo.

> [!TIP]
> Se o portal principal estiver inacessível por qualquer bloqueio acidental de administrador, faça login usando uma das **Contas Break-Glass** (excluídas de todas as políticas de Conditional Access).

---

### Nível 2 — Rollback de Proteção de Aplicativos e Compliance (RTO: 15 a 30 minutos)
*Objetivo: Remover restrições de PIN, copiar/colar e regras de conformidade sem desvincular o aparelho ainda.*

> [!CAUTION]
> **PRÉ-REQUISITO OBRIGATÓRIO (PASSO 0):** Antes de executar qualquer remoção abaixo, confirme que o **Nível 1B** (políticas de Acesso Condicional em **`Off` ou `Report-only`**) já foi concluído e salvo! Se você remover as atribuições de **App Protection (APP)** ou **Compliance** enquanto a CA principal ainda estiver em `On`, todos os usuários do grupo serão bloqueados imediatamente.

1. **Validar Passo 0:** Confirmar que `CA-BYOD-Mobile-Exigir-Intune-e-AppProtegido` está em `Off` ou `Report-only`.
2. **App Protection Policies (MAM):**
   - Acesse `Intune admin center` > `Apps` > `Protection`.
   - Abra `APP-BYOD-M365-iOS` e `APP-BYOD-M365-Android`.
   - Em **Assignments**, remova o grupo `GRP-Intune-BYOD-Mobile` e salve.
3. **Compliance Policies:**
   - Acesse `Intune admin center` > `Devices` > `Compliance`.
   - Abra `COMP-BYOD-iOS` e `COMP-BYOD-Android-WorkProfile`.
   - Em **Assignments**, remova o grupo `GRP-Intune-BYOD-Mobile` e salve.
4. **Atribuição de Apps e Enrollment Restrictions:**
   - Em `Apps` > `iOS/iPadOS` e `Android`, remova atribuições `Required` (se houver) para interromper instalações automáticas.
   - Em `Devices` > `Enrollment` > `Device platform restrictions`, desabilite/remova a regra dedicada do grupo caso deseje impedir novos cadastros BYOD.

---

### Nível 3 — Rollback Completo / Desligamento do Dispositivo BYOD (RTO: 30 a 60 minutos)
*Objetivo: Desvincular os aparelhos pessoais do Intune e retornar o aparelho ao estado original do colaborador.*

> [!CAUTION]
> **ATENÇÃO CRÍTICA EM BYOD — NUNCA USE `WIPE` EM CELULAR PESSOAL!**
> - **`Wipe` (Apagar):** Restaura o aparelho às configurações de fábrica, **apagando fotos, contatos e dados pessoais do colaborador**. Nunca execute `Wipe` em dispositivo marcado como `Personal`!
> - **`Retire` (Desativar/Remover da empresa):** Remove **apenas** o perfil MDM/Work Profile, apps gerenciados e dados corporativos, **preservando 100% dos dados pessoais**.

#### Procedimento Seguro de Desligamento (`Retire` + Limpeza Residual):
1. Confirme antes que os **Níveis 1B e 2** já foram executados para não gerar bloqueios durante o desligamento.
2. No **Intune admin center**, acesse **Devices** > **All devices**.
3. Filtre pelos dispositivos dos usuários do grupo e **confirme visualmente que a coluna `Ownership` está como `Personal`**.
4. Selecione o dispositivo e clique em **`Retire`** (confirmando a ação).
5. **Verificação de resíduos em apps (MAM):** Caso algum app gerenciado permaneça com cache/dados corporativos após o `Retire`, utilize `Apps` > `App selective wipe` direcionado ao usuário/dispositivo.
6. **Limpeza no Entra ID:** Verifique em `Entra admin center` > `Devices` > `All devices` se restou algum objeto de registro órfão do aparelho antigo e remova-o apenas se necessário após confirmar o `Retire`.
7. **No aparelho do usuário:**
   - **Android:** A aba/pasta **Trabalho** e os apps com cadeado serão removidos automaticamente. O usuário pode desinstalar o *Portal da Empresa*.
   - **iOS:** O perfil de gerenciamento (`Ajustes` > `Geral` > `VPN e Gerenciamento de Dispositivo`) e os apps instalados pelo Portal da Empresa serão removidos. O usuário pode desinstalar o *Portal da Empresa*.

---

## Restauração de Estado Anterior (Baseline Manual)

Caso alguma configuração pré-existente no tenant tenha sido alterada por engano durante a implantação:
1. Consulte a baseline registrada em [01-arquitetura-e-prerequisitos.md](01-arquitetura-e-prerequisitos.md) (e os prints salvos localmente antes do projeto):
   - **Escopo MDM (`Mobilidade (MDM e WIP)`):** retornar para `Nenhum` caso deseje voltar 100% ao estado original.
   - **Restrições de Registro:** remover regras dedicadas do grupo e restaurar a política padrão (`Todos os Usuários`) conforme os prints de baseline.
   - **Acesso Condicional:** manter a política de MFA pré-existente intacta e remover/desativar apenas as políticas criadas por este projeto (`CA-BYOD-Mobile-*`).
2. Registre o ocorrido no GitHub via branch `rollback/<motivo>` e Pull Request (sempre com nomes da empresa mascarados), conforme [05-versionamento-github-e-backup-politicas.md](05-versionamento-github-e-backup-politicas.md).

---

## Checklist de Validação Pós-Rollback

- [ ] Todas as CAs do projeto estão em `Desativado` ou `Somente relatório` (ou usuário adicionado em `GRP-CA-BYOD-Excluir`).
- [ ] Teste de login realizado pelo usuário afetado no app nativo/browser do celular com sucesso (`Logs de entrada` = `Êxito`).
- [ ] Teste de login no PC Windows/macOS validado.
- [ ] Nenhuma remoção de APP/Compliance executada antes de desligar a CA (Nível 2 seguro).
- [ ] Nenhum dispositivo pessoal sofreu `Wipe` (apenas `Retire` + verificação de `App selective wipe`, se Nível 3 acionado).
- [ ] Incidente documentado no repositório (branch/PR de rollback, mantendo dados reais mascarados).
