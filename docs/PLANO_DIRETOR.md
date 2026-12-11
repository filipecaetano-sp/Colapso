# COLAPSO — Plano diretor oficial: Protocolo Zero
**Revisão 2 | 11/12/2026 | Direção aprovada por Filipe**
Base: 0.0.15, commit 05dea5a3563b75663b4f69e21b551172665307b6, CI #257 concluído com sucesso. Este documento substitui as prioridades de mapa contínuo, cópia de estrutura SAS4, duração antiga da missão e ordem de expansão do roadmap anterior. O histórico técnico continua válido. Nenhuma reinicialização do projeto.

## 1. Visão e decisões
Survival horror 2.5D, action roguelike, exploração, RPG e combate twin-stick. A campanha Protocolo Zero acompanha a Divisão Ômega investigando Projeto Gênesis, GEN-X e Diretoria Atlas. O mundo caiu. A missão continua. Identidade militar terrestre, sombria, semirrealista; assets originais ou licenciados. SAS4 é referência secundária de combate, não de estrutura. Godot 4.6/GDScript, física 2D, Blender pré-renderizado, Android horizontal, offline single-player. Sem anúncios, compras, login ou multiplayer nesta fase. Preservar todos os sistemas atuais da reconstrução, assinatura e ID do APK; jamais restaurar código ou assets do projeto legado apagado.

### Regras obrigatórias
- Ambientes independentes, detalhados, com 2–4 saídas alternativas quando fizer sentido; entrada, boss, transições especiais podem ter uma ou nenhuma.
- Escolha irreversível: ao confirmar a saída, avançar para outro nó; não é possível regressar nem revisitar sala da mesma run. Não carregar/instanciar todas as alternativas. Não apresentar portas falsas nem obrigar todo ambiente a ter combate.
- Um ambiente plenamente ativo de cada vez. Estado do operador, arsenal, munições, vida, colete, itens, dinheiro, habilidades, objetivos e progressão transferidos. Sem reset indevido de recursos na transição.
- Rota semiprocedural com seed, conexões coerentes com o espaço físico, entradas e saídas compatíveis. Alternativas podem convergir, sem ciclos. Todas as rotas precisam permitir conclusão. Não confundir salas do catálogo com visitadas na run.
- Manter qualidade de arte e fluidez do operador (48 direções); 60 FPS alvo, não garantia. Medir CPU/GPU/memória no aparelho; não substituir perfil por promessa nem reduzir gráficos silenciosamente.
- Reaproveitar biblioteca mestre, colisões, iluminação, movimentação, combate, IA e testes; adaptar em etapas pequenas. Não produzir centenas de cenários antes da fundação aprovada.

## 2. Escopo da campanha
| Capítulo | Ambiente | Catálogo de salas | Chefia proposta |
|---|---|---:|---|
| 1 — Quarentena | Hospital | 30 | Infectado de contenção |
| 2 — Profundezas | Complexo subterrâneo | 35 | Mutação adaptada ao subsolo |
| 3 — Ruínas | Cidade abandonada | 40 | Predador urbano |
| 4 — Cerco | Instalação militar | 45 | Colosso blindado |
| 5 — Gênesis | Pesquisa biológica | 50 | Protótipo experimental |
| 6 — Colapso | Zona de contenção final | 60 | Entidade GEN-X |
| Total | | 260 | 6 chefes principais |
Nomes, chefes e detalhes narrativos são propostas de design ajustáveis. Metas de longo prazo, não conteúdo existente. Primeiro capítulo: protótipo com 7 ambientes autorais (recepção existente, enfermaria, arsenal, laboratório, geradores, depósito/subsolo, saída/elevador); depois ampliar a 30. Rota típica de 15–20 salas em capítulo de 30; 30–60 min por capítulo como hipótese de balanceamento. Outros capítulos ajustar rota conforme duração real. Salas disponíveis por capítulo são catálogo, não obrigação de visitar tudo; caminhos descartados só voltam em outra run. Campanha pode ser retomada por checkpoint na fronteira de salas.

