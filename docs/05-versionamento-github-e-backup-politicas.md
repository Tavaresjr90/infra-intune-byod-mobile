# 05 — Versionamento no GitHub, Backup de Políticas e Estratégia de Rollback

Como o Microsoft Intune e o Entra ID são serviços gerenciados na nuvem (SaaS), **subir apenas documentação no GitHub não faz rollback automático no tenant**. Para que o GitHub seja uma fonte real de auditoria e rollback de infraestrutura, adotamos o modelo **Docs + Snapshots JSON (Configuration-as-Code)**:

1. Toda mudança no portal é precedida de um **backup JSON** das políticas atuais via `scripts/Backup-IntuneAndCA.ps1`.
2. Cada fase do projeto gera uma **Tag/Release** imutável no GitHub com nomenclatura padronizada.
3. Em caso de erro, você compara exatamente o que mudou (`git diff`) entre o estado atual e a tag de baseline que já contém os snapshots JSON.

---

## 1. Estratégia de Branches e Tags Padrão

### Branches
| Branch | Finalidade | Regra de Proteção |
| :--- | :--- | :--- |
| **`main`** | Estado oficial e validado em produção (documentação + snapshots aprovados). | Protegida (**apenas via Pull Request**, nunca merge/push direto). |
| **`pilot/byod-mobile`** | Branch de trabalho durante baseline, piloto (`Report-only`) e ajustes finos. | Integrada em `main` via Pull Request após validação de 48h. |
| **`rollback/<incidente>`** | Criada em emergências para registrar o rollback executado, snapshot pós-rollback e post-mortem. | Integrada em `main` via Pull Request. |

### Tags Padronizadas (Ciclo Completo)
| Tag | Momento de Criação | Conteúdo |
| :--- | :--- | :--- |
| **`v1.0.0-docs`** | Setup inicial do repositório | Documentação inicial aprovada (sem snapshots do tenant ainda). |
| **`v1.1.0-baseline`** | Antes de qualquer mudança no tenant | Primeiro snapshot JSON (`pre-piloto`) salvo em `backups/`. **Marco de referência para `git diff`.** |
| **`v1.2.0-piloto`** | Após aplicar políticas em `Report-only` | Snapshot `piloto-reportonly` durante testes de 48h com 2–3 usuários. |
| **`v1.3.0-producao`** | Após virar CAs para `On` | Snapshot `producao-on` validado e aprovado via Pull Request na `main`. |

> Nunca sobrescreva ou reutilize tags existentes após enviadas ao GitHub.

---

## 2. Repositório no GitHub (Setup Inicial)

1. Confirme no GitHub (`https://github.com/Tavaresjr90/infra-intune-byod-mobile` -> **Settings** > **Danger Zone**) que a visibilidade do repositório está configurada como **Private (Privado)**.
2. Caso esteja configurando em uma nova estação de trabalho, clone ou conecte o repositório usando a URL canônica:
   ```powershell
   git remote add origin https://github.com/Tavaresjr90/infra-intune-byod-mobile.git
   ```
   *(Para habilitar proteção na branch `main` no GitHub: **Settings** > **Branches** > **Add branch protection rule** > `main` > marcar **Require a pull request before merging**).*

---

## 3. Fluxo de Trabalho com Backup Antes de Cada Mudança

### Passo A — Exportar o Snapshot Inicial (`v1.1.0-baseline`)
Antes de alterar qualquer política no Intune ou Entra ID, crie a branch de implantação e exporte o estado atual do tenant:

```powershell
# 1. Criar branch de trabalho a partir da main atualizada
git checkout main
git pull
git checkout -b pilot/byod-mobile

# 2. Exportar snapshot inicial (somente leitura)
.\scripts\Backup-IntuneAndCA.ps1 -Label "pre-piloto"

# 3. Revisar e enviar para o GitHub
git status
git add backups/
git commit -m "chore(backup): snapshot baseline pre-piloto BYOD mobile"
git push -u origin pilot/byod-mobile

# 4. Criar a tag de baseline sobre o snapshot inicial
git tag -a v1.1.0-baseline -m "Baseline JSON do tenant antes das alteracoes BYOD"
git push origin v1.1.0-baseline
```

