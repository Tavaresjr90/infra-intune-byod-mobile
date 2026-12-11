# Implantação BYOD Mobile — Microsoft Intune & Entra ID

Documentação sanitizada de arquitetura, implantação manual via portal, troubleshooting de piloto, versionamento no GitHub e plano de rollback para gerenciamento de dispositivos móveis pessoais (**BYOD**) no **Microsoft Intune**, com restrição de acesso ao Microsoft 365 via **Conditional Access**.

> [!NOTE]
> **Sanitização:** Nomes de empresa, domínios, contas reais, IDs de conectores e modelos de dispositivos estão mascarados neste repositório (`<EMPRESA>`, `<DOMINIO>`, `<TENANT>.onmicrosoft.com`). Documentos entregáveis com dados reais da organização ficam em `entregaveis/` (ignorado pelo `.gitignore`).

---

## Objetivo do Projeto

- Habilitar o ingresso controlado de celulares pessoais selecionados (**15 usuários** em **Android Work Profile** e **iOS**) no **Microsoft Intune** via **Portal da Empresa (Company Portal)**.
- Disponibilizar as ferramentas do Microsoft 365 (Outlook, Teams quando licenciado, OneDrive, Word/Excel/PowerPoint, Authenticator, Edge) através do Portal da Empresa.
- Garantir que, **para o grupo selecionado**, o acesso móvel ao Microsoft 365 e e-mail corporativo ocorra **exclusivamente** por dispositivos em conformidade e aplicativos protegidos (bloqueando apps nativos como Apple Mail/Gmail e navegadores pessoais).
- **Preservar 100% da operação dos demais ~165 usuários** e manter o acesso normal em estações Windows/macOS para todos.
- **Operação 100% manual via portal:** sem necessidade de conectar scripts ou conceder permissões Graph no tenant.

---

## Estrutura do Repositório

```text
.
├── README.md                                       # Visão geral e índice do projeto
├── .gitignore                                      # Proteção contra commit de PDFs entregáveis, segredos e certificados
├── docs/
│   ├── 01-arquitetura-e-prerequisitos.md           # Escopo, licenciamento (M365 E3 no Teams), conectores e baseline manual
│   ├── 02-guia-implantacao-intune-e-entra.md       # Passo a passo técnico 100% via portal (PT-BR)
│   ├── 03-guia-usuario-final-byod.md               # Manual de onboarding, privacidade e termo para colaboradores
│   ├── 04-plano-de-rollback.md                     # Procedimentos de reversão rápida (Níveis 1, 2 e 3 — manual)
│   ├── 05-versionamento-github-e-backup-politicas.md # Fluxo Git/GitHub, registro manual de baseline e tags
│   └── 06-troubleshooting-piloto.md                # Runbook de erros reais do piloto (65001, Managed Google Play, CA)
└── scripts/
    └── Backup-IntuneAndCA.ps1                      # Utilitário opcional (não obrigatório no fluxo manual via portal)
```

---

## Ordem Recomendada de Leitura e Execução

1. **[Arquitetura e Pré-requisitos](docs/01-arquitetura-e-prerequisitos.md):** Valide licenças, baseline manual, conectores (Google Play Gerenciado / Apple APNs), contas *Break-Glass* e grupos (`GRP-Intune-BYOD-Mobile` + `GRP-CA-BYOD-Excluir`).
2. **[Guia de Implantação](docs/02-guia-implantacao-intune-e-entra.md):** Configure Escopo MDM, restrições de registro, apps via Google Play Gerenciada / iOS Store, App Protection (MAM), Compliance e Acesso Condicional em `Somente relatório` por 48h.
3. **[Troubleshooting do Piloto](docs/06-troubleshooting-piloto.md):** Consulte em caso de erro `65001 (Não aplicável)`, apps não exibidos no Work Profile ou navegador não bloqueado.
4. **[Guia do Usuário Final](docs/03-guia-usuario-final-byod.md):** Comunique os usuários do grupo piloto antes da ativação da política.
5. **[Plano de Rollback](docs/04-plano-de-rollback.md):** Consulte imediatamente em caso de bloqueio indevido ou incidente.
6. **[Versionamento no GitHub](docs/05-versionamento-github-e-backup-politicas.md):** Registre alterações, marcos e tags sem expor dados sensíveis da organização.
