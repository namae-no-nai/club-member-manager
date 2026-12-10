# Fluxos de tela — estado atual

Levantamento das telas do sistema para análise de UX. As capturas estão em
`docs/ux/screenshots/` (1440×900, apenas a área visível; páginas longas aparecem cortadas).
Telas de biometria (busca/captura de digital) ficaram de fora.

O sistema roda localmente nos computadores dos administradores, sem login.
Não existe menu de navegação: o layout (`app/views/layouts/application.html.erb`) não tem
cabeçalho nem links. Toda troca de área passa pela home ou pelo botão "Voltar".

## Telas

| # | Captura | URL | O que é |
|---|---|---|---|
| 01 | `01-home.png` | `/` | Home: 6 botões, sem dados nem busca |
| 02 | `02-habitualidade-anterior-nova.png` | `/events/new?old_practice=true` | Criar habitualidade retroativa; sócio escolhido em lista (vem pré-selecionado o próprio clube) |
| 03 | `03-habitualidade-registro-socio.png` | `/events/new?partner_id=2` | Criar habitualidade com sócio já fixado (destino após a biometria) |
| 04 | `04-habitualidade-editar.png` | `/events/:id/edit` | Editar habitualidade |
| 05 | `05-relatorios-anexo-e.png` | `/events/filter` | "Filtrar e Gerar Documento" — Anexo E (PDF de habitualidade) |
| 06 | `06-relatorios-anexo-b.png` | `/events/filter?annex=b` | Mesma tela, Anexo B (declaração de filiação) |
| 07 | `07-relatorios-csv.png` | `/events/filter?annex=csv` | Mesma tela, planilha CSV de habitualidades por período |
| 08 | `08-arma-nova.png` | `/weapons/new` | Registrar arma |
| 09 | `09-arma-editar.png` | `/weapons/:id/edit` | Editar arma |
| 10 | `10-listar-e-editar.png` | `/last_records` | Hub "Listar e editar": abas Sócios e Habitualidades, vazio até clicar |
| 11 | `11-socio-novo.png` | `/partners/new` | Cadastrar sócio |
| 12 | `12-socio-detalhes.png` | `/partners/:id` | Detalhes do sócio: dados, filiação, biometria, ações rápidas, abas Armas/Habitualidades |
| 13 | `13-socio-editar.png` | `/partners/:id/edit` | Editar sócio, com abas Armas/Habitualidades |
| 14 | `14-socios-csv.png` | `/partners/bulk` | Importar sócios por CSV |

Não capturadas (dependem de clique): conteúdo das abas em 10, 12 e 13.

## Fluxos principais

### Registrar habitualidade do dia
Home → "Encontrar sócio pela biometria" → leitura da digital → tela 03 → escolher arma,
atividade e munição → "Registrar a Habitualidade".

### Registrar habitualidade anterior
Home → "Registrar Habitualidade Anteriores" → tela 02 → trocar o sócio (o padrão é o
clube) → preencher → registrar. Se o sócio ou a arma não existem, há links para criá-los.

### Editar um sócio
Home → "Listar e editar" → aba "Sócios" → buscar por nome → "Editar" (ou "Detalhes").

### Editar uma arma
Home → "Listar e editar" → aba "Sócios" → buscar o dono → "Editar" → aba "Armas" →
"Editar". Não existe lista de armas independente do sócio.

### Gerar Anexo E / Anexo B
Home → "Gerar PDF" → escolher anexo → digitar CR **ou** nº de filiação exato → (Anexo E)
datas, que começam em hoje–hoje → gerar.

### Gerar CSV de habitualidades
Home → "Gerar PDF" → marcar "Planilha CSV" → datas → "Gerar CSV".

## Atritos observados

- **Sem navegação global.** Qualquer mudança de área exige voltar à home.
- **Home sem informação.** Não mostra habitualidades recentes, pendências nem busca.
- **Hub "Listar e editar" vazio ao abrir.** Exige um clique em aba antes de mostrar qualquer dado.
- **Busca limitada.** Sócios e habitualidades buscam só pelo nome do sócio. Não há busca por
  CPF, CR, nº de filiação, nº de série/SIGMA da arma, período ou tipo de evento.
- **Armas só acessíveis via sócio.** Não há como achar uma arma pelo número de série nem listar
  armas com cadastro incompleto (ex.: sem grupo).
- **"Gerar PDF" também gera CSV.** O rótulo da home não indica isso.
- **Relatórios exigem CR ou filiação de memória.** Não dá para buscar o sócio pelo nome.
- **Datas do Anexo E começam em hoje–hoje.** Quase sempre precisam ser alteradas.
- **Detalhes do sócio é o melhor ponto de partida, mas é o mais escondido.** Tem ações
  rápidas (nova habitualidade, nova arma) e não tem gerar Anexo E/B para o sócio.
- **Habitualidade anterior pré-seleciona o clube como sócio.**
- **Inconsistências de texto.** "Partner" (inglês) em Registrar Arma; "Editar Socio" sem
  acento; "Habitualidade Anteriores" sem concordância.
- **Rota morta.** `GET /events/register/:partner_id` está em `config/routes.rb`, mas não
  existe a ação no controller (retorna 404).
