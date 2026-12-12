# COLAPSO — Plano diretor oficial: Protocolo Zero
**Revisão 4 | 11/12/2026 | Direção de mapas extensos solicitada por Filipe**

A alteração mais recente substitui a escala de arenas compactas, não a campanha de dez ambientes nem o progresso já existente. A expansão de novos ambientes fica suspensa durante a migração de escala, streaming e direção artística militar realista. Ver `docs/MAPAS_EXTENSOS.md` para prioridades e critérios. As referências históricas da revisão 3 abaixo permanecem válidas onde compatíveis.
Base: 0.0.15, commit 05dea5a3563b75663b4f69e21b551172665307b6, CI #257 concluído com sucesso. Este documento substitui integralmente o escopo da revisão 2: o lançamento 1.0 será um jogo completo e compacto, com exatamente um capítulo e dez ambientes únicos. A antiga meta de seis capítulos e 260 salas foi cancelada, não adiada como obrigação. Expansões somente mediante nova decisão após a aprovação do jogo base. Também substitui as prioridades de mapa contínuo, cópia de estrutura SAS4 e ordem anterior de expansão. O histórico técnico continua válido. Nenhuma reinicialização do projeto.

## 1. Visão e decisões
Survival horror 2.5D, action roguelike, exploração, RPG e combate twin-stick. A campanha Protocolo Zero acompanha a Divisão Ômega investigando Projeto Gênesis, GEN-X e Diretoria Atlas. O mundo caiu. A missão continua. Identidade militar terrestre, sombria, semirrealista; assets originais ou licenciados. SAS4 é referência secundária de combate, não de estrutura. Godot 4.6/GDScript, física 2D, Blender pré-renderizado, Android horizontal, offline single-player. Sem anúncios, compras, login ou multiplayer nesta fase. Preservar todos os sistemas atuais da reconstrução, assinatura e ID do APK; jamais restaurar código ou assets do projeto legado apagado.

### Regras obrigatórias
- Dez ambientes independentes, detalhados; preferir duas ou três saídas alternativas quando fizer sentido. Convergências, transições especiais, antecâmara e boss podem ter uma ou nenhuma saída. Não inventar portas apenas para atingir uma quantidade.
- Escolha irreversível: ao confirmar a saída, avançar para outro nó; não é possível regressar nem revisitar sala da mesma run. Não carregar/instanciar todas as alternativas. Não apresentar portas falsas nem obrigar todo ambiente a ter combate.
- Um ambiente plenamente ativo de cada vez. Estado do operador, arsenal, munições, vida, colete, itens, dinheiro, habilidades, objetivos e progressão transferidos. Sem reset indevido de recursos na transição.
- Grafo autoral dirigido e acíclico, com seed para eventos, loot e encontros; conexões coerentes com o espaço físico e sockets compatíveis. Na primeira versão, priorizar rotas autorais validadas; variar ligações somente se houver benefício e sem comprometer coerência. Todas as rotas devem permitir conclusão. Catálogo de 10 ambientes; uma run proposta visita 6–8, conforme as decisões.
- Manter qualidade de arte e fluidez do operador (48 direções); 60 FPS alvo, não garantia. Medir CPU/GPU/memória no aparelho; não substituir perfil por promessa nem reduzir gráficos silenciosamente.
- Reaproveitar biblioteca mestre, colisões, iluminação, movimentação, combate, IA e testes; adaptar em etapas pequenas. Não produzir as dez salas antes de validar a fundação e a primeira transição. Não adicionar capítulos à versão 1.0.

## 2. Escopo definitivo da versão 1.0
Um capítulo completo: **Quarentena**, hospital abandonado, com exatamente 10 salas autorais, um chefe final, início, objetivo, extração e conclusão. Sem cliffhanger obrigatório. A Divisão Ômega investiga o surto, recupera evidências e tenta escapar. Expansível, mas não incompleto. Não há meta de quantidade de capítulos futuros.

