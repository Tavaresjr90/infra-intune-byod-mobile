# 05 — Versionamento no GitHub e Registro Manual de Baseline (Sem Scripts)

Este projeto adota operação **100% manual nos portais oficiais** (sem conectar scripts PowerShell/Graph ao tenant da organização). O GitHub atua como **fonte única da verdade** para arquitetura, procedimentos, registro de alterações (changelog), troubleshooting e guias de rollback — **sempre com dados da organização mascarados**.

---

## 1. Regras de Segurança e Sanitização no GitHub

- Mantenha o repositório configurado como **Private (Privado)** (`Settings > Danger Zone`).
- **Nunca versione no GitHub:**
  - Documentos PDF entregáveis com nomes reais da empresa (mantidos apenas localmente em `entregaveis/`, ignorado no `.gitignore`).
  - Nomes reais de clientes, domínios corporativos, contas nominais, IDs de conectores (Google Enterprise ID) ou certificados (`.csr`, `.pem`, `.pfx`).
- Antes de qualquer commit, confirme com `git status` que nenhum arquivo sensível ou PDF foi incluído.

---

## 2. Estratégia de Branches e Tags Padronizadas

### Branches
| Branch | Finalidade | Regra |
| :--- | :--- | :--- |
| **`main`** | Documentação oficial validada em produção. | Protegida (**apenas via Pull Request** após a carga inicial). |
| **`pilot/byod-mobile`** | Ajustes de documentação e runbooks durante a fase piloto de 48h. | Integrada em `main` via Pull Request. |
| **`rollback/<incidente>`** | Registro de incidentes, rollback executado e post-mortem. | Integrada em `main` via Pull Request. |

### Tags Padronizadas
| Tag | Momento de Criação | Conteúdo |
| :--- | :--- | :--- |
| **`v1.0.0-docs`** | Setup inicial do repositório | Documentação inicial aprovada. |
| **`v1.1.0-baseline`** | Após levantamento manual concluído | Baseline real do ambiente validada (sem alterações aplicadas ainda). |
| **`v1.2.0-piloto`** | Durante piloto de 48h em `Somente relatório` | Ajustes de campo e runbook de troubleshooting consolidados. |
| **`v1.3.0-producao`** | Após ativação das CAs em `Ativado` | Documentação final *As-Built* aprovada via Pull Request na `main`. |

---

## 3. Como Registrar Mudanças e Rollbacks no GitHub (Fluxo Manual)

### Durante o Piloto (`v1.2.0-piloto`)
```powershell
git checkout main
git pull origin main
git checkout -b pilot/byod-mobile

# Atualize a documentação com ajustes validados no piloto (sempre mascarados)
git status
git add docs/ README.md
git commit -m "docs(piloto): registra ajustes de conformidade e troubleshooting"
git push -u origin pilot/byod-mobile
git tag -a v1.2.0-piloto -m "Piloto de 48h em Somente relatorio"
git push origin v1.2.0-piloto
```

### Na Virada para Produção (`v1.3.0-producao`)
1. Abra um **Pull Request** no GitHub de `pilot/byod-mobile` para **`main`**, revise e conclua o **Merge**.
2. Atualize a `main` local e crie a tag de produção:
   ```powershell
   git checkout main
   git pull origin main
   git tag -a v1.3.0-producao -m "BYOD Mobile ativo em producao para GRP-Intune-BYOD-Mobile"
   git push origin v1.3.0-producao
   ```

### Em Caso de Rollback
1. **Primeiro, restaure o acesso no portal** seguindo o Nível 1/2/3 de [04-plano-de-rollback.md](04-plano-de-rollback.md).
2. **Depois, registre o ocorrido no GitHub** mantendo histórico auditável (sem `git reset --hard`):
   ```powershell
   git checkout main
   git pull origin main
   git checkout -b rollback/incidente-byod
   # Documente o incidente e o estado restaurado em docs/06-troubleshooting-piloto.md
   git add docs/
   git commit -m "docs(rollback): registra contingencia executada e licoes aprendidas"
   git push -u origin rollback/incidente-byod
   ```
   Abra um Pull Request para `main`.

---

## 4. Nota sobre Automação Opcional
O arquivo `scripts/Backup-IntuneAndCA.ps1` é mantido apenas como **referência opcional** para ambientes que optem futuramente por exportar definições via Microsoft Graph. **Ele não é obrigatório** para a implantação ou rollback descritos neste repositório.
