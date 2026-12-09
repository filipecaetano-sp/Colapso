# COLAPSO — roadmap do reinício
Referência de experiência: SAS: Zombie Assault 4. Código e arte originais, áudio licenciado.
## Entrega 0.1.0
- Base de combate twin-stick, 3 armas, 3 arquétipos, linha de visão, navegação e colisão.
- Uma missão com 3 setores conectados, objetivos, recarga e granadas, coleta, pausa e resultados.
- Arte SVG original provisória, HUD inicial e salvamento separado do antigo runner.
- Áudio por amostras licenciadas; gravações e mixagem finais pendentes.
## Entrega 0.2.0
- Animações de passos alternados, mira suave, recarga, ataque, impacto e morte.
- Caixas e barris destrutíveis, explosões em cadeia, partículas limitadas e cadáveres temporários.
- Texturas vetoriais originais de telhado, grama, concreto, botas e barris; iluminação dinâmica simples.
- Ambiência contínua e amostra CC0 dedicada à explosão; mixagem definitiva pendente.
- Testes automatizados adicionais de ataques, destruição e limpeza de efeitos.
## Entrega 0.3.0
- Seis interiores mobiliados com portas destrutíveis, caminhos recalculados e caches de equipamento.
- Capacete, colete e botas visíveis no personagem, com proteção e bônus de velocidade das botas.
- Desbloqueio de equipamentos após extração bem-sucedida e seleção persistente no menu. Equipamentos anteriores preservados em caso de derrota.
- Variações de passada por arquétipo e transição de iluminação interior/exterior.
- Testes adicionais de acesso, coleta única, defesa, derrota e seleção de equipamento.
- Substituição de texturas de luz geradas em runtime por recurso compartilhado importado; verificar limpeza na compilação.
## Entrega 0.4.0
- Arsenal dedicado com cartões, ícones, raridade, estatísticas efetivas, arma inicial, melhoria e seleção de armaduras.
- Seis caixas de armas na missão; raridades comum a lendária, com armas recuperadas a partir de incomum. Guardar melhor raridade após extração; converter outras em peças independentemente da ordem de coleta.
- Cinco níveis de aprimoramento por arma, com débito de dinheiro e peças, validação de índices e limite de nível. Derrota mantém recursos já possuídos, mas não guarda novos equipamentos.
- Sprites de corpo e cabeça de infectados a 512 px, braços modulares animados, clarão de disparo texturizado e interrupção da pose ao receber stagger. Arte original vetorial provisória, não raster pré-renderizada.
- Duas amostras adicionais CC0 de manuseio de airsoft (SpringySpringo, OpenGameArt), como aproximações de recarga de SMG e escopeta, com proveniência registrada no build.
- Testes de raridade, coleta única, proteção contra melhorias sem recursos, conversão de duplicatas e persistência entre missões.
## Entrega 0.5.0
- Cuspidor com projéteis de velocidade finita, colisão contínua por raycast, cobertura por paredes e limite de 32 projéteis. Investidor com preparação de 0,72 s, corrida comprometida e possibilidade de interrupção.
- Câmera com antecipação de movimento e mira limitada a 86 px e retorno suave; HUD com vida numérica, arma separada da munição, barra de recarga e mapa tático.
- Controles preservam arrastos já capturados quando atravessam elementos da interface.
- Soldado e armas redesenhados, dois novos infectados com silhuetas próprias, marcas de desgaste, bueiros e iluminação preservada. Sprites originais em SVG ainda provisórios, não arte raster final.
- Testes de projéteis, cobertura, antecipação, interrupção de investida, limites e HUD, além de regressão das versões anteriores.
- Corrigidos nomes de dois arquivos CC0 no importador, que impediram o primeiro build 0.4.0; segunda compilação 43 aprovada.
## Entrega 0.6.0
- Auditoria direta do APK de referência, com lacunas explícitas em docs/SAS4_FIDELITY_AUDIT.md.
- Mapa de 3600×1440 (12,5% maior que 0.5.0), portas interativas de 0,55 s com colisão até abertura e atualização da navegação.
- Missão alternativa de VIP com liberação, escolta, vida e condição de extração, e modo infinito com ondas, adaptação limitada de cadência e escalonamento de ameaça.
- Token por três ondas concluídas; opção de reviver uma vez por partida, com consumo persistente. Recorde de ondas e menu de modos.
- Infectados protegido e inchado, com sprites provisórios derivados de arte própria. Som de abertura e loop interior CC0, transição sonora com exterior.
- Regressão de projéteis 0.5.0 corrigida e build 45 aprovado. Novos testes de objetivos, portas, ondas e tokens; 0.6.0 pendente de CI.
## Entrega 0.7.0
- 0.6.0 validada no build 48 após corrigir nome da amostra interna e variável duplicada do teste; 22 clipes importados e todos os testes aprovados. Aviso gráfico de dois recursos ainda em uso ao sair permanece aberto.
- Importação de asfalto raster CC0 e animações CC0 de infectados em 3 estados, até 24 quadros, com validação, fallback original e proveniência. Importação e orientação ainda pendentes de verificação visual/CI.
- Restabelecimento de energia: eliminação de inimigos e interação com gerador para liberar cada setor. Recuperação de vacina: coleta obrigatória e extração antes de prazo de 90s. Menu com cinco modos e mapa tático de objetivos.
- Chuva em duas missões, mistura de 3 loops ambientais, gemidos posicionais durante combate, fade ao entrar em interiores e pausa integrada.
- Testes de objetivos, prazo, chuva, pausa e regressão. Sem novas regiões; mesma geometria de 3600×1440.
## Entrega 0.8.0
- 0.7.0 aprovada no build 49; 25 recursos raster e 22 clipes importados, todos os testes e renderização aprovados, sem aviso de recursos em uso nos registros filtrados.
- Pipeline opcional de 118 quadros do Animated Top Down Survivor Player (Riley Gombart, CC BY 3.0): 3 categorias de arma × idle/move/shoot/reload, pés walk/run. Integração com animações e armaduras; rifle visual é aproximação do SMG. Verificar pivôs, orientação, escala e estética. Créditos no jogo; alterações registradas.
- Materiais Concrete007 e Concrete031 de ambientCG e previews de perfil do pacote 2D Guns (Kay Lousberg, CC0), com fallback; validação de importação pendente.
- Sons opcionais de clique vazio e gravação alternativa de arma longa CC0. Não representam gravação específica de SMG; mixagem ainda provisória.
- Operação principal: gatilhos por proximidade, 3 emboscadas com composição e cadência definidas, terminais interativos após combate, mapa tático e extração. Mantém os cinco modos anteriores e mesma geometria.
- Teste de gatilho, composição, terminal e troca de setor, sem simular aprovação de playthrough real. Testes anteriores preservados.
- Pacotes Sova Digital e Sonniss permanecem candidatos não importados: verificar arquivos, licença e aquisição; não redistribuir brutos. Poly Haven é alternativa a ambientCG. Quiver MIT permanece referência técnica, não foi copiado código. Modelos Flat Guns West ainda exigem renderização e comparação visual.
## Entrega 0.8.1 — correção do importador
- Build #50 da 0.8.0 aprovado: 24 sons CC0, 30 recursos raster, regressões, render 1280×720 e assinatura do APK. O sobrevivente não foi importado, apesar de o build concluir. APK de referência: https://github.com/filipecaetano-sp/Colapso/releases/download/dev-0.8.0-47709250985/Colapso-debug.apk
- Fonte oficial do autor confirma nome exibido Top_Down_Survivor.zip e link real Top_Down_Survivor_2.zip em https://lpc.opengameart.org/content/animated-top-down-survivor-player (CC BY 3.0).
- Localizador aceita sufixos numéricos, usa segunda página oficial como alternativa, valida licença e ZIP. CI bloqueia publicação sem 118 frames e 14 sequências efetivamente carregadas; captura real confirma o caminho ativo. Manifesto de proveniência visual também será publicado.
- 0.8.1 aguarda compilação; não considerar animação, orientação, qualidade visual ou desempenho no Android aprovados antes da validação correspondente.
## Entrega 0.9.0 — movimento e combate
- 0.8.1 validada no build #51 (47710628451): 148 recursos raster, 14 sequências/118 texturas do sobrevivente, 24 sons, captura real e APK assinado. Sem fallback de arte registrado.
- Importação de 17 quadros adicionais para pés em repouso e deslocamentos laterais; animação de marcha para trás invertida. 17 sequências/135 frames exigidos no CI. Ajustes de orientação e proporções ainda requerem inspeção visual.
- Operação: spawns a pelo menos 240 px, em células livres e com rota, sem sobreposição imediata com infectados; preferência alternada de lados e cobertura. Tentativa bloqueada não consome a vaga; reposição de granada no terminal. Cadência de grupos ligeiramente mais espaçada.
- Seis das 16 vozes sonoras reservadas para disparos e recargas; gemidos, passos e impactos de baixa prioridade não interrompem feedback de armas. Mixagem perceptual ainda não testada.
- Testes de seleção direcional, carregamento de texturas e distância/célula de spawn. CI pendente; não equivale a playthrough completo ou teste em aparelho.
## Entrega 0.10.0 — revisão de fidelidade
- 0.9.0 aprovada no build #53, APK publicado.
- Reinspeção do APK 2.2.2 fornecido: atlas player.png 848×652, front_end.png 1756×1244, ria_weapons_previews.png 832×820, cars.png 912×768 e minimapRoadblock.png 1004×708; HUD usa atlas 972×952. Referência tem armas em camadas, carros texturizados, mapas não uniformes, paleta industrial escura e acentos vermelhos/azuis. Nenhum arquivo proprietário foi incorporado.
- Operação original com três ambientes diferentes, mantendo gates e progressão; obstáculos e cobertura variam. As outras cinco missões mantêm geometria anterior. Marcas de carga, isolamento e desgaste originais.
- HUD de combate com vida vermelha, painéis escuros, botões industriais e controles azul/vermelho. Menu corrige versão exibida. Chuva leve na operação.
- CI passa a testar rotas locais e a gerar três capturas distintas da operação. Validação pendente. Não afirmar paridade visual/sonora, nem desempenho em aparelho.
## Entrega 0.11.0 — sensação dos disparos
- Recuo, força de impacto, largura de traçante e comprimento visual do cano definidos por arma. Raycast permanece no centro do ator para não atravessar cobertura próxima.
- Projéteis de um disparo de escopeta resolvidos antes de aplicar dano, agregando impactos por alvo. Evita repetir efeitos e alterar colisão no meio do disparo.
- Stagger cumulativo com decaimento temporal; inimigos pesados requerem mais impacto. Efeitos direcionais, fumaça breve, traçantes com fade e limite existente de partículas.
- Infectados raster em morte preservam silhueta do sprite licenciado; deformação e deslocamento visual limitados, não animação de morte final nem ragdoll físico. Recuo visual no torso do jogador.
- Testes adicionais de traçante, recuo e impacto cumulativo. CI não cancela build em andamento quando uma nova alteração chega. Validar compilação, sensação e performance em Android antes de considerar paridade.
## Entrega 0.12.0 — comportamento das hordas
- Coordenador leve atualizado a 8 Hz com até 32 infectados existentes; separação limitada entre vizinhos, sem novos sistemas de colisão.
- Caminhantes e corredores buscam aproximação alternada pelas laterais, com maior deslocamento nos corredores; pesados e especiais preservam os próprios padrões de ataque.
- Recalcular rota quando o alvo muda; perseguir diretamente perto do alvo apenas se houver linha de visão. Quando a rota é impossível, aguardar e tentar novamente em vez de empurrar indefinidamente contra parede.
- Aceleração limitada e detecção de bloqueio por movimento efetivo; manter alvo comprometido durante preparação/arrancada, inclusive no resgate de VIP.
- Testes de separação, diferenciação de papéis e retomada de rota após abertura do portão. A avaliação de densidade, diversão e desempenho em aparelho continua pendente.
## Entrega 0.13.0 — classes e treinamento
- Assalto: fogo rápido temporário e bônus permanente de dano; Médico: cura instantânea e recarga mais rápida; Pesado: fortificação temporária e proteção permanente. Todos usam os três armamentos existentes.
- Dois aprimoramentos por classe, cinco níveis cada. Um ponto por 100 XP de carreira, contabilizando todos os ranks já comprados; XP anterior preservado. Troca de classe mantém investimentos e equipamento. Valores de balanceamento são originais, não extraídos do SAS 4.
- Tela de treinamento dedicada, seleção de classe, pontos disponíveis, ranks e descrições. Botão de habilidade no HUD e tecla F no PC; cooldown em tempo ativo, não durante pausa.
- Testes de migração de XP, bloqueio de gasto sem pontos, persistência, cura limitada, fortificação e fogo rápido. Ainda não é uma árvore completa de habilidades nem expansão do catálogo de armas. CI e playtest pendentes.
## Entrega 0.14.0 — refinamento audiovisual
- Corrigida falha do build #57: chave de treinamento explicitamente tipada como String (commit af04615); build #58 em validação.
- Sombras de contato originais, faces de parede texturizadas e contraste de interiores; sem mudanças de colisão.
- Três luzes locais reutilizadas por setor na operação, com culling por distância, paletas próprias e pulsação discreta na quarentena; não usar sombras dinâmicas caras.
- Quatro vozes de disparo, duas reservadas para recarga e dez para efeitos; atenuação de sons distantes atrás de cobertura, ducking de ambiência durante disparos/explosões. Importação de gravações curtas de combate em 44,1 kHz, loops mantidos em 22,05 kHz. Não garante melhora de fonte originalmente de baixa frequência.
- Testes de culling/posicionamento, recuperação de mixagem e atenuação; capturas dos três setores atualizadas. CI e avaliação perceptual em Android pendentes. Assets ainda provisórios; nenhuma gravação do APK proprietário incorporada.
## Entrega 0.15.0 — expansão e estabilidade
- Build #58: correção de tipagem, testes e APK exportado; falha HTTP 403 ao publicar release. A partir de 0.15.0, guardar APK assinado e diagnósticos como artefato antes de tentar publicar release; falha de publicação não invalida compilação.
- Catálogo de seis armas: três originais preservadas, carabina, revólver pesado e rifle de precisão. Identificadores antigos preservados, desbloqueio das novas por loot e extração, uso na operação corrente e proteção contra equipar/comprar arma bloqueada. Capacidade e reservas derivadas do catálogo.
- Seis previews licenciados exigidos no CI. Novas armas compartilham pose e gravações por família; ainda faltam animações e sons exclusivos.
- Cache de especificações invalidado por classe, raridade e habilidade; HUD atualizado até 15 Hz no loop, atualização imediata ao recarregar/trocar; cadáveres estabilizados não redesenham continuamente. Não há medição de ganho em aparelho.
- Testes de catálogo, migração de saves, desbloqueio apenas com extração, munição, seleção e caches. CI pendente.
- Três novos objetos originais detalhados: contêiner de carga, barreira de quarentena e furgão danificado, aplicados aos ambientes sem alterar a geometria de colisão. 
- Benchmark headless: 180 amostras após aquecimento em cenários com 8 e 32 infectados, média/p50/p95/máximo por tick e verificação do orçamento de partículas. JSON publicado junto ao APK. Medição de CPU Linux, não FPS real de Android.
## Entrega 0.16.0 — confronto final e progressão defensiva
- 0.15.0 build #61 aprovado: artefato 16014173062 e release dev-0.15.0-47713990678 publicados. CPU tick médio 0,521/0,976 ms para 8/32 inimigos; P95 0,704/1,532 ms (Linux headless).
- Carcereiro: 950 HP, 3 fases a 66%/33%, aceleração conforme fase, ataques especiais com preparação visível (pulso de 145 px ou leque de 3/5/7 projéteis), recuperação e intervalo entre ataques. Dano do pulso respeita cobertura e distância; projéteis usam colisão existente. Resistência a stun contínuo. Substitui último bruto da quarentena, sem ampliar quota; portão continua dependente de eliminar todos os inimigos e ativar terminal.
- Sprite vetorial original, barra de vida/fase e marcador no minimapa. Recompensa: rifle de precisão épico durante missão; extração concede +150 dinheiro, +150 XP, +5 peças e registra chefe. Persistência somente em sucesso, sem duplicação por chamada repetida de finish.
- Capacete, colete e botas com cinco níveis de aprimoramento. Custos crescentes em peças e dinheiro, proteção efetiva aumenta 1/2/1 ponto percentual por nível; mantém base e dados antigos. Interface permite aprimorar apenas equipamentos obtidos.
- Testes de fases, esquiva, leque, bloqueio de terminal, recompensa única, armadura e conservação de moeda; captura dedicada. CI pendente, balanceamento e teste físico ainda necessários. Uma luta de chefe, não campanha ou paridade artística completa.
## Entrega 0.17.0 — oficina e sobrevivência
- Oficina: três módulos por arma (estabilizador, recarga rápida e impacto), três níveis, compra com dinheiro e peças, instalação gratuita de um por vez, efeitos reais em atributos e cache; preserva saves e impede compras em armas bloqueadas.
- Arauto a cada quinta onda, substituindo o último slot da quota; vida escalada de forma coerente com a barra, ataque radial de 8/10/12 projéteis e pulso maior. Reutiliza silhueta do Carcereiro com paleta distinta; sem alegação de novo sprite completo.
- Bônus de 3 peças e 100 XP por chefe de sobrevivência cuja onda foi concluída, limitado pelo número de ondas; contabilização única no encerramento. Recompensas de extração do Carcereiro permanecem distintas.
- Testes de compra/instalação, migração, atributos, ataque radial, avanço de onda e recompensa sem duplicação. CI e playtest pendentes.
## Entrega 0.18.0 — especializações e efeitos
- Três novos nós de domínio, um por classe, até cinco níveis, requisito passiva 2. Assalto mobilidade, Médico cooldown do kit, Pesado proteção. Pontos antigos preservados.
- Dois novos módulos por arma, mutuamente exclusivos com os anteriores: fogo (5/7/9 DPS por 3 s), gelo (12/18/24% lentidão por 2 s). Reaplicação mantém força máxima e renova duração, sem soma ilimitada. Dano periódico contabilizado no fluxo normal de abates; efeitos limitados e sem partículas repetidas por tick.
- Regenerador recupera 7 HP/s após 2,5 s sem dano, bloqueado por queimadura, respeitando vida inicial/escalada. Guarda glacial tem 65% resistência à lentidão; chefes 50%. Dois sprites originais vetoriais, novos encontros em operação e ondas.
- Oficina adaptada para cinco módulos em grade rolável; indicação de munição elemental no HUD. Testes de pré-requisito, persistência, dano periódico, resistência, expiração e abates. CI pendente; valores provisórios, sem paridade artística.
## Entrega 0.19.0 — campanha inicial
- Cinco capítulos da região 01: rota de fuga, rede em colapso, último sobrevivente, amostra zero, protocolo final. Reutilizam sistemas de objetivos existentes, quatro novos layouts derivados e operação final preservada. Cada capítulo tem três setores; não são cinco mapas inteiramente inéditos.
- Tela de campanha com desbloqueio sequencial, objetivos, estrelas, recordes e bônus inicial; modos livres disponíveis sem bloqueio. Saves antigos preservados, sem inferir progresso específico a partir de vitórias agregadas.
- Uma estrela por conclusão, outra por tempo, outra por vida >=70; recordes melhoram independentemente. Bônus de primeira conclusão guardado junto ao resultado para não duplicar em replay.
- Testes de desbloqueio, derrota, recompensa única, recorde e rotas locais dos cinco capítulos. Ajuste da faixa de sorteio de bloater na missão comum. CI e validação de jogabilidade Android pendentes.
## Entrega 0.20.0 — centro de operações
- Menu horizontal sem lista de rolagem: operador equipado com sprite real do jogo, arma inicial e XP, moedas e peças, campanha em destaque e seis modos livres; acesso direto a arsenal, treinamento e oficina.
- Fundo vetorial original, tema militar comum com estados de botão e foco, cores de raridade preservadas. Arsenal reflete módulo instalado nos atributos (antes de bônus de classe).
- Capturas reais de menu, campanha, arsenal, treinamento e oficina publicadas pelo CI; teste de limites do dashboard 1280x720 e carregamento das telas. Não garante legibilidade em todos os celulares; playtest físico pendente.
- Arte de personagem ainda utiliza os sprites licenciados existentes e não retratos humanos novos. Não declarar paridade gráfica com SAS 4.
## Entrega 0.21.0 — clareza da gameplay
- HUD com painéis de vida e proteção, arma com imagem do inventário, munição crítica, objetivo separado sob minimapa e aviso temporário de loot. Ações inferiores compactas e joysticks discretos quando inativos.
- Retículo contextual, confirmação de impacto/abate, bordas de dano breves e indicador de objetivo fora da área útil. Feedback não intercepta entrada; pausa/revive suspendem controles e feedback, retomada reativa.
- Explosões com núcleo luminoso original, anel de expansão e até 24 marcas de queimado; partículas, traços e manchas existentes continuam limitados. Efeitos e chuva não redesenham quando ociosos.
- Testes de waypoint, dano, duração, limites, pausa e retomada, e captura com limites de HUD. 0.19.0 aprovada no CI; 0.20.0 em validação. Arte e performance Android ainda precisam de playtest.
## Entrega 0.22.0 — transições de animação e inimigos
- Passada por velocidade efetiva e fase contínua com histerese de parada, torso e pés independentes; evita marcha em parede e saltos de relógio entre estados.
- Pose de tiro dura 120 ms independentemente do clarão de 60 ms, recarga começa no primeiro quadro e é cancelada ao trocar arma. Ataques mantêm último quadro breve, cancelável por stagger; chefe preserva preparação comprometida.
- Reação direcional a impactos, morte visual com duração por massa/arquétipo, deslocamento limitado a 22 px e encurtado por raycast de cobertura, pose final estável. Não é ragdoll físico; colisão do cadáver continua desativada.
- Sprite vetorial original exclusivo do Arauto, sombra de contato suave reaproveitada. Não substitui todas as animações licenciadas nem garante fidelidade artística ao SAS 4.
- Testes de histerese, tiro, recarga, stagger, morte e captura específica do Arauto; CI pendente.
## Entrega 0.23.0 — identidade visual dos personagens
- Três kits de classe próprios (assalto, médico e pesado) sobre os sprites animados existentes, com silhuetas e cores distintas. Identidade, arma e ranks do equipamento sincronizados no menu e gameplay; detalhes de capacete, colete e botas melhorados, sem alteração de atributos.
- Blindado e explosivo recebem sprites vetoriais próprios, substituindo reutilização de charger/brute; pulso visual no explosivo, escudo integrado à textura. Sem mudança de colisão ou balanceamento.
- Habilidade ativa tem indicação visual temporária. Morte de walker/runner congela quadro do estado corrente antes de cair, em vez de trocar automaticamente para caminhada.
- Testes de identidade/ranks, feedback e texturas distintas, captura de sete personagens. 0.22.0 e correção de tipagem de HUD ainda em CI. Arte original vetorial complementar, não equivalência a sprites profissionais do SAS 4.
## Entrega 0.24.0 — destruição ambiental
- Barricadas de madeira 95 HP e barreiras de concreto 180 HP, dano visível progressivo; objetos quebrados deixam de bloquear física e navegação. Portões de missão, paredes estruturais e contêineres permanecem indestrutíveis. Replanejamento de caminho após mudança de geometria.
- Três novos assets vetoriais (barricada, destroços madeira/concreto), efeitos por material, fragmentos visuais com trajetória limitada por raycast, máximo de 64 fragmentos transitórios e 64 remanescentes persistentes. Sem física de corpos rígidos.
- Explosões mantêm potência anterior, cadeia limitada; cobertura de objetos fotografada antes de aplicar dano da mesma explosão, evitando dependência da ordem de iteração. Barricadas e barreiras não geram dinheiro. 
- Correção da captura do Arauto: remover referência da lista de inimigos e minimapa antes de liberar o Carcereiro. Proteções adicionais em spawn e som. Build #70 passou gameplay e falhou em captura. Testes novos de dano parcial, liberação de rota, resistência, duplicação e limites; captura específica. CI pendente.
## Entrega 0.25.0 — balanceamento e regressão
- Build #72 falhou por barricada sobre o terminal do depósito; reposicionada para y=875, testes de acesso preservados.
- DPS sustentado teórico inclui intervalo, capacidade e recarga quantizados a 60 Hz; estimativa geométrica de acerto por dispersão a 250 px, não telemetria. Arsenal e oficina mostram ambos. Carabina reduzida para 27 de dano / 0,17 s / 1,95 s; revólver aumentado para 72 / 0,48 s / 1,85 s; precisão para 125 / 0,78 s / 2,2 s; armas iniciais preservadas.
- Pesos de composição por onda, evita 52% brutos na onda 2; elites entram progressivamente. Curvas assintóticas até 2,4× HP e 1,65× dano, incluindo especiais do Arauto. Pressão usa dano efetivo recebido, mesmo com cura. Campanha mantém encontros autorais.
- Uma peça por duas ondas concluídas, bônus de chefes mantido, sem alterar custos antigos, saves ou moeda acumulada. Teste de recompensa de cinco ondas atualizado de 9 para 11 peças totais na fixture.
- CI gera balance.json: 3600 combinações de arma/raridade/rank/módulo, 120 ondas, 16000 sorteios fixos, custos e recompensas. Ainda não é simulação integral de partida ou verificação em celular. 
## Entrega 0.26.0 — arsenal e perfuração
- Metralhadora de apoio (64 munições, 19 dano, 0,11 s, 3,2 s recarga) e rifle fictício de pulso (4 munições, 144 dano, 1,15 s, 2,6 s recarga). Dois previews vetoriais originais compartilhados pelo menu, arsenal e HUD; poses e sons das famílias existentes.
- Precisão perfura até 2 infectados, 65% dano/força retidos; pulso até 3, 70% retidos por passagem. Limite de três raycasts por projétil, uma munição por disparo; nenhuma perfuração de cenário, mesmo que o impacto destrua a cobertura. Agregação de acertos preservada.
- Novos caches nos interiores do depósito/quarentena, desbloqueio permanente por extração, oito armas com IDs antigos intactos. Testes de catálogo, munição, limites, atenuação, cobertura e previews. Balanceamento cobre 4800 combinações; DPS de alvo único não contabiliza benefício de múltiplos alvos. CI pendente. 
## Entrega 0.27.0 — recuperação e fidelidade de equipamentos
- Oito graus originais de caixas, coletáveis físicos a cada oito abates em missões de extração, perda em derrota e abertura persistente pós-extração; quantidade limitada por sessão/grade. Recompensas de armas ou armaduras, qualidade crescente, duplicatas convertidas em peças. RNG separado do combate e abertura com nonce salvo. Offline.
- Cinco slots: capacete, colete, botas, luvas, calça. Raridade de armadura aumenta proteção, preservando equipamentos anteriores e ranks. Três assets vetoriais próprios.
- Módulos simultâneos 1/2/3 conforme raridade, migração do módulo anterior, fogo/gelo mutuamente exclusivos; interface e gameplay compartilham seleção. Testes de salvamento, bloqueios e efeitos. A combinação de módulos ainda requer balanceamento integral.
- Nova tela de depósito com oito cartões e resultado de abertura, captura adicional. CI pendente; prioridade futura à geometria autoral e arte raster, habilidades, equipamentos individuais, resistências e som. Auditoria de fidelidade atualizada; não representa cópia integral do SAS 4.
## Entrega 0.28.0 — coleção individual
- Caixas produzem itens únicos com grade 1–10, raridade e um de três atributos de arma ou armadura. Inventário máximo 96, sem consumir caixas quando cheio; escolha por modelo/slot, desmontagem confirmada e bloqueada quando selecionado. 
- Melhor raridade histórica e melhorias permanentes permanecem na plataforma (compatibilidade com saves). Variante selecionada usa sua raridade real, mais atributo; capacidade de módulos depende da melhor raridade histórica. Item de arma pode ser temporariamente substituído por coleta de raridade maior na missão. Não simula aprimoramentos independentes por instância.
- Bônus arma: até 10% dano, redução de recarga ou dispersão. Armadura: até 10% proteção relativa por peça ou até 2% mobilidade/manuseio por peça, agregados limitados a 10%. Efeitos aplicados em combate, não só UI.
- Tela de coleção com filtro, paginação, imagem e atributos; acesso pelo arsenal e depósito. Testes novos de instância, persistência, seleção, gameplay e reciclagem. 0.27 aprovada integralmente; 0.28 CI pendente.
## Entrega 0.29.0 — especialização de classes
- 21 habilidades de cinco ranks (105 níveis de melhoria no total). Quatro novas por classe, pré-requisitos explícitos, redistribuição gratuita confirmada por classe, pontos/XP e demais classes preservados.
- Assalto: precisão, suprimentos, proteção e menor cooldown. Médico: recarga, cura entre setores/ondas, proteção e menor cooldown. Pesado: recuo, capacidade de granadas, proteção e fortificação aprimorada. Uma habilidade ativa por classe mantida.
- Build #76 falhou na importação de items.gd; ajuste conservador de identificadores e tipos e checagem direta no CI. Não se afirma causa confirmada nem correção validada antes do novo resultado.
- Testes de pré-requisitos, compra, efeitos nas três classes e devolução de pontos. CI pendente; mapas e fidelidade artística seguem prioridade.
## Entrega 0.30.0 — geometrias autorais
- Doze setores nos quatro primeiros capítulos, cobertura e pisos específicos, divisórias industriais/clínicas, portas de 180 px, três novos assets. Operação final e modos livres preservados.
- Spawn por células livres, conectadas e afastadas, minimapa com obstáculos e interiores. Pré-verificação de rotas em grade local concluída; CI verifica loot, extração e quatro capturas. 0.29 aprovada integralmente, 0.30 pendente.
- Ainda não há equivalência visual ao SAS 4. Próxima prioridade: texturas raster, iluminação e ambientação.
## Entrega 0.31.0 — acabamento ambiental
- Sete materiais raster originais gerados no CI, seis de 512×512 e decalque 256×256; procedência e hashes no manifesto. Desgaste multiescala, pisos clínico/industrial, telhados, paredes, vegetação e asfalto de fallback. Texturas licenciadas existentes preservadas.
- Detalhes de cobertura dentro da geometria original, sombras direcionais estáticas, até 36 manchas por mapa. Sem novos corpos, alterações de colisão ou navmesh.
- Perfis de cor por capítulo e interior, reutilização de três luzes locais e culling por distância. Nenhum shadow mapping novo. Testes de importação, dimensões, limites, cor e geometria; quatro capturas internas adicionais. 0.30 aprovada integralmente, 0.31 CI pendente. Sem benchmark Android ou paridade artística confirmada.
## Entrega 0.32.0 — expansão estrutural e interação
- Mapas ampliados 3600×1440 → 3600×2640 (+83,3% área), 12 novas salas (18 interiores no total), quatro por setor, dimensões e posições por seed, pátios e mobiliário regional; mantém os seis interiores iniciais, objetivos e portões. 12 caches adicionais, seis props originais.
- Seis caixotes grandes 120×74 com 120 HP, movimento controlado por contato do jogador, verificação de volume, limites da zona e navegação atualizada ao cruzar células. Não são corpos rígidos; sem empurrar caixas para bloquear a missão.
- Minimap/câmera e spawn adaptados, iluminação das áreas de serviço. Testes em três seeds, acessibilidade, colisão, navegação, destruição e duas capturas. Corrige tipagem de emergency na 0.31; ambos aguardam CI.
- Próxima prioridade: composição procedural mais variada, arte raster específica de móveis, passagens laterais e objetivos distribuídos nas novas zonas. Áudio adiado a pedido de qualidade visual.
## Entrega 0.33.0 — arquitetura de áreas distintas
- Seis plantas originais, complexos de 3, 4 e 5 salas, entradas compartilhadas entre ambientes adjacentes, galpões e pátios funcionais, mobiliário específico de cada espaço. Cinco perfis de campanha, espelhamento por seed e loot variável; mantém 18 interiores e área 3600×2640, seis caixotes móveis, objetivos e rotas antigas.
- Quatro props originais (servidor, máquina, sofá, palete), placas discretas e pisos distintos por sala, minimapa com escala uniforme. Não reaproveita recursos proprietários do SAS 4.
- Pré-verificação das 12 variantes na grade, novas verificações de conectividade, diversidade e cinco capturas no CI. 0.32 aprovada integralmente, 0.33 CI pendente. Não constitui paridade artística ou mapas totalmente não-lineares; próxima prioridade eliminar o corredor inicial padronizado e integrar alas e objetivos.
## Entrega 0.34.0 — integração de rotas
- Corrige construtor Rect2 inválido em level.gd:559 identificado no build #81. 
- Cinco capítulos com duas passagens físicas por fronteira, abertura conjunta por objetivo; indicação da rota de menor comprimento A*, cache limitado por célula/revisão, minimapa com estado das passagens. Modos livres mantêm fronteiras antigas.
- Quatro primeiros capítulos: seis antigos blocos sólidos transformados em plantas côncavas originais, total de 24 ambientes lógicos (30 retângulos de piso), mobiliário e pontos de spawn. Sem mudança de coordenadas de objetivos ou índices de loot/VIP. 
- Testes de acesso às instalações, bloqueio pré-objetivo, abertura e orientação; duas capturas. CI pendente; 0.32 último APK aprovado. A divisão em três fases permanece e a equivalência gráfica ainda não foi atingida.
## Entrega 0.35.0 — geometrias não ortogonais
- Quatro plantas poligonais originais, doze instalações nos capítulos 1–4; cada capítulo conserva três instalações côncavas em L. Colisores rotacionados, navegação por distância a segmento e interior definido por polígono; sem colisores de bounding box enganosos.
- Piso raster recortado, juntas radiais, sombras direcionais, mobiliário compatível, minimapa com polígonos e linhas inclinadas. Sem alteração do tamanho do mundo, objetivos, progressão ou salvamentos.
- Pré-verificação de 12 plantas na grade com aberturas e obstáculos originais, sem mobiliário adicional; testes de colisão por raycast, acessibilidade, ocupação e captura no CI. 0.34 corrigida em fila, última versão validada 0.32. CI 0.35 pendente. Próxima prioridade: topologia global por missão e objetivos distribuídos; não constitui paridade com SAS 4.
## Entrega 0.36.0 — campanha em rede aberta
- Capítulos 1–4 abertos desde o início, três conexões por fronteira, três objetivos por missão em instalações distribuídas. Encontros locais ativados por interação; ordem de objetivos livre em fuga/energia, dois primeiros livres e dependência final em resgate/pesquisa. A região física deixa de governar progressão.
- Extração só após objetivos, escolta no resgate e retorno à entrada em até 180s após obter a amostra. HUD/minimapa indicam objetivos e estado. Operação final e modos livres preservados; progressão e saves mantidos.
- Testes de acesso, ordem alternativa, dependência, spawn real, conclusão de quota sintética e extração; captura adicional. 0.34 aprovada; 0.35 em execução na hora do commit; 0.36 pendente. Topologia global continua parcialmente derivada da estrutura anterior; prioridade futura composição global independente e acabamento raster.
## Entrega 0.37.0 — acabamento raster de objetos e interiores
- 18 modelos de props, duas variantes de desgaste cada (36 sprites), quatro decalques transparentes e sombra de contato raster. Resolução no maior lado de 384 ou 512 px; geração determinística baseada nos SVGs originais, relevo por luminância, grão e riscos específicos de materiais. Manifesto e hashes.
- Carregamento único por mapa, escolha estável por posição e fallback SVG; caixotes móveis mantêm variante ao deslocar. Até 108 decalques visuais, sem colisão/navegação adicional; orçamento de 28 MiB RGBA sem contar mipmaps e overhead. Preserva mapas, progressão e saves.
- Testes de importação, variação, resolução, uso de sprite em caixote e orçamento; captura real adicional. CI 0.37 pendente. 0.36 já aprovou testes e exportação na hora da implementação. Próximo foco: conjuntos artísticos próprios por ambiente, iluminação e densidade visual; ainda não há paridade com SAS 4.
## Entrega 0.38.0 — identidade artística dos ambientes
- Doze novos modelos originais (armário de ferramentas, elevador de motor, caixa de loja, prateleira comercial, mesa cirúrgica, carrinho médico, painel de relés, turbina, console de segurança, armário de armas, estação de laboratório e cápsula de contenção), rasterizados em 512 px. Substituições temáticas por função em 19 tipos de sala; mesmos volumes de colisão.
- Pisos com sinalização desgastada específica por função, áreas discretas de equipamentos. 53 imagens geradas pelo pipeline; limite de 35 MiB RGBA sem mipmaps. Fallbacks SVG preservados. Sem alteração de rotas, saves ou combate.
- Testes de integração dos 12 modelos nos cinco capítulos, resolução e acessibilidade dos ambientes; captura de laboratório. CI 0.38 pendente; 0.37 em validação. Próxima etapa: iluminação avançada, contraste de interiores/exteriores e sombras coerentes; fidelidade ao SAS 4 ainda insuficiente.
## Entrega 0.39.0 — iluminação e sombras
- Sombras dinâmicas 2D com oclusores retangulares orientados, filhos de corpos físicos; portas abertas e props destruídos deixam de projetar sombra. Caixotes mantêm sombra sincronizada. Móveis pequenos mantêm sombras raster de contato.
- Até duas luzes com sombra PCF5 (jogador e luminária próxima), seleção de até 96 oclusores num raio de 1100, atualização espacial quando deslocamento >=64 px ou mudança de navegação. Luz neutra, luminária no interior, oscilação de emergência e variação de chuva. Fallback interno sem sombras dinâmicas; sem interface de opções nesta etapa.
- Testes de limite, posição de luminária, movimentação e remoção de sombra, fallback; duas capturas. Validação de SVGs antecipada com nome do arquivo. CI pendente; sem medição de FPS Android nem paridade visual SAS 4. Próxima etapa 0.40: topologias globais independentes.
## Entrega 0.40.0 — plantas mundiais independentes
- Quatro mapas originais (distrito comercial, usina, hospital e pesquisa) com 12–14 salas e três instalações poligonais cada, seis caixotes, conexões entre alas e estradas próprias. Entradas e extrações distintas, objetivos distribuídos; eliminadas as divisórias regionais na campanha aberta. Mesma área 3600×2640, plantas fixas com loot variável. Operação final e modos livres preservados.
- Spawn global com distância e 48 candidatos no máximo, luzes próximas das salas; preservação de colisões, navegação e saves. Pré-verificação de conectividade das salas/entrada/saída com polígonos tratados como obstáculos; testes reais adicionais de polígonos, todos os ambientes e encontros, quatro capturas no CI. 0.39 em validação, 0.40 pendente. Próxima etapa física ambiental avançada, depois refinamento artístico.
## Entrega 0.41.0 — substituição audiovisual de base
- Mudança de prioridade solicitada: não apenas filtros de SVG. Sete materiais fotográficos CC0 com três 2K e quatro 1K; três modelos CC0 pré-renderizados no Blender, até 1024 px, para caixote, barril e armário. Estradas passam a usar textura real. Concreto quebrado importado para futura destruição; integração visual dos seis outros materiais.
- Três loops ambientais por capítulo, quatro passos no concreto, mix de interior/exterior. Proveniência, verificação de licenças, download no CI e uso offline. Créditos Powered by Poly Haven. Falha de fonte externa bloqueia a nova release em vez de omitir assets.
- Correção da entrada poligonal comercial que bloqueou #90; testes anteriores ajustados para novas resoluções e caixote renderizado. Testes de integração e captura adicionais. CI ainda não aprovado; 0.39 último APK validado. Próxima prioridade: cenários integrados e maior variedade de props 3D pré-renderizados, áudio de armas/impactos, física ambiental, refinamento e performance. Nenhuma promessa de paridade exata com SAS 4.
## Entrega 0.42.0 — biblioteca de modelos e robustez
- Builds 91/92 falharam no canal Diffuse da API. Corrigida seleção por aliases normalizados com diagnóstico dos canais disponíveis, validação de resolução original, testes de contrato e cache de downloads verificados.
- Seis novos modelos CC0 previstos: caixote, mesa de escritório, sofá, armário de ferramentas, caixa elétrica e bancada industrial. Nove modelos totais, câmera ortográfica oblíqua, enquadramento por projeção. Seleção por tipo e tema; sem novos colisores.
- Testes de importação e integração, captura de oficina. 0.40–0.42 ainda sem APK validado; 0.39 último aprovado. Próxima prioridade: estabilizar CI completo antes de expandir cenário integrado (0.43).
## Estabilização 0.42.0 — builds 93 e 94
- #93: erro de escopo de unquote corrigido; teste de regressão cobre dependências glTF com nomes codificados.
- #94: seis testes Python aprovados e sete materiais fotográficos gerados; Blender falhou por NumPy ausente no ambiente Ubuntu. Instalação explícita de python3-numpy e verificação do próprio importador Blender antes de iniciar downloads/renderização; execução com Python do sistema e sem PYTHONHOME/PYTHONPATH herdados para o pipeline fotográfico.
- Renderização dos nove modelos, integração Godot, captura visual e APK continuam sujeitos à aprovação completa do CI. Sem desativar validações ou substituir modelos por placeholders.
- #95: NumPy 1.26.4, seis testes e sete materiais confirmados; primeiro glTF importado com sucesso. Cycles Ubuntu sem OpenImageDenoiser interrompeu o render. CI passa a usar amostragem adaptativa de 96 amostras sem denoiser; resolução de 1024 px, iluminação, transparência e verificação de proveniência preservadas. Outros ambientes mantêm denoising e têm fallback restrito ao erro conhecido. Qualidade visual e tempo de render ainda precisam de validação.
- #96: nove modelos renderizados com sucesso (maior dimensão 837–918 px) e sete materiais fotográficos processados. Falha posterior: passos de Thimras estão em metal_steps_48k24b.7z, formato não reconhecido. Adicionado suporte 7z, extração de membros para stdout, limites e deduplicação de áudio, teste offline de arquivo real e validação de licença. Importação de áudio antecipada para evitar repetir renders quando houver erro de fonte. CI completo ainda pendente.
- #97: CI integral aprovado, incluindo importação de áudio e arte, gameplay, balanceamento, benchmark, capturas, assinatura e publicação do APK 0.42.0.
## Entrega 0.43.0 — composição funcional dos cenários
- Integração de 109 móveis e equipamentos físicos da branch de preparação em 44 de 52 salas: +17 comercial, +27 usina, +31 hospital, +34 pesquisa; total 213 móveis. Oito salas estreitas preservadas. Seleção por função, volumes variados e margens de circulação verificadas geometricamente.
- 47 áreas externas de vegetação baixa e concreto quebrado, com polígonos irregulares e materiais fotográficos existentes, fora de salas, instalações, estradas e zonas móveis. Sem colisões adicionais nessas superfícies.
- Testes de contagem, presença de corpos, rotas e superfícies externas e quatro capturas específicas no CI. Preserva coordenadas de objetivos, loot, salvamentos, seis caixotes móveis por mapa e assinatura. CI 0.43 pendente. Novos modelos, tubulações 3D e detalhes arquitetônicos adicionais permanecem no roadmap.
## Preparação 0.44 — animação e identidade dos infectados
- Nove perfis de locomoção específicos dos infectados, perfil de chefe e do operador: cadência, amplitude da passada, elevação, velocidade visual de giro, alcance visual do ataque, oscilação e braços. Curvas suaves de preparação e recuperação, recuperação de frames raster e fases individuais para evitar hordas sincronizadas.
- Quatro modulações de cor para infectados comuns/corredores com conservação do tom na morte. Reaproveita sprites licenciados e silhuetas existentes; não inclui novos modelos ou novas sequências de arte.
- Teste de perfis e curva e captura dos nove tipos. Não altera velocidade física, dano, alcance real, hitboxes ou salva. Integração e validação pendentes, em branch separada até aprovação da 0.43.
## Reauditoria SAS 4 — composição integrada (preparação 0.44)
- Quatro atlas de piso originais, gerados por CPU a partir dos materiais CC0 existentes, com composição individual das 52 salas, sombreamento de bordas, poças de luz assimétricas e desgaste determinístico. Um atlas ativo por mapa (aprox. 9,1 MiB RGBA sem overhead). Fallback anterior mantido. Verificação de limites, sobreposição e cobertura alfa no gerador, exigência de carregamento no teste de campanha. CI pendente. Não inclui novas artes de personagens nem resolve a paridade global.
## Entrega 0.44.0 — personagens e art pass HD
- 0.43 aprovada integralmente na build #98, APK publicado. Integração da branch 0.44 com perfis de animação, atlas ambientais e melhorias HD na main.
- Sete materiais fotográficos de 2048×2048 (quatro eram 1024), preferência por fonte real 4K nos pisos industrial, clínico e asfalto quando a API oferece. Sem upscale; resolução de origem e normal map aplicado registrados. Microrelevo direcional pré-calculado a partir de mapas de normais OpenGL reais quando disponíveis, sem shader por pixel adicional na gameplay.
- Atlas dos 52 interiores em 3600×2640 nativos, amostras do material em 1024 em vez de 256, escala mundial consistente, sombras de contato e iluminação por sala. Um atlas ativo (36,26 MiB RGBA bruto), sete materiais (112 MiB RGBA bruto), sem contar outros recursos/overhead. Não declarar compressão GPU ou FPS Android verificados.
- Testes do normal map, resolução e orçamento, composição alfa e captura de interiores no CI. Texturas-fonte e créditos preservados. CI 0.44 pendente. Próxima prioridade: perfis gráficos/memória e novos modelos ambientais; paridade SAS 4 ainda não comprovada.
## Entrega 0.45.0 — objetos ambientais realistas
- 0.44.0 validada integralmente no CI #99, APK 108.045.255 bytes; quatro atlas nativos, sete materiais 2K, animações e testes aprovados. CPU headless 8/32 infectados: média 0,302/0,601 ms, P95 0,407/0,817 ms (não FPS em Android).
- Pipeline ampliado de nove para quinze modelos CC0: steel_frame_shelves_01, portable_generator, power_box_01, covered_car, concrete_road_barrier_02, tool_cart. Estantes, geradores, painéis e carrinhos substituem visuais de salas temáticas; carro coberto e barreira de concreto entram nos objetos existentes dos mapas/modos que os utilizam. Fontes: https://polyhaven.com/license e https://polyhaven.com/a/<id>. Renderizações ainda pendentes do CI, não afirmar importação concluída.
- Preserva proporções de sprites estáticos renderizados, ajustando o eixo longo e escala dentro do retângulo físico. Colisores, caixotes móveis e demais regras físicas preservados; verificar se a cobertura visual continua coerente com o collider nas capturas.
- Cache de renders por metadados do modelo, hash do renderizador e configuração de denoising, validado por SHA-256 e conteúdo PNG; teste de cache e corrupção. Reduz trabalho de compilação em builds posteriores, não memória GPU. CI exige quinze modelos, presença de quatro novos temas na campanha e teste de proporções.
- Próxima prioridade: tubulações com peças individuais (não rasterizar kit modular inteiro como um objeto), equipamento médico real, perfis gráficos e memória em Android. Não afirmar paridade gráfica nem desempenho no aparelho.
## Preparação 0.46 — instalações técnicas modulares
- 25 trechos de instalações em 18 salas (7/8/6/4 por capítulo), com afastamento de 110 px do centro das portas, ausência de sobreposição com móveis e faixa de parede. Tubulação com válvulas e flanges, eletrodutos com caixas, trilhos médicos com tomadas e canaletas. Arte original raster usa amostras do metal fotográfico licenciado existente para acabamento.
- Integrados ao atlas 3600×2640 já carregado, sem adicionar texturas em tempo de jogo, nós ou obstáculos. Não são tubulações 3D interativas nem equipamento médico completo; elementos de parede não alteram gameplay.
- Testes offline de distribuição, margens, portas, móveis, determinismo e alfa, mais verificação de geração no CI. Geometria verificada previamente; testes Python e captura visual pendentes. Branch separada até a aprovação da 0.45.
## Preparação 0.46 — equipamento médico e laboratorial original
- Quatro modelos construídos em geometria 3D original: mesa cirúrgica segmentada, carrinho médico com gavetas e utensílios, bancada de laboratório com instrumento, amostras e terminal, cápsula de contenção com reforços e indicadores. Materiais procedurais PBR com rugosidade, metalicidade, microdesgaste, bevel e iluminação ortográfica no Blender.
- Reutiliza renderizador Cycles e seleção temática dos 52 interiores. Substitui quatro ilustrações provisórias existentes por sprites raster de até 1024 px; total previsto de 19 modelos, incluindo 15 externos CC0 e quatro originais. Nenhuma nova colisão, nem malha 3D em runtime. Proveniência por arquivo e SHA-256. CI exige resolução, transparência e presença dos quatro estilos em campanha.
- Não houve renderização local (Blender indisponível). Qualidade visual e desempenho no aparelho ainda precisam de verificação. Integração preparada em branch até aprovação da build 100.
## Preparação 0.47 — perfis gráficos configuráveis
- Seleção Baixo, Médio, Alto, Ultra no menu, persistida em arquivo separado para preservar a carreira. Ultra padrão para manter a apresentação atual; mudança aplicada na próxima missão.
- 60 derivados reais dos 7 materiais, 19 sprites renderizados e 4 atlas: Baixo 512/384/900 px, Médio 1024/512/1800 px, Alto/Ultra 2048/1024/3600 px (limite de dimensão). Apenas a variante escolhida é carregada; níveis baixos evitam intermediários raster HD de fallback.
- Sombras dinâmicas desativadas nos dois níveis econômicos, Alto com sem filtro e orçamento 48 occluders/luz do jogador, Ultra PCF5 e até 96 occluders/duas sombras. Luzes locais 0/1/2/3, chuva 24/42/64/84 traços. Gameplay e saves não alterados.
- Derivados adicionam tamanho ao APK; economia real de RAM, VRAM e FPS ainda precisa de medição no aparelho. Testes de persistência, resolução carregada, orçamento de sombras e geração; validação pendente. Preparação em branch até aprovação da 0.45.
## Preparação 0.48 — equipamentos táticos em 3D
- Seis peças de arte original: três kits específicos (assalto, médico e pesado), colete balístico, capacete e bota. Geometria com bordas arredondadas, placas, bolsas, fechos, trilhos, proteção e materiais procedurais PBR com desgaste. Câmera ortográfica diretamente superior, eixo +X alinhado à mira. Sprites transparentes até 512 px; não reutiliza recursos proprietários do SAS 4.
- Integrados às camadas existentes do operador e do preview do menu, com cache compartilhado por atores, preservando classes, animações, posições, hitboxes, equipamentos recuperados e regras de carreira. Fallback SVG local preservado.
- CI exige seis renders, transparência, resolução, carregamento e seleção do kit. Renderização e testes pendentes; não houve Blender/Godot local neste ambiente. Não são novos personagens completos, nem uma substituição de todas as animações. Próxima prioridade: silhuetas dos infectados especiais, animações e validação real da fidelidade.
## Entrega integrada 0.46.0
- Build #100 da 0.45.0 integralmente aprovada: 15 modelos CC0 renderizados, APK 110.876.963 bytes. CPU headless 8/32 inimigos: 0,479/0,845 ms em média, P95 0,694/1,073 ms. Aumento frente à 0.44 exige acompanhar a tendência, sem inferir FPS em Android.
- Integração das preparações de arquitetura, quatro modelos médicos originais, quatro perfis gráficos e seis equipamentos táticos. Mantém a numeração 0.46 para uma entrega única, não três releases não validados.
- Corrige enum inexistente PCF3 no Godot 4 (Alto usa sombra sem filtro, Ultra PCF5); mantém escala espacial das texturas reduzidas, limita ordenação de luzes próximas ao intervalo de atualização. Inclui capturas hospitalares Baixo/Ultra e testes de recursos, persistência e proporções.
- CI da versão integrada ainda pendente; não afirmar renderizações novas ou performance Android validadas. Próxima etapa: infectados especiais completos e efeitos de combate, após estabilização.
## Critérios antes de expandir
- Validar multitouch simultâneo, câmera, tempo de resposta e legibilidade no Android.
- Validar animações e assets raster HD coerentes com a perspectiva de referência.
- Missão completa sem travamento de navegação ou falta de munição.
- Melhorar gravações distintas por arma, granadas, impactos, ambientação e mixagem.
- Verificar desempenho real em dispositivo.
## Campanha
10 regiões, 10 fases por região, 3 trechos por fase. Campanha inicial de cinco capítulos na região 01, com layouts derivados e sistemas de missão existentes; não declarar as demais regiões ou fases implementadas.