| ID | Ambiente | Função / objetivo proposto |
|---|---|---|
| 01 | Recepção | Entrada; introdução, equipamento inicial e primeiros infectados; reutilizar cenário existente |
| 02 | Triagem | Combate curto, suprimentos e escolha de rota |
| 03 | Farmácia | Recuperação de vida, consumíveis e risco moderado |
| 04 | Segurança | Armas, munição e equipamentos; defesa ou combate |
| 05 | Geradores | Restabelecer energia local e sobreviver ao evento |
| 06 | Enfermaria | Exploração, resgate opcional e infectados |
| 07 | Laboratório | Coletar evidência e enfrentar ameaça especial |
| 08 | Isolamento | Encontro difícil, subchefe opcional conforme rota |
| 09 | Antecâmara de extração | Pausa, preparação, recompensa mínima de sobrevivência |
| 10 | Setor de extração | Chefe final, fuga e tela de conclusão |

Os nomes, objetivos e recompensas são propostas ajustáveis durante os testes. São dez ambientes no total, incluindo recepção e arena final, não dez mapas gigantes nem dez mais salas auxiliares. Protótipo inicial usa 01 + 02; validar terceiro ambiente para as duas saídas reais de 01, depois produzir os demais em lotes. A meta proposta é 6–8 salas visitadas por run, cerca de 15–30 minutos (hipótese de balanceamento), com replay para descobrir os caminhos descartados.

### Grafo autoral inicial proposto
- 01 -> 02 ou 03
- 02 -> 03, 04 ou 05
- 03 -> 05 ou 06
- 04 -> 05 ou 07
- 05 -> 07 ou 08
- 06 -> 07 ou 08
- 07 -> 08 ou 09
- 08 -> 09
- 09 -> 10
- 10 -> extração / resultado

Este desenho tem 20 caminhos dirigidos completos, comprimento de 6 a 8 ambientes e todos os dez IDs alcançáveis. Validação do desenho no planejamento, não teste do jogo. A direção numérica é crescente, sem revisita ou retorno. Confirmar coerência física dos conectores na produção; remover conexões impossíveis e validar novamente. Geradores e laboratório são opcionais: nenhum objetivo global deve exigir uma sala que possa ser ignorada; energia e evidências alternativas podem vir de terminais locais/itens de rota. Toda run deve poder atingir o chefe e concluir o capítulo. Chefes não dependem de loot raro ou chave aleatória.

### Expansão futura
RoomCatalog organiza chapter_id/room_id estáveis, versionados e independentes; ChapterDefinition contém entrada, grafo, terminal, regras e referências aos recursos. Capítulos adicionais usam o mesmo contrato e dependências compartilhadas, sem editar RoomManager, regras de save ou controlador para cada sala. A versão 1.0 inclui somente Quarentena. Não implementar capítulos vazios, botões bloqueados de conteúdo fictício, downloads externos ou geração massiva de assets antecipadamente. Adicionar novo capítulo somente quando solicitado após aprovação da base, podendo ser entregue em atualização de APK ou pacote offline, conforme necessidades verificadas.

## 3. Loop e regras de jogo
Iniciar run -> briefing/loadout -> entrar em sala -> explorar, combater ou cumprir objetivo -> coletar/gerenciar recursos -> visualizar alternativas e confirmar saída -> transição -> repetir -> chefe -> extração/resultado -> progresso permanente -> nova run.
- Tipos de sala: combate, defesa temporizada, perseguição, resgate, puzzle simples de energia/cartão, suprimentos, evento, secreta, segura, subchefe, chefe. Combate obrigatório somente quando indicado; fuga possível onde permitido.
- Saídas têm rótulos de categoria/risco/recompensa indicativa; portas trancadas exigem objetivo/energia/chave, sempre existe ao menos uma rota viável. Elevador de andar, escada, acesso técnico e emergência. Nunca revelar recompensa aleatória exata antes da escolha, salvo item visível. Confirmação breve em transição irreversível; sem saída acidental, sem repetição de recompensa.
- Inimigos comuns, corredores e brutos já têm regras experimentais; novos modelos próprios, IA de perseguição/emboscada, especializações e ataques telegrafados. Diretor regula orçamento de encontro e spawn seguro; sala não precisa ter cinco ondas. Limite dinâmico definido por medição e espaço; 8 ativos no protótipo atual, expandir só com testes. Boss com fases, padrões legíveis e janelas de vulnerabilidade.
- Arsenal inicial de testes atual (fuzil, pistola, espingarda, faca e granada) preservado durante migração. Campanha definitiva começa com faca ilimitada/pistola de munição limitada, outras armas obtidas por loot/objetivos; balancear dano e economia sem softlock. Inventário por slot, troca, recarga, colete, medkits, granadas, loot temporário; armas permanentes e desbloqueios por extração/recompensas raras; não vender vantagem. Novos modelos/poses de arma e granada pendentes.
- Economia compacta: recursos e consumíveis encontrados durante a run, recompensas e desbloqueios permanentes simples após conclusão. Inventário e progressão separados da run; tabelas configuráveis, proteção contra duplicação e nenhum grind obrigatório. Dinheiro, tokens, raridades avançadas, árvore de habilidades, comércio complexo e sistemas RPG extensos ficam como expansões opcionais, não bloqueiam 1.0. Derrota encerra run e preserva somente desbloqueios legitimamente conquistados; continuar após sair do app não equivale a ressuscitar.
- Interface 1.0: menu continuar/nova partida/configurações, briefing curto, HUD de vida/colete/munição/arma/granada, analógicos independentes, ação contextual, objetivo, escolha de saída com risco, transição, pausa, resultados, inventário simples e desbloqueios. Não poluir tela; controles configuráveis e áreas seguras. Seletor de capítulos e telas de melhorias avançadas somente quando houver conteúdo real.

