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
## Critérios antes de expandir
- Validar multitouch simultâneo, câmera, tempo de resposta e legibilidade no Android.
- Validar animações e assets raster HD coerentes com a perspectiva de referência.
- Missão completa sem travamento de navegação ou falta de munição.
- Melhorar gravações distintas por arma, granadas, impactos, ambientação e mixagem.
- Verificar desempenho real em dispositivo.
## Campanha
10 regiões, 10 fases por região, 3 trechos por fase. Apenas uma missão no primeiro protótipo. Não declarar conteúdo futuro implementado.