## Revisão orientada pelo teste real do jogador — 0.47.0
A 0.46.0 foi aprovada na build #101 (136.423.858 bytes), mas o teste manual relatou interface, controles, falta de variedade, loot e ambiente insatisfatórios. Aprovação técnica não é aprovação de experiência. Suspender sequência de melhorias isoladas e priorizar um vertical slice jogável completo. A branch feature/0.47-infected preserva a arte e áudio ainda não validados; não mesclar tudo de uma vez.
- 0.47: quatro capítulos abertos da campanha iniciam com faca ilimitada (34 de dano, alcance 64, intervalo 0,46s, bloqueada por paredes), pistola 12+48 munições, sem granadas iniciais; somente uma arma permanente selecionada pode acompanhar o jogador. Caixas comuns azuis concedem armas temporárias; raras douradas 0,75% por caixa, armas permanentes após extração. Subchefe 1% e chefe final 3,5% de caixa rara, não garantidas; tabela de armas [0,30,24,20,12,7,5,2] e raridade [63,25,9,2.7,0.3] em run_rules.gd. Armas raras permanentes usam o arsenal/tier já persistido, sem migração destrutiva. A distribuição é proposta inicial, sujeita a testes reais; modos livres continuam legado nesta etapa.
- Encontros variam as nove espécies por pesos progressivos; último inimigo do segundo objetivo é subchefe, do terceiro é chefe final. Dois chefes existentes reutilizados com escala e HP diferentes. Nenhuma promessa de novas espécies ou novos mapas nesta etapa. Testes de distribuição (20 mil rolagens), loot temporário x permanente, faca, chefes, extração e joystick.
- Joystick com deadzone radial 10%, histerese de disparo 20/13%, zona vertical ampliada; botão faca e identificação de caixas. Vento variável com detritos leves e ganho sonoro do loop existente; interior suprime vento. Não é overhaul visual completo.
- Próximos marcos obrigatórios: 1) validar slice e ajustar economia/munição; 2) HUD original minimalista e botões circulares, layout tátil e opções de tamanho/opacidade, testes multitouch em aparelho; 3) ampliar arsenal, raridades, inventário individual, efeitos e caixas com tabela de probabilidades; 4) novos inimigos com comportamentos distintos, elites/subchefes e bosses de capítulo; 5) ambientes vivos: iluminação, paleta, animações de objetos, vento, poeira, clima, áudio por área; 6) revisar gráficos e assets com capturas reais e testes Android. Só expandir após confirmar que o usuário gosta do combate e loot. Não afirmar paridade SAS 4.