### Capítulo 1: catálogo proposto de 30 salas (sem duplicação)
Entrada 1: recepção. Combate 12: triagem, emergência, enfermaria norte, enfermaria sul, UTI, isolamento, centro cirúrgico, corredores de quarentena, estacionamento, lavanderia industrial, descontaminação, necrotério. Exploração/eventos 6: administração, arquivo clínico, radiologia, laboratório diagnóstico, geradores, tratamento de resíduos. Suprimentos 4: farmácia, arsenal de segurança, almoxarifado, enfermaria segura. Secretas 3: sala blindada, manutenção oculta, arquivo Gênesis. Subchefes 3: bloco infeccioso, ambulâncias em contenção, câmara de isolamento. Final 1: setor de extração (chefe e saída integrados). Nomes e encaixes podem mudar sem alterar a contagem alvo. O protótipo de sete usa equivalentes no catálogo; elevador/saída pode ser conector de transição, não sala extra. Portas/elevadores/escadas compatíveis; rotas não representam mapa contínuo nem teletransporte incoerente.

## 3. Loop e regras de jogo
Iniciar run -> briefing/loadout -> entrar em sala -> explorar, combater ou cumprir objetivo -> coletar/gerenciar recursos -> visualizar alternativas e confirmar saída -> transição -> repetir -> chefe -> extração/resultado -> progresso permanente -> nova run.
- Tipos de sala: combate, defesa temporizada, perseguição, resgate, puzzle simples de energia/cartão, suprimentos, evento, secreta, segura, subchefe, chefe. Combate obrigatório somente quando indicado; fuga possível onde permitido.
- Saídas têm rótulos de categoria/risco/recompensa indicativa; portas trancadas exigem objetivo/energia/chave, sempre existe ao menos uma rota viável. Elevador de andar, escada, acesso técnico e emergência. Nunca revelar recompensa aleatória exata antes da escolha, salvo item visível. Confirmação breve em transição irreversível; sem saída acidental, sem repetição de recompensa.
- Inimigos comuns, corredores e brutos já têm regras experimentais; novos modelos próprios, IA de perseguição/emboscada, especializações e ataques telegrafados. Diretor regula orçamento de encontro e spawn seguro; sala não precisa ter cinco ondas. Limite dinâmico definido por medição e espaço; 8 ativos no protótipo atual, expandir só com testes. Boss com fases, padrões legíveis e janelas de vulnerabilidade.
- Arsenal inicial de testes atual (fuzil, pistola, espingarda, faca e granada) preservado durante migração. Campanha definitiva começa com faca ilimitada/pistola de munição limitada, outras armas obtidas por loot/objetivos; balancear dano e economia sem softlock. Inventário por slot, troca, recarga, colete, medkits, granadas, loot temporário; armas permanentes e desbloqueios por extração/recompensas raras; não vender vantagem. Novos modelos/poses de arma e granada pendentes.
- Economia: dinheiro de combate/objetivos, tokens raros, upgrades de armas/equipamentos, melhorias entre salas seguras; tabelas de loot e raridade configuráveis, proteção contra duplicação; nenhum grind obrigatório. Progressão permanente separada da run, XP/nível, habilidades e desbloqueios horizontais. Derrota encerra run e preserva apenas progresso permanente legitimamente conquistado; continuar após sair do app não equivale a ressuscitar.
- Interface: menu continuar/nova campanha/configurações, briefing, HUD de vida/colete/munição/arma/granada, analógicos independentes, ação contextual, indicador de objetivo, escolha de saída com risco, transição, pausa, acessibilidade, resultados, inventário, capítulos e melhorias. Não poluir tela; controles configuráveis e áreas seguras.

## 4. Arquitetura modular
GameRoot persistente:
- RunState: estado serializável, seed, versão de schema, capítulo, nó atual, rota escolhida, flags, inventário, vida/colete, recompensas concedidas. ProfileSave separado para progresso permanente. Nunca guardar Node/Resource no save.
- CampaignDirector: gera DAG por camadas, valida alcance, entradas/saídas, requisitos de chaves, duração, variedade, boss atingível; catálogo data-driven; RNG separado de IA/loot.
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
DAG com profundidade crescente, caminhos sem ciclo, nós acessíveis, pelo menos uma saída válida de cada nó não terminal, nenhum requisito impossível, boss/extração atingíveis, limites de percurso, pools sem duplicação de id na mesma run, entrada/saída compatível; fallback determinístico se geração falhar. Testar >=1000 seeds no CI e extremos de chave/vida/arma/loot. Manter regras em dados e validar schemas/ids/referências.