> **Segurança:** O script exporta apenas definições de políticas (JSON) — não exporta senhas, tokens, certificados ou listas nominais de usuários. Mesmo assim, revise os arquivos com `git status` / `git diff` antes do `git add`.

### Passo B — Aplicar o Piloto em `Report-only` (`v1.2.0-piloto`)
1. Execute as Fases 1 a 5 de [02-guia-implantacao-intune-e-entra.md](02-guia-implantacao-intune-e-entra.md) mantendo todas as CAs em **`Report-only`**.
2. Rode o backup e registre na branch `pilot/byod-mobile`:
   ```powershell
   .\scripts\Backup-IntuneAndCA.ps1 -Label "piloto-reportonly"
   git add backups/
   git commit -m "feat(byod): politicas BYOD aplicadas em modo Report-only"
   git push
   git tag -a v1.2.0-piloto -m "Politicas BYOD aplicadas em Report-only para piloto de 48h"
   git push origin v1.2.0-piloto
   ```

### Passo C — Virar para Produção (`On`) via Pull Request (`v1.3.0-producao`)
1. Após 48h de validação dos logs com 2–3 usuários piloto, mude as políticas de `Report-only` para **`On`**.
2. Rode o backup final na branch `pilot/byod-mobile` e envie o commit:
   ```powershell
   .\scripts\Backup-IntuneAndCA.ps1 -Label "producao-on"
   git add backups/
   git commit -m "feat(byod): politicas BYOD ativadas em producao (On)"
   git push
   ```
3. No GitHub, abra um **Pull Request** de `pilot/byod-mobile` para **`main`**, revise as alterações e faça o **Merge**.
4. Atualize a `main` local e marque a tag de produção:
   ```powershell
   git checkout main
   git pull origin main
   git tag -a v1.3.0-producao -m "BYOD Mobile ativo em producao para GRP-Intune-BYOD-Mobile"
   git push origin v1.3.0-producao
   ```

---

## 4. Como Usar o GitHub Durante um Rollback

1. **Primeiro, contenha o impacto no tenant** seguindo o Nível 1 de [04-plano-de-rollback.md](04-plano-de-rollback.md) (`GRP-CA-BYOD-Excluir` ou CAs para `Report-only`/`Off`).
2. **Identifique exatamente o que mudou** comparando o estado atual com a tag de baseline (`v1.1.0-baseline`, que contém o primeiro snapshot JSON):
   ```powershell
   git diff v1.1.0-baseline..HEAD -- backups/
   ```
3. **Registre o rollback via branch e Pull Request** (mantendo histórico auditável, sem `git reset --hard`):
   ```powershell
   git checkout main
   git pull origin main
   git checkout -b rollback/incidente-byod

   # Opcional: se precisar reverter algum commit específico de docs/scripts
   git revert <HASH_DO_COMMIT>

   # Após normalizar as políticas no portal, gere o snapshot pós-rollback
   .\scripts\Backup-IntuneAndCA.ps1 -Label "pos-rollback"
   git add backups/
   git commit -m "fix(rollback): snapshot pos-rollback e registro do incidente"
   git push -u origin rollback/incidente-byod
   ```
   Em seguida, abra um **Pull Request** para `main` anexando o resumo do incidente.
4. **Automação Futura (Opcional / Evolução):**
   - Caso queiram evoluir para **CI/CD completo** (o GitHub aplicar ou validar mudanças automaticamente no Intune), adote **Microsoft365DSC** ou **IntuneCD** via **GitHub Actions** com autenticação OIDC (Federated Credentials), sem armazenar *Client Secrets* fixos no GitHub.
