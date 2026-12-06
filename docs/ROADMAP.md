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
- Avanço automático contínuo para a frente durante a fase; controle lateral livre e esquiva ativa. Não transformar em arena de sobrevivência ou shooter estacionário.
- Três placas atravessáveis, lado a lado no percurso, cada qual com efeito legível antes da escolha. Aplicar somente uma opção por conjunto; efeitos positivos, armas, penalidades e risco/recompensa.
- Largura física e valores das placas variam conforme a dificuldade, de forma configurável. Proposta inicial de largura relativa à faixa disponível: fácil 90%, normal 75%, difícil 60%, mantendo margem de segurança, distância de reação e passagem fisicamente possível. Nunca tornar a escolha inevitável ou ilegível.
- Magnitudes das melhorias e penalidades são configuradas separadamente do tamanho físico: bônus graduais, riscos maiores em fases avançadas, recompensas fortes ocasionais. Evitar crescimento excessivo de poder.
- Gerador considera velocidade, largura do percurso, obstáculos, distância de reação e dificuldade. Placas menores exigem maior precisão; placas largas oferecem escolhas acessíveis. Testar colisões, legibilidade e equilíbrio em celular antes de fixar valores.
- Implementar já na vertical slice 0.02; parâmetros e probabilidades ajustáveis sem alterar a lógica central.