## 5. Arte, performance e áudio
- Master library: props/decals, materiais/paletas, portas e conectores, módulos arquitetônicos, rigs, câmera, pivôs e unidade de escala; fonte Blender, licença, hash e proveniência. Composição autoral distinta para cada sala, variações com objetos/iluminação/loot, sem mosaicos genéricos. Render por sala com cache por hash de inputs; thumbnails e manifests espaciais; aprovação visual antes de integração. Não duplicar atlas globais entre salas.
- Preservar 4032 quadros/480 atlas do operador, 432 quadros/80 atlas do infectado; orçamento e importação de texturas medidos. Novas variantes com atlas originais por família e armas com poses próprias; recorte lossless, alpha, pivô e escala coerentes, prova visual. Compressão ETC2/ASTC ou alternativa somente após comparação de qualidade/memória e testes em dispositivo. Sem reduzir resolução ou efeitos arbitrariamente.
- Medir OpenGL Compatibility atual e Mobile Vulkan em hardware real antes de mudar padrão; perfis opcionais não comprometem Ultra. Batch sprites, evitar overdraw, cache compartilhado, culling, orçamento IA por tick, paths escalonados, efeitos e cadáveres limitados, física simplificada por footprint e sem simular salas inativas. Não alterar ticks ou caps sem perfil.
- Áudio original/licenciado, passos e ambiência por ambiente, reverb/transição, efeitos distintos, mixer e volume; reutilizar vozes e limitar simultâneas.
- Metas iniciais de aceitação (calibrar com benchmark): 60 FPS = 16,67 ms por frame, p95 próximo de 16,67 ms, 1% low >=45 FPS no aparelho de referência em combate representativo; 30 min de sessão térmica; transição alvo <=2 s no aparelho de referência sem congelamento de interface; 50 transições em loop de teste sem crescimento monotônico de nós/recursos/memória pós-aquecimento; medir PSS/RSS real e memória de texturas antes de fixar teto em MB; ausência de OOM/ANR/crash. 64–100 inimigos é teste de estresse futuro, não mínimo obrigatório por sala. Se meta falhar, identificar gargalo e ajustar arquitetura antes de produzir mais conteúdo. Tamanho de instalação e tempo de CI serão orçados: 260 ambientes distintos podem tornar APK muito grande; estudar divisão de conteúdo opcional/expansões offline quando necessário, sem dependência de internet durante gameplay.

## 6. Roadmap de execução com gates
| Marco proposto | Entrega | Critério obrigatório |
|---|---|---|
| 0.0.16 | Fundação RoomDefinition/Catalog, RunState, GameRoot/RoomManager, recepção e segunda sala real de teste com saída funcional | Transição irreversível, mesma vida e munição, controles e câmera corretos, uma sala simulada, APK testado |
| 0.0.17 | Grafo ramificado com pelo menos duas escolhas distintas reais e dados de entradas/saídas | Seeds determinísticas, sem ciclo/beco sem saída, destinos reais, retorno impossível |
| 0.0.18 | Save/checkpoint e recuperação de transição | Pausa, kill/relaunch, erro de carga, ausência de duplicação, upgrade preserva dados |
| 0.0.19 | Orçamento de recursos e benchmark | 50 transições, ausência de vazamento progressivo, métricas no aparelho, comparativo renderizador se viável |
| 0.0.20–0.0.22 | Sete ambientes protótipo autorais, objetivos, recompensas, distribuição de inimigos, saída/boss experimental | Rota jogável começo-fim, rotas alternativas, revisão visual/física |
| 0.1.x | Conteúdo, IA e modelos exclusivos, armas/poses, loot, colete, inventário, boss, menus e áudio, balanceamento | Sistema completo no protótipo; aprovação do jogador e perfil em combate |
| 0.2.x | Produção incremental do capítulo 1 em lotes, catálogo completo 30 | 15–20 ambientes visitados por run como alvo, rotas alternativas, boss e extração, qualidade homogênea |
| 0.3.x | Polimento capítulo 1 e closed testing Android | Testes de 30 minutos, acessibilidade, estabilidade, saves, desempenho e APK aprovado |
| 0.4.x–0.8.x | Capítulos 2–6 (35/40/45/50/60 ambientes), novos inimigos e chefes | Cada capítulo aprovado integralmente antes do próximo; economia de memória/armazenamento |
| 1.0 | Campanha completa, 260 salas de catálogo, publicação opcional | Campanha concluível, regressões, privacidade, licenças, assinatura de produção, políticas Android/loja e aprovação final |
Versões são estimativas organizacionais, podem ser divididas em mais commits/releases para correções. Não inventar datas. Cada fase depende de gate; interromper expansão se estabilidade/arte não aprovada. Multiplayer, Play Store, expansão de modos (infinito/desafios) e monetização, se desejados, são decisões posteriores, não pré-requisitos da campanha offline.