## 0.48.0 — HUD de combate orientado pelo print SAS 4 fornecido pelo jogador
- Referência prioritária: radar circular vermelho no superior esquerdo com pontos dos inimigos, indicação do objetivo e arco de vida; cronômetro abaixo; dinheiro obtido e caixas no superior direito; pausa no canto; armas e munições centralizadas embaixo com setas anterior/próxima. Joysticks circulares vermelhos e ações iconográficas distribuídas lateralmente. Arte e ícones próprios, sem extrair os recursos originais do SAS.
- Botões com captura de toque independente por dedo e teste de granada acionada por evento de toque; preserva mouse e teclado. Sem botões decorativos. Faca disponível em campanha; recarga, troca, granadas, ação, habilidade e pausa funcionam com os sistemas existentes. Contadores de caixas/recompensas são valores reais da missão; sem compras de munição implementadas nesta entrega. Radar local com clipping circular, não mapa global completo.
- Build #102 (0.47.0) aprovada. Nova versão ainda precisa passar CI e avaliação Android, inclusive layout em proporções ultrawide e três dedos. Próxima entrega: revisão do menu principal, arsenal/caixas e economia de munição e consumíveis com referência funcional SAS 4. Não afirmar igualdade pixel a pixel ou paridade completa.

## 0.49.0 — integração de assets do HUD e câmera afastada
- Usa três recortes reais do PNG gerado na conversa (base de joystick 128×128, manípulo 64×64 e base de botão 96×96), alfa preservado, centro sem símbolos fixos, paleta compactada para transferência. Os hashes Git dos três PNGs conferem com os recortes locais. Não incorpora o overlay inteiro, números, arma, mapa ou recompensas estáticos. Ícones, radar, contadores e estado dos comandos são desenhados em runtime. As texturas reduzidas não equivalem ao PNG mestre HD.
- Câmera 0,84×: campo de visão linear 19,05% maior e área teórica 41,7% maior (antes dos limites do mapa), mantém HUD independente, câmera suave e direção da mira. Não é resultado medido de FPS.
- Corrige teste da build #103 (oito ações de campanha, não sete); elimina mínimo de largura induzido por textos invisíveis, afasta granada do joystick, restringe captura de toques às áreas dos controles e limpa ações ao pausar. Menu com três linhas. Testes de transparência, zoom, limites do viewport, três dedos e pausa/retorno preparados. Build #103 falhou em 'reference HUD placement'; a nova precisa passar CI e avaliação visual no Android.
- Pendências: recortes em resolução original, arte do painel de armas e botões azuis de compra, menu/arsenal/caixas e economia, ajustes finos de fidelidade. Não há paridade pixel a pixel nem validação visual no dispositivo.