## 4. Arquitetura modular
GameRoot persistente:
- RunState: estado serializável, seed, versão de schema, capítulo, nó atual, rota escolhida, flags, inventário, vida/colete, recompensas concedidas. ProfileSave separado para progresso permanente. Nunca guardar Node/Resource no save.
- CampaignDirector: interpreta ChapterDefinition com grafo DAG autoral, valida alcance, entradas/saídas, requisitos de chaves, duração, variedade e boss atingível; catálogo data-driven; RNG separado de IA/loot. Não exigir geração procedural de topologia no lançamento: aleatoriedade de loot, encontros e eventos já oferece replay. Suportar topologias futuras sem refatorar o motor.
- RoomManager: máquina de estados IDLE/ACTIVE/CHOICE/TRANSITION/LOAD_ERROR; solicitação única, bloqueio de input e interação, snapshot, checkpoint transacional, carregar recurso selecionado com ResourceLoader.load_threaded_request, consultar status, instanciar somente na thread principal após sucesso, limpar sala antiga, registrar destino e liberar input. Tratar falha com retry/retorno ao checkpoint válido sem avançar estado; não registrar duas vezes ou perder dados. Durante fade pode haver dois recursos em memória, nunca duas simulações de sala. Em aparelhos com pouca memória, descarregar anterior antes de carregar com fallback de checkpoint. Não pré-carregar todas as saídas.
- RoomCatalog/RoomDefinition: id estável, capítulo, tipo, seed/variantes, caminho PackedScene, manifest, bounds, entradas/saídas com socket, tags, requisitos, encounter, objetivos, loot, iluminação, trilha, orçamento de memória. Dados validados antes de exportar. Grafo armazena somente metadados leves.
- RoomRoot: mundo local, piso/oclusores/móveis, colisão, nav, spawns, alvos/objetivos, triggers, luz/áudio, loot, saída. Encontra entrada compatível, reposiciona jogador e câmera e reseta interpolação. Propriedade de nodes e referências explicitada.
- PlayerController, CameraRig, Combat/Arsenal, HUD, áudio global e inventário persistentes; dependências injetadas para contexto da sala; projetar APIs claras para bind/unbind de sala. EncounterDirector/Navigation/Physics/Effects locais; soltar sinais, timers, callbacks, recursos locais. Separar áudio global/contextual. Granadas/projéteis e efeitos não atravessam salas.
- ArtRegistry/cache com referências compartilhadas de ator/props comuns, escopo local dos atlas de sala, orçamento LRU somente se medições justificarem. Não pré-carregar todos os cenários; eliminar referências fortes órfãs; ResourceLoader cache não é sinônimo de memória imediatamente liberada.
- CheckpointStore: dois slots/backup, escrita temporária e rename quando seguro, checksum e schema versionado, save validado antes de promover; salvar antes/depois de transição com id de transação, recuperar estado consistente após kill do processo/pausa. Migração de saves existentes onde aplicável; sem apagar dados do usuário. Evitar duplicação/inflação de loot.
- Telemetria local de diagnóstico opt-in, sem servidor, sem dados pessoais. Exportar relatório simples de FPS/tempo de frame, picos de transição, memória, nós vivos, corpos, draw calls, recálculos IA, mortes/spawns. Sem readback contínuo ou logs por frame em release.

