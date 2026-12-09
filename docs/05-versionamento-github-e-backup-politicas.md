# 05 — Versionamento no GitHub, Backup de Políticas e Estratégia de Rollback

Como o Microsoft Intune e o Entra ID são serviços gerenciados na nuvem (SaaS), **subir apenas documentação no GitHub não faz rollback automático no tenant**. Para que o GitHub seja uma fonte real de auditoria e rollback de infraestrutura, adotamos o modelo **Docs + Snapshots JSON (Configuration-as-Code)**:

1. Toda mudança no portal é precedida de um **backup JSON** das políticas atuais via `scripts/Backup-IntuneAndCA.ps1`.
2. Cada fase do projeto gera uma **Tag/Release** imutável no GitHub (`v1.0.0-baseline`, `v1.1.0-piloto`, `v1.2.0-producao`).
3. Em caso de erro, você compara exatamente o que mudou (`git diff`) entre a versão atual e a tag estável anterior.

---

## 1. Estratégia de Branches e Tags no GitHub

| Branch / Tag | Finalidade | Regra de Proteção |
| :--- | :--- | :--- |
| **`main`** | Estado oficial e validado em produção (documentação + último snapshot aprovado). | Protegida (alterações via Pull Request). |
| **`pilot/byod-mobile`** | Branch de trabalho durante a fase piloto (`Report-only` e ajustes finos). | Merge para `main` após validação. |
| **`rollback/<incidente>`** | Criada em emergências para registrar o rollback executado e o post-mortem. | Registro obrigatório após Nível 1/2/3. |
| **Tags (`vX.Y.Z-*`)** | Marcos imutáveis para retorno rápido de estado (`v1.0.0-baseline`, `v1.1.0-piloto-reportonly`, `v1.2.0-producao`). | Nunca sobrescrever tags existentes. |

---

## 2. Como Subir Este Projeto para o GitHub (Setup Inicial)

### 2.1. Criar o repositório privado no GitHub
1. No GitHub da empresa/organização, crie um repositório **Privado** (ex.: `infra-intune-byod-mobile`).
   > [!WARNING]
   > Mantenha o repositório **Privado**. Mesmo sem senhas, nomes de políticas e arquitetura interna não devem ficar públicos.

### 2.2. Inicializar o Git localmente e enviar a baseline
Abra o PowerShell na raiz desta pasta (`...\Antigravity\Intune`) e execute:

```powershell
# 1. Inicializar o repositório Git na branch main
git init -b main

# 2. Conferir o que será adicionado (verifique se nenhum arquivo sensível aparece)
git status

# 3. Primeiro commit com a documentação base
git add .
git commit -m "docs: estrutura inicial de implantacao BYOD Intune e plano de rollback"

# 4. Conectar ao repositório remoto no GitHub (substitua pela URL do seu repo)
git remote add origin https://github.com/SUA-ORG/infra-intune-byod-mobile.git

# 5. Enviar para o GitHub e criar a tag inicial
git push -u origin main
git tag -a v1.0.0-docs -m "Documentacao inicial antes de alteracoes no tenant"
git push origin v1.0.0-docs
```

---

## 3. Fluxo de Trabalho com Backup Antes de Cada Mudança

Sempre que for mexer nas configurações do Intune ou Conditional Access:

### Passo A — Exportar o Snapshot Atual (Baseline antes da mudança)
Execute o script de backup (somente leitura) para salvar as definições atuais em `backups/`:

```powershell
# Requer PowerShell 7+ ou Windows PowerShell 5.1 com módulo Microsoft.Graph instalado
.\scripts\Backup-IntuneAndCA.ps1 -Label "pre-piloto"
```

> **Segurança:** O script exporta apenas definições de políticas (JSON) — não exporta senhas, tokens, certificados ou listas nominais de usuários. Mesmo assim, revise os arquivos gerados antes do `git add`.

### Passo B — Commitar o Snapshot em uma Branch de Implantação
```powershell
git checkout -b pilot/byod-mobile
git add backups/
git commit -m "chore(backup): snapshot pre-implantacao BYOD mobile"
git push -u origin pilot/byod-mobile
```

### Passo C — Aplicar a Implantação e Salvar o Novo Snapshot
1. Execute o passo a passo de [02-guia-implantacao-intune-e-entra.md](02-guia-implantacao-intune-e-entra.md) com Conditional Access em `Report-only`.
2. Rode novamente o backup:
   ```powershell
   .\scripts\Backup-IntuneAndCA.ps1 -Label "piloto-reportonly"
   git add backups/
   git commit -m "feat(byod): politicas BYOD aplicadas em modo Report-only"
   git push
   ```
3. Após validar 24h-48h e virar para `On`, rode o backup final, faça o Pull Request para `main` e crie a tag de produção:
   ```powershell
   .\scripts\Backup-IntuneAndCA.ps1 -Label "producao-on"
   git add backups/
   git commit -m "feat(byod): politica de Acesso Condicional ativada em producao"
   git checkout main
   git merge pilot/byod-mobile
   git tag -a v1.1.0-producao -m "BYOD Mobile ativo para grupo GRP-Intune-BYOD-Mobile"
   git push origin main --tags
   ```

---

## 4. Como Usar o GitHub Durante um Rollback

Se uma alteração causar problema no ambiente:

1. **Primeiro, contenha o impacto no tenant** seguindo o Nível 1 de [04-plano-de-rollback.md](04-plano-de-rollback.md) (desativar/colocar em `Report-only` ou remover o usuário do grupo).
2. **Identifique o que mudou** comparando o backup atual com a tag estável anterior:
   ```powershell
   git diff v1.0.0-docs..HEAD -- backups/
   ```
3. **Reverta o repositório ou registre o estado pós-rollback:**
   - Para reverter um commit específico de documentação/configuração no Git mantendo histórico auditável (recomendado em produção, em vez de `git reset --hard`):
     ```powershell
     git checkout -b rollback/incidente-byod
     git revert <HASH_DO_COMMIT>
     git push -u origin rollback/incidente-byod
     ```
   - Após normalizar o tenant, rode novamente `.\scripts\Backup-IntuneAndCA.ps1 -Label "pos-rollback"` e faça o commit do snapshot restaurado para manter o GitHub 100% sincronizado com a realidade do ambiente.
4. **Automação Futura (Opcional / Evolução):**
   - Caso queiram evoluir para **CI/CD completo** (o GitHub aplicar ou validar mudanças automaticamente no Intune), recomenda-se adotar o projeto oficial **Microsoft365DSC** ou **IntuneCD** via **GitHub Actions** usando um *Service Principal* com autenticação OIDC (Federated Credentials), sem armazenar *Client Secrets* fixos no GitHub.
