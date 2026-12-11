# Fila de desenvolvimento — qualidade de inimigos
Ordem cumulativa. Manter campanha, saves, iluminação, controles e qualidade gráfica. Não publicar candidato como aprovado.
| Versão | Entrega | Gate |
|---|---|---|
| 0.0.21 | 48 direções, perfis, manco, arrastador, rastejante | Arte íntegra, contrato, combate e APK |
| 0.0.22 | Cache limitado, atlas por demanda, frenagem e giro de ataque | Testes de cache, regressão e APK |
| 0.0.23 | Rig/silhuetas próprios, apoio de mãos/pés, ciclo pesado dedicado, queda/impacto coerentes | Prévia animada e prova visual, contatos e escala |
| 0.0.24 | Comportamento individual, antecipação, desvio, perseguição, ataque e recuperação específicos | Navegação, colisão, dano, prevenção de bloqueio |
| 0.0.25 | Horda, carga, FPS, memória, regressão integrada e teste no aparelho | Medições reais; validar no Android |
Manter o pipeline de render cacheável; não reexecutar milhares de renders por alteração exclusivamente de lógica. Só avançar produção artística após verificar render e desempenho anteriores. Não multiplicar jobs idênticos.

0.0.22 aprovada no CI 48823714732. 0.0.23 implementada: cinemática de membros, cinco clipes do bruto e gate de poses/preview animado; aguardando render, CI e revisão no aparelho. Não aprovar 0.0.24 visualmente por antecipação.

0.0.24 candidata: seis contratos táticos, antecipação de alvo, flancos alternados, separação lateral limitada, repath após bloqueio, ataque com direção comprometida e recuperação específica. Mantém 48 direções, arquivos de render e cache da 0.0.23, saves, salas e cap de oito inimigos. A 0.0.23 ainda em render no run 48855996628 no momento desta alteração; CI da 0.0.24 fica sequencial pela concurrency existente. Não considerar aprovada até testes de Godot, Android e revisão física. O gate de horda ampliada permanece 0.0.25.

0.0.25 candidata cumulativa: snapshot de vizinhos, busca espacial acima de 12 atores, flood de conectividade para spawn, revisão de grade apenas se obstáculos mudam, redraw condicional de indicadores, painel de custo IA/rotas/cache e teste headless de 24 atores com seis famílias. Limite normal 8 até aprovação física, sem alteração dos renders, resolução, salas ou saves. A execução 0.0.24 ainda estava pendente; GitHub pode substituí-la pelo build cumulativo 0.0.25. Não confundir teste headless com FPS Android.

0.0.23 CI 48855996628 aprovado: render, Godot, APK e emulador. APK testado no artefato 16568345586; Release pública não localizada. 0.0.24 cancelada enquanto pendente, incorporada à 0.0.25. 0.0.26 candidata: recuperação animada do golpe, fallback tático temporário, invalidação de rotas em grade alterada, reutilização de conectividade por componente, congelamento de ações na derrota e novas regressões. Sem nova renderização nem aumento do limite normal; revisão no dispositivo continua obrigatória. Retomar salas apenas após validar etapa de inimigos.

0.0.25 falhou no run 48868742325, teste lab_test.gd:310 (sinal do flanco do crawler). Godot Vector2.orthogonal() usa orientação oposta à esperada pelo contrato do teste. 0.0.27 explicita o eixo perpendicular em coordenadas de tela e testa ambos os lados em oito ângulos. Gate de lógica sem arte antes do SDK Android, e runner Python interrompe imediatamente em erro de script/asserção, mantendo todos os gates existentes. Versão 0.0.27 é corretiva cumulativa, não expansão de salas; retomar expansão após aprovação. Nenhuma alteração de assets ou cache de render.

0.0.27 aprovada no CI 48874524367 e release pública assinada. Retomada da campanha na 0.0.28, sem modificar os assets nem perfis aprovados; medição física ainda pendente.