## 0.50.0 — HUD funcional, vida, colete e suprimentos
- Nove novos SVGs originais: moldura de arma, moldura de recursos, botão azul, ícones de vida/colete/dinheiro/caixa/munição/granada. Reutiliza os três PNGs da arte aprovada. Seletor com arma e munição dinâmicas, radar com segmentos de vida e indicador de proteção, sem sprites com números fixos.
- Colete informa contribuição real à redução de dano (zero/sem colete quando não equipado), proteção total conserva classes, equipamentos e habilidades existentes. Não transforma redução de dano em escudo consumível fictício. Contadores distinguem caixas de arma, caixas coletadas e raras de campanha, incluindo drops de chefes.
- Compra de munição regular com caixa da missão, até dois carregadores por compra, limitada à reserva máxima existente; preço inicial de 1 ou 2 créditos por unidade conforme categoria. Reposição de uma granada por 60 créditos, limitada pela capacidade de classe. Preço e quantidade exibidos, transação só em estado ativo e se houver saldo/capacidade. Dinheiro descontado do total que será registrado no resultado; não debita saldo permanente. Munição especial de alto dano, menu/arsenal e economia permanente continuam pendentes.
- Reinicia toques ao perder foco, bloqueia passagem de toques de botões desabilitados e mantém toques de movimento e mira independentes. Testes de 10 ações, zoom, transparência, vida/colete, compras, saldo insuficiente e reserva cheia. CI e teste em Android pendentes. Mantém 0.49 em main até confirmação da build #104.

### Revisão complementar do HUD pela referência 103624.png
- Imagem de referência inspecionada: PNG RGBA 1672×941, fundo realmente transparente. A 0.50 usa arte própria e recortes compactos, não sobrepõe a imagem inteira. Adiciona ícones originais de máscara e faca, completa botão dourado de DANO+ e botão interativo de caixas, rearranja munição comum à direita, reforço à esquerda, recarga e compra de granada à direita acima da mira. Não copia os valores estáticos da referência.
- DANO+ é reforço por disparo, não tipo de carregador independente: 30% de dano adicional, uma carga e uma munição comum por disparo bem-sucedido, preço triplo por carga, até quatro carregadores de cargas por arma, compra de até dois. Valores iniciais sujeitos a balanceamento. Sem persistência entre partidas. Falhas de disparo não consomem cargas. Botão de caixa mostra resumo real da missão, sem abertura prematura do loot permanente.
- Animações: escala até 91,5% ao pressionar, transição de opacidade ao desabilitar, anel de progresso de recarga e recuperação da faca, retorno visual suave do manípulo sem atraso nos comandos. Contadores vivos. Preserva lógica da vida e colete da revisão anterior.
- Testes adicionais preparados para compra/consumo do reforço, falha de disparo, resumo de caixas e transição de pressionado/solto. Ainda pendente CI e teste físico Android. Marcadores de slots de arma, reprodução fiel das molduras e arte em resolução original ainda precisam de refinamento. Mantém versão 0.50 para consolidar as alterações não publicadas.

- Complemento: indicadores de slots abaixo do seletor agora são desenhados dinamicamente, um por arma disponível, com destaque para a arma ativa; teste de correspondência com inventário temporário preparado.

### Auditoria final de interação 0.50
- Feedback imediato para toques curtos, pulso de 85 ms e transição de retorno; cancelamento de toque e perda de foco limpam o estado visual. Setas desativadas com arma única, sem interromper recarga; capacidade de compra baseada no carregador efetivo. Avisos movidos para não cobrir preços; etiquetas e contadores contidos no espaço disponível. Teste de pares de botões sem sobreposição, bloqueio de troca, animação breve e perfil isolado. Não é validação física no Android; build anterior #104 ainda em execução durante revisão.

## 0.51.0 — infectado civil 01, primeira arte original da série
- Recortes derivados da sprite sheet gerada nesta conversa (1774×887). Fundo quadriculado e legendas removidos. 23 quadros em 6×4, 48×48 por célula no atlas compacto 288×192 PNG indexado com alfa. O atlas maior preparado localmente 768×512, células 128×128, permanece fora do GitHub devido à limitação da transferência binária; o arquivo compacto foi enviado e SHA Git conferido. Não é equivalente à resolução original.
- Somente walker recebe a primeira arte; os demais preservam assets, colisões, comportamentos e animações existentes. Escala visual de 92 unidades por célula, rotação conforme direção, variações de repouso, caminhada, corrida, ataque, impacto, queda e cinco estados inativos. Corrida disponível para movimento acima de 1,06, normal walker geralmente caminha. Deterioração visual em 3,5 / 8 / 14 / 20 s; remoção existente aos 25 s e limite global de 36 corpos mantidos. Não é simulação realista de decomposição.
- Build #105 falhou por inferência de tipos em controls.gd owned e mission.gd single_weapon. Corrigidos com bool explícito. Novos testes verificam atlas, alfa, células não vazias, estados e integração. CI e avaliação em Android pendentes.

## 0.52.0 — Civil 01 em resolução original integral
- Substitui o atlas compacto 288×192 pelo PNG RGBA8 original mais recente, 1536×1024, 23 quadros em células nativas de 256×256 (última célula vazia). 2.177.379 bytes, SHA-256 cb8ecc602eaf0dc6160cd8b2093f6c67b08b203af04c8a89e4c69ae466b0f431 e Git blob ea4f507e5897b870a24951dcb48b53294802769e conferidos com o arquivo local. Nenhum recorte, reamostragem, quantização, redução de cores ou recompressão do PNG original. As células são selecionadas por região em runtime.
- 23 quadros completos, transparência verificada, nenhum pixel visível acima de alfa 32 nas bordas das células. A nova arte substitui somente o walker, não os outros arquétipos. Preserva escala no mundo, colisões e gameplay. Respiração discreta, prioridade visual da reação a impactos, queda de 0,42 s e alinhamento da cabeça na transição entre quadro 17 (direita) e 18–22 (esquerda). Renderização por rotação contínua de uma perspectiva original, não oito conjuntos direcionais; quatro quadros de cada marcha.
- Build #106 da 0.51 concluída com sucesso. Novas verificações de SHA-256, cabeçalho RGBA8, dimensões importadas, bordas, marcha rápida, orientação e estados. Validação física Android e fluidez subjetiva pendentes; sem afirmar animação perfeita.


## 0.53.0 — refinamento de movimento e impacto do Civil 01
- Mantém integralmente o atlas PNG RGBA8 original de 1536×1024, sem alteração de arquivo. O walker orienta a pose pela velocidade efetiva ao contornar obstáculos, preservando mira durante ataque e reação a impacto; outros arquétipos preservados. Ajuste visual somente: velocidade, dano, navegação e colisões não mudam.
- Recuperação do ataque mantém o quadro de contato na primeira metade e recua progressivamente. A sombra acompanha o deslocamento visual do corpo, alarga/achata durante a queda e perde intensidade nos estados inativos. Indicadores de status não acompanham o deslocamento visual.
- Testes adicionados para fases de ataque, orientação pelo movimento, prioridade de ataque/impacto, preservação dos demais tipos e ancoragem do corpo. CI exige o marcador novo. Build #107 ainda em execução na consulta; etapa de integridade do PNG aprovada. Sem validação em dispositivo ou afirmação de fluidez perfeita. Outros nove atlases originais da série continuam pendentes.


## 0.53.1 — integração preparada da infectada hospitalar 02
- Builds #107 (0.52.0) e #108 (0.53.0) concluídas com sucesso. Arte da corredora recebida em JPEG 1536×1030, fundo branco. Preparação local: 23 recortes sem reamostragem, remoção da máscara branca, correção de franja e margens; PNG RGBA 1632×1088 em 6×4 células de 272×272. Última célula vazia; SHA-256 12d872088d216e4cfa34499ddacfd68030c8c1993cbeabbea6b8bb25890c13a4. PNG final pendente de transferência binária ao repositório; não considerar o novo personagem visualmente integrado antes do upload.
- ActorArt seleciona a textura nativa da corredora se presente e válida, mantendo fallback anterior sem afetar o civil ou gameplay. Corrida a partir de 0,72 da velocidade relativa, 4 quadros de cada marcha, 3 de ataque, 2 de impacto, 3 de queda em 0,32 s e 5 estados inativos. Sombra e direção compartilhadas com o civil. Teste de seleção independente do PNG; CI valida SHA, dimensões, alfa, 23 células preenchidas, célula final vazia e integração efetiva quando o arquivo chegar. CI e dispositivo ainda pendentes.

- Complemento da 0.53.1: build #109 aprovada com fallback. Novo PNG 103680.png recebido em 1264×848 RGBA e preparado em atlas de 1632×1088 (margens, sem reamostragem), 23 células verificadas localmente. CI aceita os dois hashes documentados, mas continua exigindo o teste da textura ativa se o PNG estiver presente. Transferência binária ainda bloqueada; DNS do ambiente local não resolve github.com. Sem mudança de gameplay ou integração visual efetiva.


