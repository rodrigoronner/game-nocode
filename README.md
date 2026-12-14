# NETBOT

**▶ [Jogar no navegador](https://netbot-ten.vercel.app)** — modo história, sem instalar nada.

Jogo educacional 2D top-down para o ensino de Redes de Computadores, desenvolvido com o motor **Godot**. O jogador controla um pequeno robô que percorre o interior de uma placa-mãe vista de cima — corredores são trilhas, salas são chips, switches e roteadores — resolvendo problemas de rede reais por meio de missões, um terminal estilo Linux e um painel de topologia.

O projeto é o produto prático de uma pesquisa sobre o uso de ferramentas de desenvolvimento de jogos de baixo código/no-code como estratégia de gamificação para disciplinas de Redes de Computadores.

---

## Índice

- [Conceito e objetivo educacional](#conceito-e-objetivo-educacional)
- [Como o jogo funciona](#como-o-jogo-funciona)
- [Disciplinas, temas e missões](#disciplinas-temas-e-missões)
- [Modo Multiplayer LAN](#modo-multiplayer-lan)
- [Tecnologias utilizadas](#tecnologias-utilizadas)
- [Estrutura do projeto](#estrutura-do-projeto)
- [Como executar](#como-executar)
- [Testes](#testes)
- [Documentação adicional](#documentação-adicional)

---

## Conceito e objetivo educacional

Antes de iniciar uma sessão, o jogador escolhe uma **disciplina** e um **tema de aprendizado** (por exemplo, "Protocolos e Endereçamento" ou "Roteamento Estático e Dinâmico"). Cada tema gera um conjunto de **tasks** — pequenas atividades/missões relacionadas ao conteúdo escolhido, como cabos desconectados, endereços IP incorretos, rotas quebradas e pacotes perdidos.

O jogo suporta:
- **Single player** — o jogador resolve as atividades sozinho, no seu próprio ritmo.
- **Multiplayer LAN cooperativo** — duas pessoas entram na mesma sala e resolvem a atividade em dupla, cada uma com um papel (uma lê o terminal, a outra registra o diagnóstico).

## Como o jogo funciona

### Camadas de resolução

Cada problema de rede proposto ao jogador tem duas camadas complementares:

1. **Camada lógica** — resolvida no terminal, usando comandos de diagnóstico.
2. **Camada física** — resolvida no mapa, indo até o dispositivo com problema.

Fluxo típico de uma atividade:

```
Terminal mostra switch desconectado (cabo vermelho na topologia)
  → Jogador vai até o roteador pelo mapa
  → Conecta o switch fisicamente
  → Volta ao terminal
  → Topologia atualiza (cabo verde)
  → Pode agora verificar tráfego, PCs conectados etc.
```

### O Tablet

O tablet é a interface principal do jogador dentro do mapa. Ele fica em pontos fixos do cenário, detecta a aproximação do jogador (`Area2D`) e abre ao pressionar `E`. Sua interface é dividida em dois painéis:

- **Terminal (painel esquerdo)** — estilo de terminal Linux (inspirado em zsh), com entrada de texto, autosugestões e prévia dos comandos disponíveis (`ping`, `traceroute`, `ifconfig` etc.). Cada comando é interpretado por uma lógica independente e retorna um resultado estruturado.
- **Topologia de rede (painel direito)** — visualização gráfica dos dispositivos e conexões, atualizada em tempo real: cabo **verde** indica dispositivo conectado e funcionando; cabo **vermelho** indica dispositivo desconectado ou com problema. É possível clicar em cada dispositivo para ver detalhes.

O tablet também pode hospedar atividades completas (minijogos), como painéis de conexão, decodificadores de protocolo e simulações de encapsulamento, quando a tarefa está marcada como do tipo "terminal" em vez de "física no mapa".

### Progressão e catálogo de atividades

As disciplinas, temas e tasks ficam declarados em um catálogo de dados (`data/study/catalog.tres`), não hardcoded no código das cenas. Cada task tem um identificador estável, uma sala/âncora no mapa onde é posicionada e um estado de progresso: `unavailable`, `locked`, `available` ou `completed`. Isso permite adicionar novas atividades e temas sem alterar a lógica principal do jogo.

## Disciplinas, temas e missões

O catálogo (`data/study/catalog.tres`) cobre a disciplina de Redes de Computadores em quatro assuntos. As atividades de cada assunto são liberadas em sequência.

| Assunto | Atividades |
| --- | --- |
| Protocolos e Endereçamento | montagem do rack OSI, decodificador de camadas, correspondência OSI e TCP/IP, encapsulamento de uma página, TCP ou UDP, reparo do encapsulamento e inspeção de pacotes |
| Roteamento Estático e Dinâmico | rota estática ou protocolo dinâmico, despacho por prefixo, rotas de ida e volta, DNS, caminho de menor custo, convergência de rotas e loop de TTL |
| Segurança de Redes | pilares da segurança, regras de firewall, identificação de ataques e handshake TLS 1.3 |
| Redes sem Fio | canais em 2,4 GHz, conexão a uma rede WPA2, escolha da proteção e diagnóstico de sinal |

As atividades de Segurança de Redes e Redes sem Fio são guiadas: apresentam os conceitos em linguagem simples, fazem uma pergunta por vez, dão uma dica no erro, explicam o acerto e terminam com um resumo.

### Conclusão e distintivos

- Ao concluir todas as atividades de um assunto, o jogo mostra uma mensagem com o distintivo conquistado e as opções de seguir para o próximo assunto, escolher outro ou ficar no mapa.
- Os distintivos de assunto ficam no **Perfil**.
- A badge da disciplina exige os quatro assuntos.
- **Esc**, ou o botão **Menu (Esc)** no mapa, abre a pausa, com as opções de voltar ao menu ou sair.
- O objetivo atual aparece no topo do mapa.
- As salas com atividade têm ambientação própria, com cor por assunto, placa e brilho no terminal; ficam verdes ao concluir.

O progresso é salvo localmente, por aparelho (ou por navegador, na versão web). Não há identificação de jogador nem histórico de tentativas.

Outros temas e disciplinas podem ser adicionados ao catálogo seguindo o mesmo contrato. Veja [`docs/architecture/study-tasks.md`](docs/architecture/study-tasks.md).

## Modo Multiplayer LAN

No modo **Multiplayer LAN**, duas contas institucionais (login via **OAuth2 do provedor de identidade da instituição**) entram em uma sala privada por código, usando os mesmos mapas e missões do modo história:

- O jogador anfitrião pode iniciar a sessão sozinho; o segundo jogador entra pelo código a qualquer momento.
- Posições, apelidos e skins são sincronizados entre os participantes.
- O progresso de atividades e conquistas continua individual, salvo no perfil local de cada jogador.
- Um servidor dedicado, escrito em **Go**, autentica os jogadores, gerencia as salas, limita frequência/velocidade das atualizações recebidas do cliente e persiste contas, sessões e histórico de partidas em **PostgreSQL**.

A implantação completa (Docker Compose com proxy Caddy, servidor Go e banco PostgreSQL, variáveis de ambiente, backup/restauração e métricas) está detalhada em [`docs/multiplayer_lan.md`](docs/multiplayer_lan.md).

## Tecnologias utilizadas

**Cliente / jogo**
- [Godot Engine 4.7.2](https://godotengine.org/) (perfil GL Compatibility)
- **GDScript** para toda a lógica de runtime — as cenas declaram apenas nós, recursos e sinais; não há grafos de scripting visual no projeto final
- `CharacterBody2D` para movimento e colisões do jogador
- Recursos (`.tres`) para o catálogo de conteúdo pedagógico (disciplinas, temas, tasks) e para o tema de UI
- [Godot MCP Native](addons/godot_mcp) como addon de apoio ao desenvolvimento assistido por IA via protocolo MCP (não é necessário para jogar, apenas para editar o projeto)

**Servidor multiplayer (`server/`)**
- [Go](https://go.dev/) (módulo `netbot/lan`)
- [gorilla/websocket](https://github.com/gorilla/websocket) para comunicação em tempo real entre cliente e servidor
- [pgx](https://github.com/jackc/pgx) como driver PostgreSQL
- **PostgreSQL** para contas, sessões e histórico de partidas, com migrações aplicadas na inicialização do serviço
- **Docker Compose** para orquestrar proxy, aplicação e banco de dados
- [Caddy](https://caddyserver.com/) como proxy reverso HTTP
- Autenticação **OAuth2 com PKCE (S256)** integrada ao provedor de identidade institucional

**Qualidade**
- Testes automatizados em GDScript (`tests/*.gd`), executados via Godot headless
- Testes de integração em Go (`server/*_test.go`), incluindo testes ponta a ponta com duas instâncias do jogo
- Scripts de verificação em PowerShell/Bash para checagens de escala, dependências e navegação de UI

## Estrutura do projeto

```
.
├── scenes/           # Cenas Godot (.tscn) — mundo, jogador, tablet, missões, UI
├── scripts/          # Lógica em GDScript (autoloads, sistemas, estudo/progresso, UI)
├── data/             # Catálogo de disciplinas/temas/tasks e dados do modo LAN
├── assets/           # Sprites, áudio, fontes e UI
├── tools/            # Scripts headless de apoio (geração de colisões e do mapa modular)
├── tests/            # Testes automatizados do jogo (GDScript) e scripts de verificação
├── server/           # Servidor dedicado em Go para o modo Multiplayer LAN (+ Docker Compose)
├── docs/             # Documentação de design, arquitetura e operação
└── addons/           # Addons do editor Godot (ex.: Godot MCP Native)
```

## Como executar

### Modo single player (requer Godot 4.7.2)

1. Instale o [Godot Engine 4.7.2](https://godotengine.org/download).
2. Abra este diretório como projeto no Godot (`project.godot`).
3. Rode o projeto normalmente pelo editor, ou via linha de comando:
   ```bash
   godot --path .
   ```

### Versão web

A versão publicada do modo história está em <https://netbot-ten.vercel.app>. O multiplayer LAN não foi preparado nem testado para o navegador.

Para gerar os arquivos, instale os *export templates* do Godot 4.7.2 e use o preset `Web` (`export_presets.cfg`):

```bash
mkdir -p ../game-nocode-web
godot --headless --path . --export-release Web ../game-nocode-web/index.html
python3 -m http.server 8060 --bind 127.0.0.1 --directory ../game-nocode-web   # teste local
cd ../game-nocode-web && npx vercel deploy --prod                             # publicação
```

O projeto no Vercel não está ligado ao GitHub: um `git push` não atualiza o site. Limitação conhecida na web: o botão de sair não fecha a aba.

### Modo multiplayer LAN (requer Go e Docker)

O servidor dedicado fica em [`server/`](server). Resumo rápido (veja o passo a passo completo em [`docs/multiplayer_lan.md`](docs/multiplayer_lan.md)):

```bash
cd server
cp .env.example .env
chmod 600 .env
# preencha PUBLIC_URL, LAN_BIND_IP, credenciais do PostgreSQL, OAuth do provedor de identidade e IDENTITY_KEY

docker compose config --quiet
docker compose up -d --build
```

Com o servidor no ar, informe o IP configurado em `PUBLIC_URL` na tela **Multiplayer LAN** do jogo.

## Testes

```bash
# Testes de runtime do jogo (Godot headless)
godot --headless --path . --script res://tests/study_progress_test.gd
godot --headless --path . --script res://tests/study_runtime_test.gd
godot --headless --path . --script res://tests/ui_runtime_test.gd
godot --headless --path . --script res://tests/security_wireless_test.gd
godot --headless --path . --script res://tests/topic_complete_dialog_test.gd

# Testes do servidor multiplayer (Go)
cd server
go test -race -v ./...
```

## Documentação adicional

- [`docs/game_design.md`](docs/game_design.md) — documento de design do jogo (conceito, dinâmica, mapa, tablet, roadmap)
- [`docs/ui-system.md`](docs/ui-system.md) — sistema de UI, temas e assets de canvas
- [`docs/multiplayer_lan.md`](docs/multiplayer_lan.md) — implantação, operação e restauração do modo Multiplayer LAN
- [`docs/architecture/runtime-scripts.md`](docs/architecture/runtime-scripts.md) — convenções de organização da lógica em GDScript
- [`docs/architecture/study-tasks.md`](docs/architecture/study-tasks.md) — arquitetura do catálogo de disciplinas, temas e tasks
- [`docs/architecture/modular-map-prototype.md`](docs/architecture/modular-map-prototype.md) — protótipo do mapa modular

---

Projeto desenvolvido no âmbito de uma pesquisa sobre gamificação com ferramentas no-code para o ensino de Redes de Computadores.