## 7. Entrega e CI
- Main como fonte oficial; mudanças pequenas, commits identificados; nunca substituir todo o projeto. Preservar histórico, package ID e assinatura; versionCode crescente apenas em nova versão, sem downgrade.
- Gates rápidos antes de render: configuração, parse GDScript individual, schemas/grafo, Python/YAML, fontes/assets/licenças, teste de rotas/estados. Smoke render antes de lote; caches de cenário por sala e atores separados; não invalidar atlas aprovados por alteração de docs/combate.
- Testes headless de movimento, multitoque, física, mira, combate, armas, hordas, save, transição, spawn, vitória/derrota. Casos de portas bloqueadas, múltiplo toque, falha de load, retorno proibido, memória, cancelamento, ausência de sinais órfãos. Validação de assets e inclusão no APK. Emulador: instalação limpa, upgrade com dados, abertura, framebuffer em paisagem e transição real. Testar dispositivo físico com diagnóstico e feedback do usuário; emulador não garante FPS real.
- Preservar release anterior, APK candidato separado, assinatura/manifesto/hash, artefato aprovado e publicação de release. Link direto do APK somente confirmado após CI verde, com link do run. Se falhar, analisar logs e corrigir a causa; não dispensar gates nem afirmar zero falhas. Notificação automática por automação quando solicitada. Docs-only não exigem gerar APK idêntico.
- Riscos: custo de produção de 260 salas, memória de atlas compartilhados, spikes na troca, tamanho de APK, incompatibilidade de conectores, balanceamento de progressão sem retorno, assinatura em cache e dependências externas. Mitigação: protótipo, validação automática, benchmarks, conteúdo modular, caches e chaves seguras, entregas por lotes.

## 8. Referências técnicas verificadas
Godot 4.6 ResourceLoader: https://docs.godotengine.org/en/4.6/classes/class_resourceloader.html
Resource e cache: https://docs.godotengine.org/en/4.6/classes/class_resource.html
Performance: https://docs.godotengine.org/en/4.6/classes/class_performance.html
Debugger/Profiler: https://docs.godotengine.org/en/4.6/tutorials/scripting/debug/debugger_panel.html
Background loading: https://docs.godotengine.org/pt-br/4.x/tutorials/io/background_loading.html

## 9. Registro de decisão
11/12/2026: Filipe aprovou salas independentes, múltiplas saídas e progressão sem retorno, seis capítulos com catálogo meta 260 salas; decidiu salvar plano completo. 0.0.15 aprovado pelo CI #257; nenhuma mudança de código neste commit de planejamento. Próximo trabalho: 0.0.16, fundação de Room Manager e primeira transição funcional. Quantidade de inimigos, recompensas, duração, nomes dos ambientes/chefes e números de versão além da 0.0.16 são parâmetros propostos, ajustáveis por teste, não requisitos rígidos. Direção não reverte sem nova decisão explícita.