## 0.54.0 — integração da corredora a partir do PNG enviado pelo jogador
- Upload confirmado na main: assets/art/infected02/103679.png, RGBA8 1264×848, Git blob f4bd82a0afb0726618620c9a8f2be10d4ee8d117. Mantém a fonte integral. O build gera o atlas 1632×1088 em células de 272×272 por recorte e margens transparentes, sem reamostragem; compara pixels e exige 23 poses e última célula vazia.
- A CI agora bloqueia a publicação se o atlas não for gerado, se a integridade mudar ou se a textura efetiva não estiver ativa no teste Godot. Compensação angular aproximada nas poses diagonais de corrida e ataques laterais; sujeito a avaliação visual. Sem alteração de velocidade, dano ou colisão. Build e teste físico pendentes.


## 0.55.0 — protótipo multidirecional do Primordial
- O sheet gerado tem 1254×1254, contém painel, textos, linhas e fundo opaco, não um atlas nativo de 4096×4096/256 quadros. Tratamento local: extração de 22 poses candidatas por linha, 8 direções (176 recortes), remoção aproximada do fundo e margens, atlas RGBA de 2816×1024, células 128×128 sem reamostragem. Dimensões úteis dos recortes variam de 27–92 px por 26–83 px. Qualidade experimental, alguns ângulos/poses e silhuetas inconsistentes. SHA-256 aa1afaffff7d85a12575573c583fca4387742835239de6b309c37c24910d3a62. PNG ainda precisa de upload; não afirmar integração completa antes disso.
- Adapta o arquétipo pesado bruto existente (brute), sem alterar o Civil 01, a corredora, bosses ou regras de combate. Seleção de oito linhas de direção, dois ataques visuais alternados, repouso, marcha, corrida, reação, tropeço visual e queda em três quadros. Direção de morte fixa, último corpo com compensação angular aproximada. CI verifica seleção de estados e textura real se presente; fallback mantém bruto anterior. A fonte da corredora já está no repositório. Builds #110–111 falharam na inicialização, sem jobs; motivo específico ainda não disponível. CI da nova versão e teste físico pendentes.


## 0.56.0 — Primordial: fonte recebida e preparação automática obrigatória
- Fonte original enviada em main: file_000000005340820ebfc718f6df84c6db.png, 1254×1254, Git blob abfd16c6e46022e3b348433e0a56153807a62394. Script tools/prepare_primordial.py extrai 176 poses, remove a apresentação/fundo escuro e fragmentos isolados, centraliza em células 128×128, sem reamostragem. Atlas final 2816×1024. Teste local executado com sucesso sobre o arquivo idêntico; SHA-256 local fd664a291d61943859bdfea10ada434723e2520fd7c2309b6bb2e4dfbd7ff70c (compressão PNG pode variar por versão de Pillow/zlib). A CI valida o hash da fonte, o atlas gerado e sua ativação real; não publica com fallback para Primordial ou Runner 02.
- Histerese de direção de 6 graus além da fronteira dos setores; pose de ataque mantém a linha direcional durante preparação e recuperação; tropeço usa o stagger real do inimigo. Dois ataques visuais, três quadros de queda, direção final estável. Sem mudança de dano, velocidade ou colisões. Civil 01 e Runner 02 preservados. A arte é protótipo de baixa resolução por pose e alguns ângulos/recortes são aproximados; não equivale a atlas 4K ou animação 3D. Builds #110–111 falharam antes dos jobs; não foi disponibilizada causa específica. CI e teste físico da 0.56.0 pendentes.


## 0.57.0 — sincronização do Primordial e inspeção visual
- Ataque visual selecionado e direção comprometida no evento real de preparação do golpe. Cancelamento limpa o estado para permitir alternância no próximo golpe; outros inimigos mantêm os mesmos tempos e dano. Queda fixa a linha direcional já exibida. Corpo e sombra do Primordial desaparecem gradualmente entre 21 e 25 s, sem acrescentar poses inexistentes à textura. O primeiro civil e a corredora permanecem com seus sistemas anteriores.
- Novos testes de ataque, interrupção, ângulo de morte e opacidade; captura Godot de oito direções e oito estados, publicada como primordial_actions.png quando a CI aprovar. Os hashes Git dos dois PNGs de origem conferem com os arquivos locais. Build #112 (0.55.0) em execução e #113 (upload da fonte) pendente na consulta; #110–111 falharam antes de jobs. Não considerar 0.56/0.57 validadas até os respectivos builds. Não houve aumento de detalhe nativo nem nova arte.


## 0.58.0 — identidade de combate do Primordial
- Bruto não chefe usa dois perfis alternados independentes da textura: golpe rápido (0,48 s de preparação, 0,95 s de intervalo, 0,9× dano, alcance 54) e pesado (0,84 s, 1,24 s, 1,25× dano, alcance 60). Ambos exigem linha de visão, ângulo de contato e distância; nenhuma alteração nos bosses ou demais inimigos. Pressão média teórica 12,25 vs 11,98 de dano/s base (sem esquiva/armadura), preservando balanceamento aproximado. A pose segue o índice real do golpe.
- Aceleração 5,5 e desaceleração 8 em vez de 12 para perseguição do Primordial, sem alterar velocidade máxima ou hitbox. Passos por distância real percorrida (29 unidades), sons de preparação e impacto com pitch e volume distintos usando clips existentes, distância máxima 700 e pool compartilhado; sem som de impacto em esquiva. Não são novos efeitos gravados.
- Testes de perfil, orçamento de pressão, alcance e direção, alternância real e exclusão de chefes adicionados à CI. Builds #112 em execução e #115 pendente na consulta; APK novo ainda não validado. Sem novo asset ou aumento artificial de resolução.


## 0.59.0 — recuperação plantada e aviso direcional
- Primordial não desliza na recuperação visual do golpe: bloqueia a locomoção até terminar strike_left, sem somar o período ao cooldown já contado. Na preparação, fixa direção normalizada e zera velocidade. Não altera dano, alcance, HP ou velocidade máxima.
- Arco discreto no chão usa os mesmos alcance e ângulo de contato da ação, sem escala do corpo, cresce em intensidade durante a preparação e é removido no impacto, cancelamento ou morte. Golpe pesado confirmado emite cinco partículas de poeira no orçamento existente; sem efeito de impacto em esquiva. Mantém os demais inimigos e chefes.
- Testes de geometria, limpeza e recuperação com contagem de cooldown em paralelo. Verificação local independente com Pillow: fonte Runner 23 células úteis e última vazia, atlas local Primordial 176 células com margem, hashes Git das duas fontes correspondem a main. Não foi possível executar Godot localmente (binário indisponível). Build #116 pendente e #112 ainda em execução na consulta; nova CI e APK pendentes.


## Etapa de estabilidade 0.60 — validação independente (jogo permanece 0.59.0)
- Confirmados localmente os blobs Git dos três PNGs originais e dos dois scripts de preparação. Executados ambos os scripts idênticos a main: Runner 23 poses, SHA-256 d27ecd90591443e4609023d4c668724e374caff8d29667b65b826c026fc0c197; Primordial 176 poses, SHA-256 fd664a291d61943859bdfea10ada434723e2520fd7c2309b6bb2e4dfbd7ff70c. Sem mudança de resolução, arte ou gameplay. Godot não disponível localmente.
- Workflow Monster preflight separado do Android, sem renderização de mapas, SDK ou importação de áudio. Executa as preparações reais e um teste isolado de runtime com as texturas reais, contato de ataque, esquiva, recuperação imóvel e interrupção. O projeto isolado não substitui os testes completos nem comprova FPS mobile. A execução está pendente. Não dispara nova compilação Android por alteração exclusiva dos arquivos desta validação; mantém a fila da 0.59.0. Build #117 pendente; #112 ainda importando recursos na consulta. Log do job em andamento indisponível (404). Não aumentar a versão de jogo antes de validar.


## 0.60 — build 117 aprovado e cache de assets processados
- Build #117 da 0.59.0 concluído com sucesso em 07/12/2026 às 17:41 BRT. APK publicado, assinatura anterior confirmada e testes completos de combate, atlas Runner/Primordial, captura visual, balanceamento e simulação de hordas aprovados. Teste físico Android pendente. Preflight independente também aprovado.
- Cache exato por SHA-256 dos scripts de geração, SVGs de origem, world_plans e plataforma; sem restore parcial. Armazena as duas pastas geradas de arte/áudio antes da importação Godot. Verifica cada arquivo com provenance.json, licenças, conjunto de arquivos, famílias essenciais e variantes gráficas. Cache incompleto/corrompido é descartado e recriado; cache ausente ou expirado também. Pacotes opcionais faltantes não são fixados no cache. A primeira execução preenche o cache; a segunda com mesmas entradas mede o reaproveitamento real. O cache é por pacote (não por arquivo individual) e pode ser removido pelo GitHub.
- Runner e Primordial são regenerados separadamente em cada build (rápidos); alterações apenas no código ou nesses monstros não invalidam o pacote de ambientes e áudio. Testes offline dos importadores, importação Godot, testes completos, benchmarks, capturas e assinatura mantidos. Sem alteração na versão 0.59.0, conteúdo ou qualidade do APK. Novo pipeline ainda não validado.


## 0.60.0 — substituição exclusiva dos três monstros
- Civil 01, Infectada hospitalar 02 e Primordial são as únicas artes de seus arquétipos walker, runner e brute não chefe. Removido o carregador de 24 quadros genéricos, seu desenho de ataque/cadáver, a importação de sprites genéricos e o retorno silencioso aos SVGs antigos. As cores originais são preservadas (exceto feedback de combate). Seleção de quadro, animações e comportamento anteriores mantidos. Chefes configuram sua arte antes da inicialização; os outros seis arquétipos preservam sua arte até terem substitutos. Arquivos-fonte vetoriais históricos mantidos no repositório nesta etapa para não apagar dependências não verificadas. PNGs brutos de apresentação de Runner/Primordial excluídos do APK, atlas processados preservados.
- CI exige os três atlas reais e valida que ataque e morte usam a mesma textura de cada família; impede exportação com os quadros genéricos antigos. Cache não aceita imagens legadas; continua validando assets e licenças. Versão/código Android 0.60.0/90, mesmos package ID e assinatura. Validação nova pendente; não anunciar APK antes da aprovação.


## 0.61.0 — roster de duas famílias, Predador 02
- Atlas aprovado localmente extraído do poster original 2079×756 RGB, oito linhas e 22 poses por linha, PNG RGBA 2816×1024, células 128×128, 176 recortes não vazios e margens verificadas. SHA-256 do atlas: 62e4f5872e91ae46f09e155bf0e1f7021d54f36a2a603053893a55ed089c4370. Máscara aproximada do fundo escuro; sprites nativos não reamostrados, ângulos aproximados e alguns contornos ainda precisam refinamento. Primordial preservado.
- Campanha, operação e sobrevivência redirecionam todos os inimigos comuns a Predador ou Primordial. Chefes mantêm mecânicas e usam variantes visuais dos mesmos dois atlas. Arquétipos históricos mantidos para regressões, sem aparição em jogo normal. Predador usa a seleção direcional existente e dois ataques próprios; HP 54, velocidade 125, dano base 8. As regras de progressão de missões e chefes permanecem.
- Transferência binária do PNG local bloqueada: CI exige o arquivo exato assets/art/predador02/predador.png, verifica SHA-256 e não publica APK parcial. Integração de código preparada, testes novos ainda pendentes. Build #119 da 0.60.0 anterior aprovada, não contém esta mudança. Fontes/rotinas antigas não apagadas fisicamente por dependências de testes e preloads.

- Capturas de lineup e movimento agora mostram apenas as duas famílias, além de captura própria das oito direções e ações do Predador. Teste adicional verifica spawn real dos dois monstros em missão. A compilação está condicionada ao upload do PNG exato.


## 0.61.1 — importação automática do Predador
- O usuário enviou a folha original de apresentação, não o atlas processado. Blob Git 4a5f5679f27bd769933a6dc8ed6d854dc2837b7e, 2042500 bytes; corresponde ao original local de 2079×756 RGB. Build #121 e preflight #4 falharam na ausência do PNG processado. Agora ambos executam a extração determinística em CI, verificam SHA-256 da fonte e dos pixels RGBA, 176 células e margens; PNGs podem ter bytes comprimidos diferentes dependendo da versão do codificador. Fonte de apresentação não entra no APK. Não é necessário novo upload.
- Versão 0.61.1/código 92; integração dos dois atlas mantida. Teste de spawn aguarda o primeiro frame de física. Verificação do PNG antes e depois dos testes. Validação Godot e APK desta versão pendentes.


## 0.61.2 — ajustes precisos e validação da dupla
- Build #122 e preflight #5 da 0.61.1 aprovados, APK assinado publicado e cache reutilizado. O único contato com margem detectado pelo extrator era linha E, coluna 14 (índices base zero). Ampliada somente essa janela em um pixel no gutter escuro, antes da divisória. Reextração local completa: 176 células, nenhum contato com borda e SHA-256 RGBA idêntico b5e6a34b1efc0131c1cd65edd3612a9c56cca052e3f881c99147f11fe1655b94. Sem alteração visual dos pixels; não promete corrigir poses artisticamente aproximadas. Contato futuro com borda passa a bloquear importação.
- Direção angular e linha da animação permanecem fixas durante preparação e recuperação dos dois monstros. Predador recebe passos e sons mais leves/rápidos usando áudios existentes; não emite poeira de impacto do Primordial. Dano, alcance, velocidade, vida, atlas e progressão preservados. Benchmark atualizado para 75% Predador e 25% Primordial em 8/32 inimigos, não mais arquétipos históricos. Preflight testa contato real, alcance diferenciado, esquiva, recuperação, interrupção e morte do Predador. Testes novos pendentes. Sem medição Android física.


## 0.62.0 — escala visual corrigida em gameplay
- Build Android #123 e preflight #6 da 0.61.2 aprovados; APK publicado. Print de teste do usuário mostra os dois monstros pequenos frente ao cenário. A causa é a escala de desenho combinada com as margens do atlas de 128px e câmera 0,84. Primordial: 144 → 201,6 unidades (+40%); Predador: 120 → 150 (+25%). Aumento uniforme em todos os 176 quadros, incluindo morte, com centro do desenho e deslocamento de impacto/queda preservados. Chefes herdam a escala correspondente sem perder os multiplicadores existentes. Sombras de contato acompanham a escala e o deslocamento; avisos de ataque, colisores (15/19), alcance, vida, velocidade, dano, câmera e lógica do jogo permanecem inalterados. Não foi aumentado o número de pixels nativos, nem gerado novo asset. Possível sobreposição visual em combate próximo deve ser verificada no Android antes de alterar física ou alcance.
- Testes de escala/centro/sombra, transformações, raio físico e alcance real em missão; captura monster_scale_gameplay.png com câmera/HUD originais e os dois monstros próximos do jogador. Ajustes de espaçamento das capturas de inspeção. Testes novos pendentes. Próximo asset: personagem jogável, com animações direcionais adequadas a mira, disparo e recarga; não implementado nesta etapa.


## Operador 01 — validação prévia do novo personagem (jogo permanece 0.62.0)
- Android #124 e preflight #7 aprovados. Sheet original gerada 2079×756 RGB com 22 poses por linha em oito linhas. Extração local para 2816×1024 RGBA, 176 células 128×128, dimensões nativas de recortes 35–91 × 29–93, sem reamostragem. Máscara aproximada com três contatos na borda original, não equivale a 176 animações direcionais verificadas. Pixel SHA-256 9ba03c7da402c0807c927265326c3586847ca667d009bed061b9162fa43772a9.
- A arma, corpo e clarão estão fundidos e algumas direções de disparo não correspondem às linhas. Não substituir a arte de produção por essa sheet: preserva-se o sistema twin-stick, armas, recarga e equipamento. Adicionada preparação determinística e workflow independente de inspeção, com arquivo original exigido para certificar pixels. Transferência direta de binário indisponível, fonte ainda não enviada. Não há alteração de gameplay nem APK novo nesta etapa. Próximo passo técnico: separar as camadas de locomoção/mira/armas e validar estados antes de ativar o personagem.


## 0.63.0 — base de animação do operador
- Android #125 e preflight #8 aprovados para 0.62.0. Workflow de conceito #1 concluiu sem importar o PNG, ausente no repositório; não representa aprovação artística. Mantém a arte jogável anterior. A nova sheet tem arma fundida e não pode substituir com segurança o rig twin-stick completo.
- Separados os canais de direção de mira e deslocamento (oito índices cada), seleção de estado e quadro de tronco/pernas, reutilizando o rig raster existente. Duração visual de disparo limitada ao intervalo real de cada arma, preservando recuperação de armas lentas. Recarga usa duração registrada no início; iniciar recarga, trocar arma ou reiniciar arsenal limpa flash, recoil e animação incompatível. Nenhuma alteração em dano, velocidade, recuo físico, munição, zoom ou sprites dos monstros. Testes cruzam oito direções e oito armas, verificam estados e limpeza; CI pendente. Não é a integração final do novo PNG; fonte ainda ausente.