### Fluxo de transição
1. Objetivo concluído ou saída liberada -> portas elegíveis.
2. Escolher e confirmar -> travar escolhas concorrentes.
3. Snapshot consistente, gravar intenção no checkpoint; fade/estado de carregamento.
4. Validar destino e carregar apenas recurso escolhido, verificar status antes de load_threaded_get; sem acesso à SceneTree a partir de worker.
5. Desativar IA/física/efeitos da antiga, desligar sinais e liberar sala/referências; instalar nova no ponto correto, vincular contexto.
6. Confirmar estado e checkpoint novo; reativar controles e renderizar. Falha -> tela de erro recuperável/checkpoint anterior, não perda de recursos.
7. Proibir retorno pelo grafo, bloquear entrada de origem, sem dupla recompensa.

### Validação procedural
DAG com profundidade crescente, caminhos sem ciclo, nós acessíveis, pelo menos uma saída válida de cada nó não terminal, nenhum requisito impossível, boss/extração atingíveis, limites de percurso, pools sem duplicação de id na mesma run, entrada/saída compatível; fallback determinístico se geração falhar. Enumerar todos os caminhos do grafo autoral no CI e testar >=1000 seeds de loot/encontros/eventos, incluindo extremos de chave/vida/arma/loot; se futuramente variar topologia, validar também cada grafo gerado. Manter regras em dados e validar schemas/ids/referências.

## 5. Arte, performance e áudio
- Master library: props/decals, materiais/paletas, portas e conectores, módulos arquitetônicos, rigs, câmera, pivôs e unidade de escala; fonte Blender, licença, hash e proveniência. Composição autoral distinta para cada sala, variações com objetos/iluminação/loot, sem mosaicos genéricos. Render por sala com cache por hash de inputs; thumbnails e manifests espaciais; aprovação visual antes de integração. Não duplicar atlas globais entre salas.
- Preservar 4032 quadros/480 atlas do operador, 432 quadros/80 atlas do infectado; orçamento e importação de texturas medidos. Novas variantes com atlas originais por família e armas com poses próprias; recorte lossless, alpha, pivô e escala coerentes, prova visual. Compressão ETC2/ASTC ou alternativa somente após comparação de qualidade/memória e testes em dispositivo. Sem reduzir resolução ou efeitos arbitrariamente.
- Medir OpenGL Compatibility atual e Mobile Vulkan em hardware real antes de mudar padrão; perfis opcionais não comprometem Ultra. Batch sprites, evitar overdraw, cache compartilhado, culling, orçamento IA por tick, paths escalonados, efeitos e cadáveres limitados, física simplificada por footprint e sem simular salas inativas. Não alterar ticks ou caps sem perfil.
- Áudio original/licenciado, passos e ambiência por ambiente, reverb/transição, efeitos distintos, mixer e volume; reutilizar vozes e limitar simultâneas.
- Metas iniciais de aceitação (calibrar com benchmark): 60 FPS = 16,67 ms por frame, p95 próximo de 16,67 ms, 1% low >=45 FPS no aparelho de referência em combate representativo; 30 min de sessão térmica; transição alvo <=2 s no aparelho de referência sem congelamento de interface; 50 transições em loop de teste sem crescimento monotônico de nós/recursos/memória pós-aquecimento; medir PSS/RSS real e memória de texturas antes de fixar teto em MB; ausência de OOM/ANR/crash. 64–100 inimigos é teste de estresse futuro, não mínimo obrigatório por sala. Se meta falhar, identificar gargalo e ajustar arquitetura antes de produzir mais conteúdo. Tamanho de instalação e tempo de CI serão orçados para as dez salas reais; medir incremento por ambiente. Preparar estrutura de conteúdo modular para expansões futuras somente quando forem necessárias, sem dependência de internet durante gameplay.

