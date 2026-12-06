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
- Não usar redução obrigatória do tamanho físico das placas como mecanismo de dificuldade. Manter largura e legibilidade adequadas; adaptar a geometria somente se necessário à pista e aos controles.
- Garantir pelo menos uma escolha viável em cada conjunto, considerando o estado do jogador, a geometria da pista e a distância de reação. Permitir aleatoriedade com restrições de justiça e RNG com seed reproduzível para testes.
- Implementar na vertical slice 0.02. Validar distribuição estatística por mapa, ausência de duplicatas, aplicação única, limites de atributos, legibilidade e progressão antes de fixar os pesos e percentuais finais.