## Operador 01 — diagnóstico de camadas (versão jogável 0.63.0 preservada)
- Android #126 e preflight #9 aprovados. Workflow de conceito #2 apenas pulou a validação por falta do PNG, portanto não certificou o asset. Corrigido para sinalizar falha explícita se a fonte estiver ausente.
- Executado localmente diagnóstico da sheet aprovada por hash: 72 recortes inferiores, 40 superiores e 64 combinações de mira/movimento, junção de cintura estimada e origem comum (64,64). Verificação de ausência de perda de pixels visíveis durante alinhamento e recomposição exata das partes da mesma pose. Inspeção visual mostra descontinuidades em combinações cruzadas, braços/arma fundidos e direções de mira incorretas. Resultado experimental, não integrado ao jogo nem certificado para disparos ou troca de armas. Script e geração dos relatórios enviados; a CI ainda depende da fonte original. Sem incremento de versão ou alteração do APK nesta etapa.


## 0.64.0 — Operador 01, primeira integração jogável (carabina)
- Fonte original já presente no GitHub; workflow #4 aprovado (hash e 176 células, diagnóstico de camadas). CI prepara atlas idêntico ao preview em assets/art/operator_runtime/operator.png, separado da fonte excluída do APK. Novo renderer em gameplay somente para carabina (índice 3), sem desbloquear armas automaticamente. Tamanho de desenho 112 unidades, câmera e colisões intactas. Usa 8 direções, ciclos de caminhada/corrida, poses de mira limpa, recarga aproximada e reação a impacto. Poses de disparo com clarão embutido 11–13 não usadas; recuo e clarão real continuam sincronizados com o jogo. Corrige diagonais SE/SW de mira/disparo/recarga usando vista lateral e rotação residual. Não é uma separação anatômica final: deslocamento lateral e recarga são aproximações; arma e equipamento continuam desenhados no corpo. As outras sete armas conservam o rig anterior, e as estatísticas de equipamento continuam aplicadas, mas o novo modelo não mostra ainda suas variantes de armadura. Sem alterar progressão, dano, controles, monstros ou balanceamento. Morte/reanimação continuam no sistema existente.
- Seleção de arma centralizada para avanço/retrocesso; corrige caminho anterior do botão de arma precedente que deixava flash/recoil e duração de recarga residuais. Preflight e teste de missão exigem atlas real, selecionam carabina, testam oito direções e estados e troca de arma. Captura de gameplay dedicada junto aos dois monstros. Nova build/testes pendentes; avaliação visual em Android necessária.


## 0.65.0 — Operador 01: ancoragem visual, queda e reanimação
- Android #129, preflight #12 e conceito #5 da 0.64.0 aprovados; APK publicado. Inspeção local do atlas confirmado: calculados 176 deslocamentos horizontais por mediana de pixels opacos próximos da cintura (âncora aproximada), compensados apenas na renderização, mantendo escala 112 e geometria de combate. Não equivale a rig anatômico nem validação visual em Android.
- Integração dos três quadros de queda 19–21 para a carabina, orientação congelada na morte, pose final no chão e sombra deslocada com o corpo. A animação continua quando a física da missão é interrompida pela tela de derrota/revive; controles, tiro e recarga bloqueados quando abatido. Revive restaura estado visual e limpa efeitos antigos, preservando regras e custo de tokens. Sem alteração de armas, progressão, dano, vida, câmera ou monstros. Demais armas conservam seus modelos antigos; não reutilizar rifle fundido como pistola/escopeta. Nova captura e testes de ciclo completo adicionados; validação CI pendente.


## 0.66.0 — correção prioritária da orientação dos monstros
- Relato Android: caminham olhando para os lados. Inspeção das folhas originais: Primordial possui linha SE desenhada para a esquerda e diagonais aproximadas em ambas as famílias. SE do Primordial usa SW espelhada (exceto último cadáver), pequenas compensações angulares diagonais de 12° e residual limitado a 22,5°. Aproximações visuais, não novos desenhos. Preservados os 352 quadros e hashes dos atlas.
- Locomoção usa deslocamento real pós-colisão e atualização imediata do índice direcional, sem lerp ou atraso por hit; direção do alvo somente no repouso, com bloqueio durante golpe e recuperação. Fim/cancelamento do ataque libera a direção no mesmo tick; sem marcha no lugar ao parar. Chefes mantêm direção de especial durante recuperação. Sem mudança física, escala, atributos, alcance ou jogador. Teste isolado cobre 8 direções em ambas as famílias, alvo oposto, virada brusca, impacto, ataque/cancelamento, parada, espelhamento. Captura 32 poses de caminhada/corrida com setas. Godot/Android novos pendentes, correção de perspectiva ainda precisa de teste visual real. 0.65.0 anterior aprovada. Expansão do operador adiada para resolver este bug.


## 0.67.0 — hordas densas e perseguição em grupos
- Referência externa: APK SAS4 2.2.2 inspecionado como ZIP (MapData binários por mapa e modo, recursos de spawn, libnative.so); não foi executado, nem extraídas as regras exatas, nem copiados código, mapas ou assets. Referências públicas de gameplay descrevem emboscadas, ondas e chefes acompanhados por grupos. Implementação original do COLAPSO; não afirmar equivalência exata.
- Limite ativo 32 → 64. Campanha por objetivo 8–14 → 24–48; operação por setor 8/12/16 → 20/32/44; modo clássico 12/18/24 → 24/36/48; sobrevivência inicia 28 e cresce +6 por onda até 180 (antes 14 até 76). Lotes 4–8, intervalo adaptado à densidade e pressão, truncado por cota/limite. Bloqueios não consomem vagas. Mantidos gatilhos, chefes finais, objetivos e regras de recompensa. Pontos claros e alcançáveis, espaçamento 48, preferência por entradas ocultas e octantes alternados, mínimo 240 (fallback 180 fora da operação), sem teleporte de atores ativos. Predador agora flanqueia; Primordial persegue diretamente; convergência próxima, separação espacial de vizinhos em grade 64 a 8 Hz, fase de busca de rota distribuída. Reserva inicial da pistola 48 → 96 e reposição moderada quando baixa a cada 6 abates; ajuste original sujeito a balanceamento. Dois modelos e escala/orientação 0.66 preservados. Testes de grupos reais, caminhos, limite, entradas, e benchmark 8/32/64 no Linux; ainda não executados nesta versão, desempenho Android e balanceamento dependem de validação.


## 0.68.0 — exploração sob ameaça e pressão dinâmica
- Continuidade de 0.67.0. Em campanhas abertas, novas salas/áreas podem disparar emboscadas sem ativar terminais: deslocamento físico acumulado de 180 unidades, movimento atual obrigatório, intervalo de 7 segundos, uma emboscada por zona, até 10 inimigos ativos de exploração e 24–36 spawns adicionais por mapa. Lotes de 3–5, conforme capítulo, Predadores e Primordial ocasional. Entradas ocultas por parede ou fora da cobertura aproximada da câmera, distância mínima 240, células livres e rotas válidas. Se bloqueado, retry sem gastar orçamento/zona. Atores permanecem no mundo ao avançar para objetivos, abates ambientais separados de cotas/chefes e reposição por abate. Não gera emboscadas após todos os objetivos concluídos, preservando janela de extração/VIP. Recompensas normais de abate limitadas pelo orçamento de exploração.
- Cadência de lotes não-endless ajustada por saúde e número de ameaças próximas, pressão limitada a 0,78–1,25; sem reduzir dano ou cota. Preferência por entradas fora de câmera em todos os modos. Implementação original inspirada na experiência de hordas, não reprodução verificada de regras do SAS4. Testes de zona, orçamento, cooldown, movimento, segurança real de entrada e isolamento de contadores em campanha adicionados. Sem mudanças em arte, tamanho, atributos, assinatura ou limite de 64. Testes novos pendentes.


## 0.69.0 — ruído, cerco e reforços dos chefes
- Disparos consumados acumulam ruído; explosões geram pico. Carga limitada a 4, limiar 2, decaimento 0,45/s, alcance local 480. Em exploração de campanha podem disparar emboscada mesmo parado, sem exceder orçamento, cooldown, zona única, limite de 10 ou entradas ocultas da 0.68. Atores existentes já perseguiam o jogador; não é um sistema de stealth/sensores por inimigo. Sem ruído para tiro seco.
- Predador/Primordial, quando sem rota ou presos e com obstáculo destrutível no raio frontal, comprometem golpe contra porta/barricada/barreira comum; contato revalidado no fim do windup, 12/34 dano ao cenário, sem dano adicional ao jogador; stagger interrompe. Usa pipeline de destroços e revisão de navegação. Portões de missão e objetos de loot não são alvos. 
- Chefes chamam até 3 reforços na fase 2 e 5 na fase 3, com retry de entrada e cap global 64, sem novos chefes nem cotas artificiais. Reforços vivos persistem após morte do chefe e devem ser eliminados para liberar objetivo; abates não avançam cota original. Testes reais e unitários adicionados; CI pendente. Implementação original inspirada em SAS4, não equivalência interna verificada. Sem alteração de sprites ou assinatura.


## 0.70.0 — filas naturais, navegação e correção de regressão
- Build #133 (0.68.0) aprovado e APK publicado. #134 (0.69.0) falhou no slice_test: teste antigo de destruição duplicada acessava Object liberado após await process_frame introduzido pelo teste de brecha. Logs confirmaram PASS de ruído, reforços reais e ataque à barricada antes da falha. Movido teste de idempotência para antes da liberação, guard de validade no pipeline de dano. Não ocultar erros de CI.
- Inteligência coletiva: direção da rota real (próximo waypoint além de 25 unidades) define fila. Vizinhos à frente na mesma faixa (até 58 unidades, largura lateral de 25) reduzem velocidade local entre 32% e 100%; não interfere em aproximação final abaixo de 90 unidades, não afeta vizinho lateral ou traseiro. Flanqueamento suspenso em fila congestionada; separação lateral menor e checagem de célula livre antes de desvio. Reutiliza resultado da busca de rota alternativa, evitando A* duplicado. Detecção de travamento relativa à velocidade desejada. Sem mudança nas velocidades base, dano, cotas, limite de 64 ou assets.
- Testes de fila, mudança de direção em curva, liberação de fila real e fatores finitos no benchmark de 8/32/64. Novos testes e regressão completa ainda pendentes. Regras próprias, não reprodução certificada de SAS4; validação visual/mobile necessária.


## 0.71.0 — personalidades de perseguição e diretor contínuo
- Android #135 e preflight #18 da 0.70.0 aprovados; regressão de destruição resolvida. Cinco funções Predador (perseguidor, flanco esquerdo/direito, interceptador, cauteloso) e duas Primordial (rompedor e perseguidor pesado), distribuição estável por slot; chefes preservam comportamento próprio. Interceptador antecipa velocidade do alvo em 0,55 s, até 110 unidades, com validação de rota existente e convergência abaixo de 150. Cauteloso utiliza 60% do deslocamento lateral e 84% da velocidade quando distante (acima de 180); volta ao máximo em combate. Rompedor pode atacar cobertura comum frontal mesmo havendo rota alternativa. Fila mantém prioridade sobre flancos/interceptação. Não são novos modelos nem novos atributos permanentes.
- Diretor contínuo de cadência: saúde, densidade próxima e munição atual modulam pressão 0,78–1,25, mudança máxima 0,10/s. Estados recuperação, sustentado, ataque. Sobrevivência combina com adaptação histórica por onda, limitada a 0,78–1,30. Sem alteração de dano, vida, cotas, limite ativo 64, recursos de arte, controles ou assinatura. Testes de papéis reais, previsão limitada, convergência, suavização, recuperação e escassez de munição; benchmark valida limites e atribuição dos papéis. Validação CI desta versão pendente; original, não equivalência comprovada com SAS4.


## 0.71.1 — correção do ambiente isolado
- Android #136 da 0.71.0 aprovado e APK publicado. Preflight #19 falhou porque enemy.gd agora depende de horde.gd, ausente na cópia isolada. Incluída dependência e gatilho para mudanças do diretor. Sem mudanças de gameplay ou assets; nova validação pendente.

## 0.72.0 — perseguição responsiva e rota junto a obstáculos
- Preflight #20 da 0.71.1 aprovado; Android #137 ainda em execução na inspeção inicial. Corrigida parada por proximidade através de paredes: só interrompe avanço por distância se houver linha de visão. Mantém as rotas válidas e a colisão física; sem atravessar obstáculos. Ao trocar o alvo, descarta rota e flanco antigos. Alvos móveis podem antecipar recálculo quando deslocados 96 unidades, com intervalo mínimo de 0,24 s para esse gatilho; revisões de navegação e bloqueios continuam independentes. A direção e distância para iniciar ataques são atualizadas após o movimento real. Testes de regressão para proximidade ocluída, limites de recálculo e primeiro alvo. Sem mudanças nos assets, cotas, dano, velocidade base, assinatura ou ID do aplicativo. CI e teste manual pendentes.

## 0.73.0 — apoio lateral em combate coletivo
- 0.71.1 Android #137 aprovado; 0.72.0 preflight #21 aprovado, Android #138 em execução na inspeção inicial. Predadores em fila a 72–150 unidades do alvo escolhem apoio lateral pelo espaço disponível, com desempate estável pelo slot; o vetor mantém componente de avanço e não altera a velocidade base. Só executa com linha de visão, duas células livres e raio local desobstruído; cancela junto ao alcance de ataque, troca de alvo ou desobstrução da fila. Primordial, chefes, limites de 64 ativos e 180 por onda, assets, dano, assinatura e ID permanecem iguais. Testes puros e cena real de atribuição/liberação; benchmark verifica vetor finito e limitado; CI exige marcadores 0.72 e 0.73. Validação de execução e Android pendente; comportamento original, não equivalência comprovada com SAS4.

## 0.73.1 — correção da regressão de teste de apoio lateral
- Android #138 da 0.72.0 aprovado; preflight #22 da 0.73.0 aprovado. Android #139 falhou em Validate twin-stick gameplay: fixture de escolha lateral assumia orientação contrária a Vector2.orthogonal() do Godot. Usa agora a base perpendicular real, verifica desempate e desvio de ambos os lados ocupados por produto escalar, além do avanço frontal. A cena de teste usa posição inicial já exercitada pela fixture 0.70 para gerar os dois atores antes de posicionar o jogador a 110 unidades. Não reduz cobertura, não altera código de gameplay, assets, assinatura ou ID. Nova CI pendente.

## 0.74.0 — atualização integrada de inteligência coletiva e navegação
- Consolida recuperação local de bloqueios com seis direções de avanço, validação por célula, raio e test_move, duração de 0,30 s, recálculo por falta de progresso projetado e tolerância maior para filas. Nunca cria caminho se não houver rota/visibilidade nem ignora colisão. Histerese de alvo VIP evita oscilações; escolta derrubada deixa de ser selecionada.
- Coordenação em tempo real por alvo: até seis ataques normais em preparação, até dois por octante; até dois rompimentos simultâneos por cobertura. Liberação automática ao terminar/interromper/morrer; chefes e fixtures independentes preservados. Portões protegidos continuam imunes. Distribuição de entradas penaliza saturação de octantes vizinhos e preserva ocultação, distância, ocupação e rota válida.
- Picos de até dez inimigos por grupo em intensidade >=3, pressão >=1,12 e menos de 32 ativos; cotas e limite global de 64 preservados. Cache de até 384 rotas por par exato de células, incluindo falhas, cópias independentes e invalidação em alterações de geometria. Benchmark 8/32/64 registra acertos/erros do cache, limites de recuperação e capacidade; CI exige testes de reservas, liberação, recuperação, distribuição, picos e cache. Sem alterações de atlas, atributos base, assinatura ou ID. Implementação original inspirada no ritmo de SAS4; CI e teste real Android pendentes.