## 6. Roadmap enxuto de execução com gates
| Marco proposto | Entrega | Critério obrigatório |
|---|---|---|
| 0.0.16 | RoomDefinition/Catalog, RunState, GameRoot/RoomManager, recepção + triagem (2 salas) | Transição real irreversível, vida e munição preservadas, câmera/controles corretos, uma sala ativa, APK aprovado |
| 0.0.17 | Terceira sala (farmácia) e grafo com duas saídas funcionais da recepção | Escolha de rota, sem retorno, nenhuma porta fictícia, validação do grafo, destinos reais |
| 0.0.18 | Checkpoint, recuperação de transição e dados | Pausa, kill/relaunch, erro de carga, sem duplicação, upgrade preserva dados |
| 0.0.19 | Perfil de memória e desempenho, validação de transições repetidas | 50 transições, sem crescimento monotônico, métricas no aparelho; ajustar antes de expandir |
| 0.0.20 | Segurança e geradores (5 salas no total), encontros e objetivos | Rotas funcionais, objetivos locais, qualidade de arte coerente |
| 0.0.21 | Enfermaria e laboratório (7 salas no total) | Variedade de combate/exploração, loot e saídas coerentes |
| 0.0.22 | Isolamento, antecâmara e setor de extração (10 salas no total) | Capítulo inteiro concluível, chefe, extração, todas as rotas válidas, nenhum ambiente de demonstração adicional |
| 0.1.x | Acabamento de gameplay necessário: armas/poses, três famílias de infectados com arte própria, boss, loot, colete, inventário simples, HUD, menus e áudio | Partida completa sem sistemas quebrados, sem conteúdo placeholder; balanceamento e aprovação visual |
| 0.2.x | Polimento e testes Android | 30 min de teste térmico, perfis CPU/GPU/memória, checkpoints, estabilidade, acessibilidade e regressões |
| 1.0 | Lançamento do jogo completo: um capítulo, dez salas, um chefe final | Todas as dez salas revisadas, campanha concluível, APK testado e aprovado pelo jogador |
| Pós-1.0 | Expansões opcionais (sem número de capítulos, salas ou prazo pré-fixado) | Nova decisão do usuário, orçamento de recursos, contrato de conteúdo e testes de regressão |

Números de versão são marcos organizacionais ajustáveis. Uma versão pode ser dividida em correções. Não expandir escopo para adiar o lançamento. Multiplayer, Play Store, modo infinito, conteúdo de RPG avançado, novos capítulos e monetização não são pré-requisitos da 1.0 offline.

## 7. Entrega e CI
- Main como fonte oficial; mudanças pequenas, commits identificados; nunca substituir todo o projeto. Preservar histórico, package ID e assinatura; versionCode crescente apenas em nova versão, sem downgrade.
- Gates rápidos antes de render: configuração, parse GDScript individual, schemas/grafo, Python/YAML, fontes/assets/licenças, teste de rotas/estados. Smoke render antes de lote; caches de cenário por sala e atores separados; não invalidar atlas aprovados por alteração de docs/combate.
- Testes headless de movimento, multitoque, física, mira, combate, armas, hordas, save, transição, spawn, vitória/derrota. Casos de portas bloqueadas, múltiplo toque, falha de load, retorno proibido, memória, cancelamento, ausência de sinais órfãos. Validação de assets e inclusão no APK. Emulador: instalação limpa, upgrade com dados, abertura, framebuffer em paisagem e transição real. Testar dispositivo físico com diagnóstico e feedback do usuário; emulador não garante FPS real.
- Preservar release anterior, APK candidato separado, assinatura/manifesto/hash, artefato aprovado e publicação de release. Link direto do APK somente confirmado após CI verde, com link do run. Se falhar, analisar logs e corrigir a causa; não dispensar gates nem afirmar zero falhas. Notificação automática por automação quando solicitada. Docs-only não exigem gerar APK idêntico.
- Riscos: custo de produção das dez salas com padrão visual homogêneo, memória de atlas compartilhados, spikes na troca, tamanho de APK, incompatibilidade de conectores, balanceamento de progressão sem retorno, assinatura em cache e dependências externas. Mitigação: protótipo, validação automática, benchmarks, conteúdo modular, caches e chaves seguras, entregas por lotes.

