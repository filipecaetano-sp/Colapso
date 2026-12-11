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