## 0.75.0 — ambiente, iluminação e física ambiental integrados
- Sorteio por partida com RNG visual independente: 45% dia, 20% crepúsculo e 35% noite; perfis internos/externos, luz do operador adaptativa, chuva com variação suave, vento multidirecional, respingos discretos e clarão atmosférico suave em chuva forte. Sem ciclo acelerado durante missão nem alterações de loot ou dano.
- Fontes fixas de teto, pátio e emergência em todos os mapas, seleção por proximidade e sala ocupada. Pool de 2/3/5/8 luzes por qualidade, duas luzes transitórias de explosão (uma em qualidade baixa/média), flash posicionado na boca da arma quando desobstruída. Mantém máximo de dois mapas de sombra, 96 oclusores e sombras seguindo objetos físicos. Âncoras são visuais, sem bloqueios novos.
- Caixas móveis recebem inércia e impulso de explosão com atrito, limite de velocidade, colisão e zona autorizada; atualização da navegação e limpeza na destruição preservadas. Fragmentos com trajetória vertical balística, rebote por material e limite de 64. Sem ragdoll integral nem física 3D; implementação 2D econômica. Testes de iluminação, contraste, âncoras, luzes transitórias, fragmentos, caixa e benchmark de limites. Capturas CI comparáveis dia/crepúsculo/noite chuvosa. 0.74 preflight #23 aprovado; Android #141 ainda em execução na inspeção inicial. CI 0.75 e teste em aparelho pendentes.

## 0.75.1 — precisão numérica e estabilização de destroços
- Android #142 da 0.75.0 falhou na asserção de trajetória e rebote; importação e testes 0.73/0.74 passaram. Corrige provável resíduo de ponto flutuante na altura final: extremos retornam zero exato, altura nunca negativa, restituição e fases limitadas. Teste exige picos corretos com tolerância numérica e 101 amostras finitas acima do chão. Não altera layout, assets, cotas, assinatura ou ID. Nova CI pendente.

## 0.80.0 — Advanced Environment & Physics
- Lanterna direcional original com halo próximo, direção suavizada pela mira, alcance noturno maior e mesmo limite de dois mapas de sombra. Luzes fixas com histerese, entrada gradual, prioridade à sala ocupada e sem reativação redundante de sombra. Mantém seleção aleatória dia/crepúsculo/noite da 0.75.
- Camada ambiental independente, poças externas fixas com acúmulo/secagem gradual, reflexos especulares simulados de fontes próximas, ondulações, neblina rasteira, drenagem, fissuras e manchas, todas sem alterar geometria. Três texturas SVG originais; não são reflexos físicos/volumetria reais. Chuva em coordenadas do mundo, vento suavizado, nuvens e trovão após clarão. Áudio de trovão e passo molhado são Foley procedural offline, não gravações reais.
- Física híbrida de corpos: mantém sprites e poses de morte, massa relativa Primordial 2,7 e Predador 1,0, impulso e deslizamento pós-queda com consulta de forma, atrito e parada em colisão; sem esqueletos articulados ou ragdoll integral. Impacto de explosão decai com distância sem alterar dano base. Caixas com massa por área e atrito molhado, fragmentos assentados limitados, fumaça movida pelo vento com teste de parede e expiração.
- Ajuste adaptativo somente Android: reduz orçamento opcional após duas janelas de 3 s abaixo de 43 FPS e recupera após cinco acima de 57 FPS, sem mudar configuração salva ou mecânica. Limites: 96 poças, 36 bancos de neblina, 36/9 visíveis, 80 fragmentos assentados, 24 nuvens de fumaça; mantém limites anteriores e ID/assinatura.
- Novos testes de estados, geometria, áudio, massa, orçamentos e captura real noturna. CI 0.75.1 #143 em execução na inspeção inicial; validação 0.80 e qualidade/temperatura/FPS em aparelho real pendentes. Não há novos modelos de arquitetura, vidro quebrável, vegetação animada ou ragdoll articulado nesta entrega; mapas e assets de personagens preservados.

## 0.81.0 — Advanced Environment & Physics 2.0
- Base 0.80.0 confirmada: preflight #24 e Android #144 aprovados. Aplicadas recomendações oficiais Godot 4.6: CanvasTexture com normal/specular em poças no Alto/Ultra e fallback difuso; alturas virtuais das luzes; consultas cast_motion e verificação de destino para caixas; redução de redesenhos ambientais por qualidade. Referências: https://docs.godotengine.org/en/4.6/classes/class_canvastexture.html ; https://docs.godotengine.org/en/4.6/classes/class_physicsdirectspacestate2d.html ; https://docs.godotengine.org/en/4.6/tutorials/performance/gpu_optimization.html .
- Índice espacial de telhados para impedir gotas e vento visual sobre interiores, incluindo polígonos; neblina com margem de movimento e nove amostras de área; vegetação decorativa original animada por vento, sem colisores novos. Corrige acúmulo de umidade por alvo de saturação, ondulação sem chuva e reflexos manuais de fontes internas. Luzes mantêm slots, atenuam contribuição de fontes ocultas sem sombra real e preservam dois mapas de sombra; redução de vazamento aproximada, não oclusão perfeita por pixel.
- Caixas verificam percurso e destino, inércia processada antes do novo empurrão, atrito molhado apenas externo. Corpos reutilizam consulta de forma e limpam velocidade residual. Cápsulas ejetadas com queda, rebote visual, limite 48, persistência 12 s e raio contra paredes. Assets novos originais SVG, sprites atuais preservados. Testes e captura de materiais molhados adicionados; build e inspeção Android real pendentes. Sem promessa de perfeição visual, ragdoll articulado, vidro quebrável ou novos mapas nesta versão.

## 0.82.0 — destruição ambiental, fogo e transferência de impulso
- Vidros de fachada destrutíveis em segmentos externos de salas clínicas de mapas globais, até 14 por mapa; preservam a geometria até quebra, não substituem portões ou paredes compartilhadas. Dano, rachaduras, fragmentos, remoção de colisão, revisão da navegação e rompimento por inimigos. Textura SVG original de vidro e fogo. Som de vidro usa efeito existente com pitch, não gravação específica.
- Incêndios visuais temporários de barris, limite 8, fumaça periódica, extinção acelerada por chuva externa e luz reutilizando os dois slots transitórios (explosões têm prioridade). Não causam dano adicional nem propagação; evitam alterar balanceamento.
- Transferência de impulso entre caixas em contato real, fila aplicada após iterar, sem recursão e sem atravessar paredes; zonas autorizadas preservadas. Sombras ambientais projetadas aproximadas conforme dia/crepúsculo/noite e nuvens; sem novo mapa de sombra. Testes de vidro, navegação, fogo, chuva, sombras e captura; benchmark inclui limite de incêndios. Preflight 0.81 #25 aprovado, Android #145 em execução na inspeção inicial. CI 0.82 pendente; ragdoll articulado não implementado.

## 0.83.0 — materiais iluminados e física corporal híbrida
- Quatro materiais CanvasTexture no Alto/Ultra (parede, industrial, clínico, estrada), mapas normais e especulares originais compartilhados, raster difuso existente preservado e fallback nos níveis baixos. Cabos e tubulações em paredes longas, sem colisão nova. Validação de fachada em três amostras ao instalar vidro.
- Corpos recebem novas forças de explosões posteriores sem dano, loot, kill ou score; velocidade limitada a 90, rotação visual amortecida, contato com parede por cast_motion e get_rest_info, deslizamento e rebote dissipativos. Mantém poses e sprites originais, não é ragdoll articulado; corpos não bloqueiam jogador nem hordas. Sem alteração de dano.
- Testes de mapas de materiais, resposta ao contato, repetição de impulso, repouso e limite de rotação; benchmark mantém orçamento de quatro materiais. Preflights 0.81 #25 e 0.82 #26 aprovados; builds Android #145 e #146 pendentes na inspeção. CI 0.83 e teste visual Android pendentes.

## 0.84.0 — circuitos elétricos e impactos ambientais
- Até 18 equipamentos existentes associados às luminárias próximas, falha temporária por impacto com oscilação gradual e recuperação, arcos e indicadores de estado; não altera objetivos, colisão, dano ou dificuldade. Eventos limitados e sem alteração da geometria. Efeitos originais procedurais de metal, madeira, vidro e eletricidade, cache em memória, reserva de vozes de combate preservada. Sem alegação de gravações reais.
- Marcas de impacto limitadas a 96, arcos a 12, efeitos específicos por material, fumaça usando cobertura do próprio ponto em vez de posição do jogador. Testes de falha, recuperação, drenagem de eventos, áudio offline, cobertura e orçamentos. Preflight 0.83 #27 aprovado e importação de recursos passou; Android #147 em execução. #145 e #146 cancelados na fila; validação 0.84 pendente. Ragdoll articulado e validação física Android continuam pendentes.

## 0.85.0 — auditoria integrada Advanced Environment & Physics
- Android 0.83 #147 aprovado integralmente (importação, slice, balanceamento, benchmark, capturas, APK). 0.84 #148 em execução na inspeção. Sem conteúdo novo ou mudanças de balanceamento.
- Clima externo independente da cobertura do jogador, mantendo intensidade local e áudio atenuados. Névoa externa independente da posição do jogador; vento externo continua atuando sobre fumaça em áreas sem teto. Relâmpagos e trovões ocorrem mesmo com jogador abrigado, sem clarear o interior. Configuração reinicia o pulso. Cobertura do vento verifica os dois extremos.
- Luzes transitórias priorizam explosões próximas e incêndios mais próximos, sem slots perdidos por efeitos distantes. Redesenho elétrico final garantido na recuperação. Tier adaptativo controla frequência de iluminação, normal/specular da geometria e orçamento atmosférico imediatamente. Sem mudança do perfil salvo.
- Queda inicial dos corpos usa sweep da forma, caixas mantêm impulso em delta zero, vidro conserva formato dos fragmentos assentados, marcas expiram em 24 s e impacto de vidro ganha Foley específico. Testes de integração e limites adicionados. CI atual e teste visual/performance em Android real pendentes. Ragdoll articulado e validação subjetiva do áudio continuam fora desta estabilização.

## 0.86.0 — segunda auditoria ambiental, sem conteúdo novo
- Logs Android #147 (0.83) confirmam aprovação e CPU média 0,703/1,435/2,358 ms com 8/32/64 atores (Linux headless, não FPS Android). Aviso ObjectDB no encerramento de benchmark/captura: causa não confirmada. Testes liberam caches estáticos de Foley no encerramento para eliminar uma possível retenção; não afirmar correção do aviso sem novo log. #148/#149 pendentes na inspeção.
- Orçamento de oclusores respeita tier efetivo e mudança estacionária; desativação limpa oclusores, reativação recalcula, destruição atualiza contador imediatamente. Semente visual também controla vento; partículas elétricas distantes não consomem orçamento. Raios de cápsulas, fumaça do cano, clarão e fragmentos limitam posição antes de paredes, tratam início dentro de colisor e impedem deslocamento inverso. FX ignora delta não positivo. Testes de regressão de orçamento, seed, raios e fragmentos. Sem alterar dano, progressão, sprites, assinatura ou mapa. Validação CI e visual em dispositivo pendentes.

## 0.87.0 — correção do operador e controle twin-stick
- Preserva a imagem original 2079×756, 8×22 poses e atlas 2816×1024 sem reamostragem. Não ativa o recorte experimental de cintura: arma e corpo continuam fundidos no conceito. Carabina mantém atlas em repouso e locomoção compatível; deslocamento lateral/diagonal, disparo e recarga em movimento usam o rig existente em camadas com pernas e torso independentes. Retenção visual de 0,32 s durante movimento reduz trocas rápidas. A diferença visual entre rigs ainda pode ser perceptível; não afirmar novo rig de arte separado.
- Queda de todas as armas usa a animação de três quadros, orientação travada, sombra orientada, corpo permanece no chão e revive limpa estados. Troca de arma bloqueada quando caído. A pose final é compartilhada e não distingue todas as armas. 64 combinações de direção e mira, oito armas, limpeza no revive e captura lateral/recarga adicionadas. Preserva colisões, munição, atributos, IA, mapas e assinatura. Build 0.86 em andamento na inspeção; CI 0.87 e teste visual pendentes.

## 0.88.0 — Mobile performance recovery
- Base 0.87.0 Android #151 aprovada; usuário relatou queda de desempenho no aparelho. Sem remoção de conteúdo: preserva assets, resolução dos arquivos, quantidade de inimigos, física, IA, spawn, mapas, armas, clima, iluminação, efeitos e HUD. Mantém GL Compatibility. Referências oficiais Godot 4.6: https://docs.godotengine.org/en/4.6/tutorials/2d/2d_lights_and_shadows.html ; https://docs.godotengine.org/en/4.6/classes/class_canvasitem.html ; https://docs.godotengine.org/en/4.6/tutorials/rendering/multiple_resolutions.html ; https://docs.godotengine.org/en/4.6/classes/class_performance.html .
- Android: região de desenho conservadora com margem 320 e histerese de 100; culling de paredes, props, pisos, detalhes, polígonos, entulho e decalques sem mutar o mapa ou nav. Efeitos fora de câmera continuam com vida e física, apenas não são desenhados. Art de inimigos e corpos fora de tela é ocultada com margem de 300, fase de animação e simulação mantidas. Luzes sem interseção de alcance são ocultadas; clarão sem energia é desligado; setters de luz deixam de reenviar valores iguais; sem nova redução de limites de qualidade. Benchmark passa a exercitar região de desenho.
- Em Android com resolução física acima de 1,5× o número de pixels da base lógica, usa viewport de base (1280×720, aspecto existente), restaurando modo ao sair. Reduz fill-rate em telas densas; pode suavizar imagem final, não comprime nem reduz texturas. Escalonamento adaptativo de qualidade existente permanece. Logs locais a cada 12 s registram FPS, draw calls, objetos, memória de vídeo se suportada, tier e atores; sem telemetria externa. Testes de culling e preservação da navegação, efeitos fora de tela, fases e decisão de resolução. CI e ganho real Android ainda pendentes; não prometer FPS ou porcentagem medida.

## 0.89.0 — identidade visual e carregamento
- 0.88 Android #152 e preflight #30 aprovados. Integração de wallpaper, logo, ícone Android e loading com recurso real via ResourceLoader assíncrono, estado de erro e bloqueio de transições duplicadas. Preserva menu, missões, progressão, assinatura e otimizações 0.88. Painéis semitransparentes e proporção preservada. O loader substitui a barra fixa da arte por barra real, não simula progresso. Sem animação extra durante gameplay.
- Quatro WebP originais preparados localmente; transferência binária bloqueada no ambiente. Pasta assets/art/branding pronta, manifesto SHA-256 e preparo no CI para splash/launcher. Fallback mantém compilação executável enquanto os originais não forem enviados. Validação 0.89 pendente; não confundir código de integração com imagens efetivamente presentes.

## 0.89.1 — identidade visual completa
- Quatro PNGs recebidos do autor, hashes Git comparados byte a byte com os originais locais. Renomeados para wallpaper.png, loading.png, icon.png e logo.png sem reencodificação. SHA-256 e dimensões obrigatórios no CI; splash e ícone Android configurados diretamente nos arquivos do projeto, sem mutação de configurações no build. Todos os assets originais agora presentes, sem duplicação. Verificação de carregamento real menu→campanha, bloqueio de duplicatas, progresso monotônico e recursos obrigatórios. Build final pendente; nenhuma mudança em mapas, gameplay, assinatura ou otimizações 0.88.

## 0.90.0 — revisão de combate e apresentação após teste do usuário
- Velocidade base do jogador 230→200 (-13,0%), mantendo modificadores de equipamento e classe. Predador e Primordial +20% de tamanho visual (180 e 241,92 unidades de célula de desenho), sem alterar colisão, navegação e alcance; outros modelos vetoriais +20%. Mantém atlas nativos e poses aprovadas, acrescenta deslocamento/rotação/escala contínuos sutis entre quadros de locomoção, não cria novos quadros anatômicos. Não altera IA ou dano.
- Faca: pose independente de 0,32s com preparo, corte, retorno, braço e lâmina desenhados no rig existente; pés seguem movimento, heading travado no início, troca de arma/tiro cancela pose. Mantém cooldown, dano, alcance e munição. O atlas original não contém faca; a pose usa arte vetorial durante ação. Remove sobreposição automática do modelo de classe (provável objeto branco da captura), usa overlays equipados escurecidos e mantém identidade/atributos/inventário. Preview habilita atlas carabina.
- Luminárias com histerese maior e fade-out antes de reposicionar slot, energia suavizada e preservada em culling. Mantém orçamento original de luz/sombra; não garante ausência de todo artefato visual sem teste Android. Testes de faca/velocidade e expectativas de escala revisadas inclusive preflight. CI e inspeção visual pendentes. Base 0.89.1 Android #155 e preflight #33 aprovados.

