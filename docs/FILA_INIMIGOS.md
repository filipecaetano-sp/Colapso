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