## 8. Referências técnicas
Godot 4.6 ResourceLoader: https://docs.godotengine.org/en/4.6/classes/class_resourceloader.html
Resource e cache: https://docs.godotengine.org/en/4.6/classes/class_resource.html
Performance: https://docs.godotengine.org/en/4.6/classes/class_performance.html
Debugger/Profiler: https://docs.godotengine.org/en/4.6/tutorials/scripting/debug/debugger_panel.html
Background loading: https://docs.godotengine.org/pt-br/4.x/tutorials/io/background_loading.html

## 9. Registro de decisão
11/12/2026, revisão 3: Filipe reduziu o escopo para um jogo menor, completo e expansível, com um capítulo de dez salas. A antiga meta de seis capítulos e 260 salas fica revogada; não é backlog de lançamento nem compromisso futuro. Permanecem salas independentes, múltiplas saídas quando viáveis, progressão irreversível, arte 2.5D e arquitetura modular. A base 0.0.15 foi aprovada pelo CI #257. Próximo trabalho: 0.0.16, fundação do Room Manager e primeira transição funcional de recepção para triagem. Grafo, nomes, duração, objetivos, recompensas e versões posteriores são propostas técnicas ajustáveis. Este commit altera somente documentação; nenhum sistema atual foi removido ou APK novo gerado.

### Registro de implementação — 0.0.16
Fundação do Room Manager e segunda sala de triagem implementadas no código; apenas recepção e triagem publicadas no catálogo. Gate pendente no CI: render independente, teste de transição, APK assinado, instalação e regressões. Checkpoint em disco e múltiplas rotas reais continuam reservados às versões 0.0.18 e 0.0.17, respectivamente.

### Registro de implementação — 0.0.17
0.0.16 aprovada (CI #259). Terceira sala farmácia e duas alternativas reais no acesso ao corredor da recepção implementadas, com confirmação, cancelamento e recompensa médica única por run. Não são duas portas físicas separadas nesta etapa; escolha de ramal do corredor pela interface. Triagem e farmácia são terminais temporários do protótipo, não do grafo final. Próximo gate: CI 0.0.17; após aprovação, checkpoint persistente (0.0.18).

### Registro de implementação — 0.0.18
0.0.17 aprovada (CI #260). Checkpoint em disco com duas gerações verificadas, validação de dados, recuperação de partida no último ponto seguro, transição durável, recompensa e derrota persistentes implementados. Interrupção anterior ao commit do destino recupera a origem concluída; posterior recupera o destino. Combate em andamento reinicia no checkpoint, sem snapshot completo de inimigos. Próxima etapa condicionada ao CI: 0.0.19, medição de memória/FPS e transições repetidas.

### Registro de implementação — 0.0.20 (marcos 0.0.19 e 0.0.20 consolidados)
Entrega maior a pedido de Filipe: cinco salas reais, quatro rotas até geradores, saídas intermediárias, colete persistente, objetivo de energia e diagnóstico local. Teste de 50 substituições locais de ambiente, não benchmark completo de aparelho. Segurança e geradores com render independente. VersionCode 20 (19 consolidada, sem APK separado). CI e revisão visual pendentes; FPS físico permanece não medido. Próximo lote após aprovação: enfermaria e laboratório, mantendo escopo de um capítulo/dez salas.

### 11/12/2026 — Desenvolvimento em lotes
Manter main e o último APK aprovado. CI rápido por alteração, release completo apenas por marco deliberado, sem cancelar compilações de release. Ver docs/DESENVOLVIMENTO_RAPIDO.md. Próximo lote de gameplay segue reconstrução dos infectados e migração de mapas; não exigir APK a cada commit.

### 11/12/2026 — Protocolo de teste solicitado
Sempre iniciar nova campanha ao abrir processo Android debug, limpeza restrita aos dois slots e temporários, sem conta online. Salvamento normal durante sessão e builds futuras sem flag de teste. Hordas automáticas por chegada (2 s após setores carregados), inclusive defesa de energia/evidências; preservar escolhas irreversíveis, recompensa e vida. Câmera 0.66, novos controles e skin militar. Não executar novo APK por commit intermediário.

### Reconstrução visual após 0.0.34
Todos os sete setores atuais em escala macro; operador Omega V4 e seis infectados com modelos novos, mesmos contratos de combate. Manter lançamento em lote único 0.0.35 após gates de arte e Android. Próximas três salas continuam pendentes.