## 0.90.1 — auditoria dos sete problemas
- Preflight 0.90 #34 aprovado; Android #156 em teste de jogabilidade na inspeção. Corrige disparo contínuo interrompendo faca: bloqueia novos tiros durante os 0,32s da ação, retomada automática depois, sem mudar dano, cooldown da faca ou consumo de munição. Operador caído não usa faca. Troca de arma continua cancelando pose.
- Luzes em transição avaliam visibilidade no ponto realmente ocupado e não no próximo destino; fade até zero antes de reposicionar, restauração ao entrar em vista e fade ao perder alvo. Orçamento anterior preservado (sem novos nodes de luz; slots em fade podem permanecer brevemente visíveis após reduzir tier). Testes de missão real e troca de luz fora da tela; três capturas das fases da faca sem armadura. Escala e velocidade confirmadas no código, preflight de escala aprovado. Objeto branco: sobreposição automática retirada na 0.90, causa provável, requer inspeção da captura. Fluidez ainda limitada pelos quadros nativos. CI atual e Android real pendentes.

## 0.92.0 — ruas iluminadas, animação, física e economia
- Base 0.90.1 Android #157 aprovado. Prioridade de luminárias externas ao ar livre, maior densidade de âncoras, energia dia/crepúsculo/noite 0,45/1,05/1,50 e atenuação externa mínima 0,72 quando a visão é bloqueada. Glow aditivo estático pequeno em postes, sem luzes PointLight2D adicionais ou sombras novas. Glow é aproximação visual, não iluminação física com oclusão. Referência Godot 4.6 2D lights and shadows: https://docs.godotengine.org/en/4.6/tutorials/2d/2d_lights_and_shadows.html .
- Cadência direcional +24%, histerese caminhada/corrida evita alternância rápida, oscilações menores; mantém 3 poses originais por ciclo, não cria quadros novos. Física de impacto acumula parte do impulso, dissipa na parede, resistência diferenciada e atrito de cadáver reduzido em piso externo molhado. Sem alterar dano ou tamanho de hitbox. Referência CharacterBody2D: https://docs.godotengine.org/en/4.6/classes/class_characterbody2d.html .
- Dinheiro de chão com RNG independente (não interfere em sorteio de armas/caixas): Predador 22% de $6, pesado 35% de $12, caixa/móvel 15% de $8, chefe $24, máximo 24 simultâneos. Recompensas de missão, suprimentos e preços preservados; impacto econômico deve ser testado em partidas. Asset SVG original de maço de notas e Foley procedural exclusivo de papel e moedas, não gravação real. Testes de distribuição, coleta, som, luz, gait e atrito. CI e avaliação no Android pendentes.

## 0.92.1 — correção de compilação
- Android #158 falhou na etapa Validate twin-stick gameplay: GDScript não infere os tipos de `defeated_boss` e `wet` quando expressões envolvem objetos dinâmicos. Ambos passam a bool explícito; a consulta de cobertura só ocorre com corpo em movimento. A falha de atribuição de profile_path e timeout eram consequências da falha de carregamento de mission.gd. Nenhum recurso, valor de economia, animação ou luz removido. CI agora verifica sintaxe dos scripts afetados antes do teste de jogabilidade. Novo build pendente.

## 0.92.2 — revisão de regressão econômica
- Android #159 passou as verificações de sintaxe adicionadas em 0.92.1, mas falhou em extraction and single save: o teste de extração mantinha $4 apesar da coleta já exigir $6. A expectativa passa a ser o saldo efetivamente coletado, com teste explícito de $6, remoção do item e impossibilidade de duplicar. Demais expectativas de dinheiro revisadas: os testes de perfil, oficina, campanha e bônus fixo de chefe não dependem do drop aleatório; o teste de chefe usa extração direta sem coleta e preserva $570.
- Corrige dois casos adicionais: limite de dinheiro no chão não descarta recompensa garantida de chefe (reserva um slot e consolida o maço mais próximo em caso de saturação, preservando soma); impulso antigo não permanece após fim do stagger. Teste de saturação verifica total e orçamento; benchmark verifica 24 maços. Nenhum asset, probabilidade, recompensa fixa ou recurso removido. Validação completa CI e teste em Android real pendentes.

## 0.93.0 — interface tática e acervo visual
- Base 0.92.2 Android #160 e preflight #36 aprovados. Dez pranchas de referência analisadas; 85 recortes únicos organizados em atlas 2560×1980, manifesto de regiões e SHA256. Recortes pequenos não são upscales; artes futuras são referências, não novos itens de gameplay. Dez skins SVG de botões, estados, painéis e progressos com molduras chanfradas, cores industriais, textos dinâmicos e componentes reutilizáveis. O tema é compartilhado por menus atuais. Menu com retrato (quando atlas disponível), ícones, seis cartões de missão, CTA e recursos reais. Dossiê offline com estatísticas, marcos de referência e seções futuras explicitamente planejadas. Não introduz monetização, rede, inventário fictício nem mudanças de combate. CI verifica manifesto, atlas quando disponível, tema e navegação, captura dossiê. Transferência binária do atlas não disponível via conector; código e vetores no Git, atlas preparado para upload único, fallback mantém menu e rotas funcionais. Validação CI e visual Android pendentes.

## 0.93.1 — ajuste do layout e transferência do atlas
- Android #161: importação, gameplay, economia e benchmark aprovados; falha na captura visual por dashboard overflow. Compacta margens, espaçamentos, altura do cabeçalho, cards e largura dos ícones, preserva todas as rotas e botões. Texto de nomes longos recebe ellipsis; preview usa imagem de branding como fallback para evitar renderizar o modelo antigo. Adiciona checagem antecipada de bounds e detalhes no diagnóstico de captura, sem afrouxar limite original 1280×720.
- PNG original 2560×1980 com SHA256 9fa5e60fab363a5a8e3f1c24870abb7696618e1f45888a151bbd5a908baf4b50 confirmado no ambiente local. A imagem WebP reenviada pelo usuário foi reduzida a 2048×1584 e não pode substituir o atlas sem alterar coordenadas. Ainda não há PNG no repositório. Transferência binária exige envio do arquivo original na pasta assets/art/ui_kit. CI atual pendente.

## 0.93.2 — atlas oficial integrado
- Android #162 aprovado antes da inclusão do PNG. Autor enviou o atlas com sufixo (1); Git blob 2b2727e0bbfae2b677dba1f9ac186bd906abbfc2 idêntico ao PNG original local de 1.085.025 bytes (2560×1980 RGBA), SHA256 9fa5e60fab363a5a8e3f1c24870abb7696618e1f45888a151bbd5a908baf4b50. Renomeado atomicamente para o caminho esperado sem reencodificação. CI exige atlas íntegro e valida 85 regiões, estados vetoriais e navegação. Novo build com imagens e capturas pendente; nenhuma mudança de gameplay.


## 0.94.0 — tela expandida e acervo visual
- Tela expandida e modo imersivo Android, menu nativo e Ultra nativo até 4 milhões de pixels; redução adaptativa em missão sob carga. VSync preservado; FPS depende do aparelho.
- Painel de campanha compacto, missões expansíveis, briefing real e botões de navegação ajustados. 85 recortes e dez estilos vetoriais acessíveis no Dossiê/Catálogo Visual, incluindo conceitos futuros sem funcionalidades fictícias.
- Novos contratos de igualdade de registro e manifesto, contagem do catálogo e captura ultrawide 1600×720. Assinatura e salvamentos preservados. CI e teste físico pendentes.


## 0.95.0 — revisão inicial de comando, lobby e Ultra estrito
- Reforça contraste do menu, logotipo próprio, largura de painel, ícones e acesso destacado ao lobby. Mantém seis modos livres e atalhos existentes. Cache de regiões do atlas sem alterar pixels.
- Lobby ENet direto até quatro participantes, prontidão e roster replicados, falha e desconexão. Ainda não há combate cooperativo, servidores públicos ou autenticação. Internet habilitada para o lobby; offline permanece independente.
- Ultra não reduz resolução, materiais, luzes ou partículas automaticamente. Reutiliza condição do VIP no loop e registra métricas adicionais de processo/física/memória. CI e medição real em Android pendentes.
- Preset AAB separado com API 36, pacote e arquitetura preservados; exportação de produção e Play Console pendentes. Ver docs/MULTIPLAYER_PLAY.md.


## 0.95.3 — bloqueio de expansão / diagnóstico gráfico
- Prioridade exclusiva: iluminação, renderização, estabilidade e desempenho. Sem novas funcionalidades de gameplay.
- Primeira iteração: atenuação de postes independente do observador, transição ambiental moderada, sombras menos opacas e diagnóstico Android opt-in com relatório e isolamento manual.
- Pendências: comparação em GPU Android, iluminação espacial híbrida, matriz completa de isolamento, comparação de renderizadores, sessões prolongadas e meta 60/90/120 FPS. Nenhum ganho de FPS é afirmado sem medições. Consulte PERFORMANCE_LAB.md.


## 0.95.4 — otimização geométrica do atlas de interiores
- Otimização de overdraw do atlas nativo com regiões não sobrepostas, guarda de filtragem e culling, sem editar assets. A/B Android e métricas de cobertura submetida.
- Contrato de cobertura e captura comparativa de atlas isolado adicionados; resultados de CI e GPU real pendentes. Iluminação híbrida e comparação de renderizadores continuam bloqueando expansão.


## 0.95.5 — overdraw dos infectados
- Metadados de recorte dos 352 quadros de Predator e Primordial, guarda de filtragem e preservação de escala, pivô e animações. Testes de cobertura e A/B Android. CI e GPU móvel pendentes. Sem redução de resolução ou quantidade de inimigos.


## 0.95.6 — retenção de comandos FX persistentes
- Cache de manchas e marcas de explosão sem modificar quantidade, duração ou pixels; referência A/B, contadores e testes de paridade. Reuso de consulta de fumaça e simplificação de cartuchos em repouso. Cadáveres mantêm física e fade existentes; cache raster, iluminação híbrida e GPU móvel ainda pendentes.


## 0.95.7 — fundação da iluminação híbrida espacial
- Máscara de cobertura por mapa, shader compartilhado, contraste local e luz ambiental exterior independente do observador. Mantidas luzes/sombras dinâmicas e mapas de materiais. A/B e testes adicionados; custo gráfico e fidelidade Android ainda não medidos. Cache de iluminação direta estática e oclusão de postes/salas continuam pendentes.


## 0.95.8 — luzes fixas com distribuição pré-calculada
- Texturas nativas de luz com borda espacial de salas retangulares, cache de comandos das luminárias, redução de consultas físicas dependentes do observador, dois modos A/B e contadores. Sombras dinâmicas e orçamento de luzes preservados. Não é ainda um lightmap de iluminação direta completo; polígonos e oclusão de postes pendentes. CI e GPU real pendentes.


## 0.95.9 — laboratório de renderizadores
- Medição de GPU/CPU de viewport sob demanda, limites 60/90/120 FPS, teste gráfico comparativo OpenGL/Vulkan e APK experimental isolado. Compatibilidade continua padrão. CI, exportação experimental e benchmark Android ainda pendentes.


## 0.96.0 — consolidação de shaders e validação
- Normalização UV no vertex shader, teste de paridade com referência, gates explícitos de cache/iluminação e correção do status do laboratório. Qualidade Ultra inalterada. Build e desempenho no dispositivo pendentes; não avançar em novos sistemas antes de validar.


## 0.96.0 — auditoria de renderização e isolamento
- Dois APKs aprovados e publicados; paridade de shader e luminárias comprovada no CI. Testes Mesa mostram vantagem Vulkan em software; Android real ainda pendente. Novo diagnóstico automatizado de nove cenários isolados, priorizando custo do mundo estático, luzes, sombras e materiais. Sem mudança no jogo ou version code.


## 0.96.1 — correções do teste Android e reconstrução do distrito comercial
- Protótipo híbrido no mapa 1: fontes fixas em campo espacial, iluminação dinâmica reservada a fontes variáveis e lanterna/explosões. A/B e testes de invariância. Zumbis ~40% maiores, correção de continuidade de cadáver, corpo carabina sem troca para rig antigo. Primeira revisão de rua, detritos e identificação de objetivos. Pendentes: revisão de todos os frames de morte, arte nativa de maior resolução, animações dedicadas para outras armas e faca, reconstrução completa de layout/props, prewarm e validação Android.


## 0.96.1 — correção de compilação
- Corrigidos tipos GDScript e expectativas antigas do preflight. Regressão de identidade da carabina e continuidade do cadáver reforçadas. Diagnóstico diferencia campo fixo de luzes pontuais; uniformes redundantes evitados. Rebuild necessário antes de prosseguir com arte e mapa.


## 0.96.2 — feedback Android: controles, colisões de tiro e som
- Analógicos: captura 154, origem limitada 24, deadzone 7,5%, mira interna sem tiro, disparo externo 72%, liberação 60%, toque inicial e arrasto tratados independentemente; anel visual. Não copia parâmetros proprietários SAS 4: valores propostos para COLAPSO. Preserva prioridade dos botões e movimentos no analógico esquerdo.
- Hurtbox de projétil Predator 30, Primordial 38 (raio dobrado); corpos permanecem 15/19. Máscara de tiro dedicada 16, consulta mapeia área para inimigo e exclui ambas as RIDs em perfuração, rejeita alvo coberto por parede; cadáver desativa área. Sem mudança de dano ou navegação.
- Removidos carga de ruído, gatilho de emboscada por disparo/granada e aviso. Emboscadas por exploração e hordas por objetivo continuam. Áudio fixo sem volume por distância, oclusão, ducking, pitch aleatório ou mistura por clima/interior; efeitos normais e trilha fixa mantidos. Testes ajustados para novas regras. CI e teste Android pendentes.

## 0.96.2 — reparo de build
- Monster preflight 48178241156 aprovado. Android 48178241122 falhou por inferência de `point` em controls.gd:77. Conversões Vector2 explícitas em ambos os caminhos; liberação de toque mesmo com controles desativados; testes de coordenadas transformadas, cancelamento, recaptura, tiro tangencial e exclusão dupla. Checagem estática explícita de controles, horde e benchmark. Versão/código mantidos; novo build necessário.

## 0.96.2 — correção da regressão de hitbox
- Run 48179349226 passou pela compilação dos scripts e pelo teste twin-stick, mas falhou em `enlarged hurtbox actual grazing projectile hit`. O teste cria explicitamente walker legado (raio de tiro anterior 18), não Predator (30); regra inconsistente corrigida para `bullet_radius = 2 * body_radius` em todas as variantes. Colisão física permanece 15/19. Teste aguarda sincronização física, exige raio 30 e registra diagnóstico de raycast se falhar. Preflight cobre a regra para todos os tipos. Nenhum recurso solicitado removido. Validação CI pendente.

## 0.96.2 — reparo do script de diagnóstico
- Run 48187773142 falhou na análise sintática do próprio teste, não no código da hitbox: `raw_hit` usava inferência sobre uma referência de cena dinâmica. Tipado explicitamente como Dictionary. Monster preflight 48187773256 aprovado. Os 92 marcadores de sucesso exigidos no workflow continuam presentes no teste. Nenhum teste removido ou ignorado; novo build necessário.


## 0.96.3 — interface aprovada, primeira integração
- Layout com trilho de navegação à esquerda, campanha/missões em coluna central, operador/recursos/ações/utilitários à direita. Novos estados de controles e painéis arredondados, sem textos rasterizados. Mantidos seis modos, perfil, progresso, qualidade gráfica e lógica twin-stick.
- Registry modern com prioridade a PNGs individuais, fallback para atlas/skins anteriores. Arte conectada ao menu, HUD, controles, arsenal, equipamento, oficina, treinamento, depósito, lobby e catálogo; mapa continua mostrando marcadores reais, não radar ilustrativo. Armas futuras, drones, minas, efeitos estáticos e mockups com valores gravados ficam no catálogo; não ativar recursos fictícios nem substituir animações funcionais por imagens estáticas.
- Pacote externo colapso_ui_pack.zip preparado com 210 recortes nativos e manifesto de 13 fontes. GitHub connector não transfere os arquivos PNG do ambiente local; envio do ZIP à raiz do repositório ainda necessário. CI valida SHA-256 do ZIP, cada PNG, resolução, canal alfa e nomes permitidos antes de importar. Sem ZIP mantém fallback; não declarar integração binária concluída. Fontes completas preservadas separadamente. Build e inspeção visual Android pendentes.

## 0.96.3 — recebimento confirmado e bloqueio de publicação incompleta
- Upload `ab8487f` contém exatamente os 5.895.315 bytes do ZIP aprovado (Git blob `5cea35e11d44ff7484bb69ec1450d54968bc5b46`, SHA-256 `1b4ee1c2551ae8638f432be43d7fe5b07f33205c149492d97b5c62d9beca9014`). Verificados localmente os 210 PNGs RGBA, hashes e tamanhos; nenhum ZIP corrompido. Importador agora exige o pacote, CI exige o marcador de importação e testa carregamento de todas as texturas no Godot sem fallback. Corrigida cópia isolada de ui_atlas.gd no Monster preflight (falha anterior 48196480397). Validação do APK com arte nova pendente.
