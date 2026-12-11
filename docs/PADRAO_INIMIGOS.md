# COLAPSO — Contrato de qualidade de inimigos v1
Obrigatório para qualquer novo inimigo, infectado ou não. Não adicionar inimigos por simples recoloração de um ciclo genérico. O operador é referência de resposta e resolução angular; anatomia e ritmo são próprios da criatura.

## Critérios
- Perfil explícito em EnemyProfiles: aceleração, frenagem, reversão, giro, velocidade, distância de passada e postura. ActorMotion fornece a matemática compartilhada com o jogador.
- 48 orientações reais, 10 quadros por ciclo de locomoção; ângulos regulares, pivô no solo, projeção/escala do laboratório. Idle, ataque, impacto e morte próprios da anatomia; sem reaproveitar ações de um bípede para um rastejante.
- A fase da passada depende da velocidade real após colisão. Parado não deve caminhar; sem teleporte, inversão súbita, deslizamento excessivo ou mudança de pivô.
- Blender: validar PNGs de extremos antes do lote; atlas íntegro, alpha, CRC, enquadramento, poses distintas e relatório de memória. Preservar preview de todos os estilos.
- Godot: validar contrato, varredura angular, reversão, frenagem, fase da passada, ataques, morte, navegação e spawn; não publicar APK que falhe. Revisão visual humana ainda obrigatória: verificar apoio dos pés/mãos, transições, silhueta, contato com chão, ausência de clipping, 8 inimigos ativos e desempenho Android. Meta 60 FPS, não garantida.
- Novo monstro: cadastrar perfil, produzir arte coerente, validar todas as ações, testar comportamento/colisão/alcance e incluir teste específico. Criaturas não bípedes exigem rig, âncora e hitbox apropriados, sem forçar o rig humano.
- 0.0.21: comum, corredor, bruto, manco, arrastador e rastejante sem pernas (silhueta não gráfica). O bruto ainda utiliza ciclo walk com escala e ritmo próprios; rig/silhueta exclusivos e revisão de contato dos membros são melhorias futuras. Crawler usa pose baixa e pernas ocultas, ações próprias; validar contato real em captura antes de aprovação artística.
- Render integral aumenta custo do CI; cache de arte, compartilhamento de texturas e limite atual de hordas preservados. Medir memória e FPS antes de elevar o limite.

## 0.0.22 — Orçamento de atlas e transição de ataque
- Atlas por demanda, compartilhado por todos os inimigos, LRU de 80 MiB equivalentes RGBA8 e 96 entradas. O limite não inclui referências dos sprites ativos, memória do driver nem texturas do operador; medir no dispositivo. Não reduzir resolução nem número de direções. Carregamento síncrono em cache miss ainda pode gerar picos; pré-aquecimento assíncrono depende de medição.
- Frenagem antes da antecipação do ataque; orientação acompanha o alvo durante a preparação inicial e converge para direção comprometida durante o golpe.
- Testar reutilização de textura, limite de cache, estabilidade angular e todos os testes anteriores. As etapas da fila não representam versões aprovadas.

## 0.0.23 — Contato e anatomia
- Bruto usa cinco clipes próprios (idle, caminhada, ataque, impacto, morte), torso mais largo, passada curta, base baixa e braços mais abertos. O rig humano base permanece compartilhado; não é um modelo completamente independente.
- Locomoção bípede por alvo do tornozelo, cinemática inversa de dois elos e sola no plano do solo; distância da passada em jogo deriva da distância de suporte renderizada. Manco e arrastador preservam diferenças de fase, apoio e elevação da perna.
- Rastejante usa IK dos braços no deslocamento e repouso, alvo de mão baixo e apoio alternado; ataques e queda ainda têm poses autorais. A prova matemática dos alvos não certifica toda a malha nem o contato aparente na projeção; revisar GIF e Android.
- Gate preliminar verifica duas poses distintas por ação nas quatro direções cardeais, 144 imagens, antes de 5616 frames/864 atlas. Prova animada anexada ao CI. Testes Python verificam alcance, apoio, simetria e continuidade de passada; não substituem teste visual.

## 0.0.25 — Hordas e orçamento de execução
- Snapshot de posições por tick; separação direta para grupos pequenos e hash espacial de 64 px para grupos maiores. Novas criaturas com raio acima de 25 px exigem rever a vizinhança/buckets.
- Flood cardinal de conectividade antes do spawn (sem corte diagonal de cantos), A* preservado para trajetórias; grade só muda quando geometria muda. Cap normal de 8; teste headless de 24 e equivalência espacial de 64, sem assumir desempenho de celular.
- Diagnósticos: custo do loop IA e pico, rotas por tick, comparações de vizinhos, hits/misses/evictions do cache; memória estimada de atlas não é VRAM. Física, animações e resolução mantidas. Revisar FPS, picos, bloqueios e temperatura no aparelho antes de elevar cap.

## 0.0.26 — Transições e rotas
- Retorno suave da pose de ataque usando os quadros existentes, com duração conforme perfil; não é um novo clipe renderizado. Verificar visualmente transição em cada família. Interrupção por impacto impõe recuperação parcial.
- Flanco indisponível ativa fallback direto temporário; não perde o perfil tático. Rota antiga é invalidada quando grade muda; destino interceptado pede nova rota. Conectividade é reutilizada na mesma componente conexa. Na derrota, movimento e preparação de ataque param.
