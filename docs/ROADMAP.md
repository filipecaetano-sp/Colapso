# Roadmap COLAPSO

- 0.01: pipeline Android e teste de inicialização; APK de depuração, não jogo final.
- 0.02: vertical slice: corrida, movimentação lateral, câmera elevada, três placas e combate.
- 0.03: assets, animações essenciais, iluminação, áudio e primeiro mapa.
- 0.04: balanceamento, progressão gradual, chefes e persistência.
- 0.05+: expansão modular após validação no celular.

## Visão de longo prazo
10 regiões: subúrbio, rodovia, quarentena, metrópole, indústria, zona rural, base militar, inverno, porto e origem da infecção. Até 40 mapas e 200 fases, com troca de mapa a cada cinco fases. Escopo ajustável conforme testes.

## Restrições
Android vertical offline, 3D semi-realista simples, armas convencionais, câmera ~55 graus, 60 FPS como meta. Assets externos apenas com licença adequada e origem registrada. Sem anúncios. Não prometer qualidade AAA, APK ou desempenho sem verificação. Capturas do motor real para validação gráfica.

## Mecânica central: runner com três placas
- Avanço automático contínuo para a frente; controle lateral livre e esquiva ativa. Não transformar em arena estacionária.
- Cada conjunto contém três placas atravessáveis lado a lado. Selecionar uma aplica somente seu efeito. O conteúdo e a posição das três opções são sorteados independentemente da posição anterior, sem reservar esquerda, centro ou direita para categorias fixas.
- Sortear efeitos de um catálogo configurável: melhorias de atributos, armas, cura, penalidades e trocas de risco/recompensa. Evitar opções duplicadas no mesmo conjunto e repetições excessivas entre conjuntos.
- Balancear por mapa e fase: cada mapa terá perfil próprio de pesos de sorteio por categoria, faixas de intensidade (percentuais de bônus e penalidades), raridades, frequência de placas e limites de acúmulo. A responsabilidade pelo ajuste é do desenvolvedor (ChatGPT), sem configuração manual do jogador.
- A dificuldade cresce gradualmente: mapas iniciais favorecem melhorias acessíveis e riscos leves; mapas avançados aumentam a variedade de riscos, decisões difíceis e penalidades, sem obrigar todo conjunto a conter uma placa negativa. Recompensas fortes continuam ocasionais.
- Sortear também a largura física de cada uma das três placas individualmente, condicionada ao perfil do mapa, fase e dificuldade. Uma mesma sequência pode conter placas estreitas, médias e largas em qualquer ordem, independentemente da categoria do efeito; não reduzir todas as placas uniformemente com o avanço. A altura visual pode variar dentro de limites de legibilidade, sem afetar a seleção lateral.
- Cada perfil de mapa/fase define largura mínima e máxima, pesos de classes de tamanho, espaçamento e largura útil da pista. Proposta inicial para testes (largura relativa a uma faixa de referência): fácil 75–120%, normal 55–125%, difícil 40–135%; pesos iniciais estreita/média/larga: 15/50/35%, 30/45/25%, 50/35/15%. Valores ilustrativos e ajustáveis pelo desenvolvedor, não pelo jogador.
- Gerar o conjunto respeitando largura total disponível, margens, separação e ausência de sobreposição; reamostrar ou aplicar layout seguro em caso de inviabilidade. A largura mínima real deve comportar o colisor do jogador e margem de controle; nunca sacrificar legibilidade. Colisores devem corresponder à área visível da placa.
- Sorteios de conteúdo, posição, magnitude e geometria são dimensões distintas, com restrições de justiça. Não associar automaticamente bônus fortes a placas pequenas ou penalidades a placas largas. Validar alcance lateral a partir da posição atual, distância de reação, ausência de sobreposição e distribuição de tamanhos por fase com seeds reproduzíveis.
- Garantir pelo menos uma escolha viável em cada conjunto, considerando o estado do jogador, a geometria da pista e a distância de reação. Permitir aleatoriedade com restrições de justiça e RNG com seed reproduzível para testes.
- Implementar na vertical slice 0.02. Validar distribuição estatística por mapa, ausência de duplicatas, aplicação única, limites de atributos, legibilidade, distribuição das larguras físicas e progressão antes de fixar os pesos e percentuais finais.

## Direção de gameplay aprovada (0.02.2)
- Ritmo estratégico: avanço inicial de 5,6 m/s, 20% mais lento que o protótipo anterior; manter resposta lateral rápida. Aumentos futuros de dificuldade graduais, sem transformar a experiência em corrida frenética.
- Câmera elevada em torno de 55°, sobrevivente abaixo do centro da tela, maior área visível à frente para antecipar placas, obstáculos e inimigos. Ajustes atuais: altura 16,5, recuo 6, antecipação 5,6 unidades.
- Manter 75 segundos na primeira fase; placas a cada 11 segundos, depois do primeiro conjunto aos 4,5 segundos; distâncias de obstáculos e placas calculadas pelo tempo de avanço. Inimigos mais lentos e menos frequentes.
