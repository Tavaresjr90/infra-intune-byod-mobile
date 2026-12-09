# Implantação BYOD Mobile — Microsoft Intune & Entra ID

Documentação oficial de arquitetura, implantação, operação, backup/versionamento no GitHub e plano de rollback para gerenciamento de dispositivos móveis pessoais (**BYOD**) no **Microsoft Intune**, com restrição de acesso ao Microsoft 365 via **Conditional Access**.

---

## Objetivo do Projeto

- Habilitar o ingresso controlado de celulares pessoais selecionados (**iOS** e **Android Work Profile**) no **Microsoft Intune** via **Portal da Empresa (Company Portal)**.
- Disponibilizar as ferramentas do Microsoft 365 (Outlook, Teams, OneDrive, Authenticator, Edge) através do Portal da Empresa.
- Garantir que, **para o grupo selecionado**, o acesso móvel ao Microsoft 365 e e-mail corporativo ocorra **exclusivamente** por dispositivos em conformidade e aplicativos protegidos (bloqueando apps nativos como Apple Mail/Gmail e navegadores pessoais).
- **Preservar 100% da operação dos demais usuários (~180 colaboradores)** e manter o acesso normal em estações Windows/macOS para todos.

---

## Estrutura do Repositório

```text
.
├── README.md                                       # Visão geral e índice do projeto
├── .gitignore                                      # Proteção contra commit de segredos e certificados
├── docs/
│   ├── 01-arquitetura-e-prerequisitos.md           # Escopo, licenciamento, conectores e matriz de impacto
│   ├── 02-guia-implantacao-intune-e-entra.md       # Passo a passo técnico (Intune + Conditional Access)
│   ├── 03-guia-usuario-final-byod.md               # Manual de onboarding e privacidade para colaboradores
│   ├── 04-plano-de-rollback.md                     # Procedimentos de reversão rápida (Níveis 1, 2 e 3)
│   └── 05-versionamento-github-e-backup-politicas.md # Fluxo Git/GitHub, tags, backup JSON e restauração
├── scripts/
│   └── Backup-IntuneAndCA.ps1                      # Script PowerShell (somente leitura) para exportar políticas
└── backups/                                        # Diretório para snapshots JSON das políticas (versionados)
```

---

## Ordem Recomendada de Leitura e Execução

1. **[Arquitetura e Pré-requisitos](docs/01-arquitetura-e-prerequisitos.md):** Valide licenças, certificados Apple (APNs), Managed Google Play, contas *Break-Glass* e crie o grupo de escopo.
2. **[Versionamento GitHub e Backup](docs/05-versionamento-github-e-backup-politicas.md):** Suba a estrutura inicial no GitHub e execute o backup inicial (`scripts/Backup-IntuneAndCA.ps1`) antes de aplicar mudanças no tenant.
3. **[Guia de Implantação](docs/02-guia-implantacao-intune-e-entra.md):** Configure restrições de registro, apps, App Protection (MAM), Compliance e Acesso Condicional em modo `Report-only` antes de ativar (`On`).
4. **[Guia do Usuário Final](docs/03-guia-usuario-final-byod.md):** Comunique os usuários do grupo piloto antes da ativação da política.
5. **[Plano de Rollback](docs/04-plano-de-rollback.md):** Consulte imediatamente caso haja bloqueio indevido ou incidente em produção.
