# Auditoria de fidelidade — APK SAS 4 2.2.2
Fonte: arquivo APK fornecido pelo usuário, 156.160.174 bytes, 2.815 entradas ZIP. Inspeção de nomes de arquivos, XML de atlas e CSV de localização, sem execução do APK, sem contornar proteção e sem incorporar seus assets ou código.
## Evidência
- 395 WAV e 18 MP3; 68 arquivos com prefixo fire, 42 reload, 13 door, 15 loop, 18 mission, 3 rescue. Loops incluem interior, exterior, porão, pequena sala, trem, nave e chefe. Contagem de arquivos, não de variantes sonoras únicas verificadas.
- Atlas player: 848×652, 485 células; faster_zombie: 143; fat_zombie: 116; shielded_zombie: 122; vip_character: 42. Células não equivalem necessariamente a quadros completos. Atlas incluem pivôs e retângulos lógicos. Coleções de previews de armas e sprites separados de vista superior.
- MapData contém 13 pastas com map: Compound, Crash_Site, Epsilon, Last_Stand, Onslaught, Power_Out, Roadblock, Sea_Lab, Survivors, Uranium_Mine, Vaccine, VIP, Zombie_Pods. Há arquivos arena/nightmare em parte das pastas. Dimensões jogáveis e scripts exatos não foram decodificados.
- CSV de localização confirma escolta de VIP, busca de civis, recuperação de vacina sob prazo, portas vinculadas a inimigos, trens, extração, contratos de defesa, chaves, caixas, núcleos e tokens de reviver multiplayer. Regras exatas e serviços online não foram recuperados.
## Direção
Manter referência superior 2D/twin-stick, proporções, leitura visual, animações em camadas, variedade de comportamentos e objetivos, áudio contextual, progressão e conteúdo. Implementar de forma original/licenciada, sem redistribuir recursos proprietários sem autorização. Comparar capturas reais e gameplay, não apenas resolução ou número de assets.
## Lacunas após 0.6.0 (implementação a validar)
- Visual: SVG provisórios, não sprites raster pré-renderizados nem animações completas equivalentes. Prioridade: pipeline consistente de personagens, armas em vista superior e perfil, cenários com texturas/objetos e atlas direcionais, avaliação visual no aparelho.
- Áudio: 22 amostras previstas, duas ambiências em crossfade, som dedicado de porta. Muito abaixo da variedade da referência; mais gravações e mixagem contextual necessárias.
- Missões: extração, resgate de VIP e modo infinito na mesma geometria ampliada 12,5%. Não significa que os mapas originais foram reproduzidos. Próximos objetivos: resgatar múltiplos civis, gerar energia, defesa, recuperar item com prazo, transporte, destruir ninhos e chefes, gatilhos e diálogos próprios.
- Inimigos: sete arquétipos, sendo protegido e inchado com variantes visuais provisórias. Chefes, robôs, vermes, mutações e elites ainda pendentes.
- Progressão: raridades, armaduras, melhorias e tokens locais de reviver; contratos, classes, habilidades, chaves/caixas e núcleos especiais pendentes. Offline sem compras nem servidores.
- Campanha pretendida: 10 regiões × 10 fases × 3 trechos, expansão após qualidade do primeiro conjunto.
- Testes da 0.5.0 aprovados após correção do projétil (run 45); aviso de 3 recursos em uso no encerramento gráfico continua aberto. FPS, equivalência audiovisual e experiência Android real não foram medidos.

## Evolução 0.7.0
- Textura de asfalto ForKotLow (https://opengameart.org/content/asphalt-road-texture-free), CC0, convertida a 512px para uso em mosaico.
- Animações Riley Gombart (https://opengameart.org/node/36209), CC0, tentativa de importação de 8 quadros por estado idle/walk/attack. A importação exige sequências identificáveis e mantém a arte original quando indisponíveis. Orientação, escala aparente, qualidade e continuidade de morte ainda exigem comparação visual.
- Missões alternativas de energia e vacina com prazo de 90s após coleta (valor provisório, não extraído da referência). Cinco modos na mesma geometria.
- Chuva em missões de energia e vacina, transição sonora interior/exterior e gemidos posicionais recorrentes. Áudio não corresponde ao catálogo original do SAS 4.

## Auditoria 0.26.0 → 0.27.0
Nova inspeção direta do APK: 268 XML de atlas em Textures/High; front_end 333 células, player 485, in_game_hud 145, level_select 36. Sete ícones próprios de habilidade em cada classe e 15 ícones de habilidades gerais/ações no atlas base (incluindo reset e pontos). gameTips.csv confirma oito graus de caixas, até três augments por item, grade de arma até 10, perda de caixas em derrota; front_end e localização confirmam luvas/calças além de capacete/colete/botas. Não são contagens de animações completas nem prova das regras de execução. Comparação de atlas: referência usa metal escuro, scanlines, bordas luminosas, silhuetas detalhadas e fundos pintados; COLAPSO ainda usa UI plana e arte mista. 0.27 implementa mecânicas originais de caixas, cinco slots, raridade de armadura e múltiplos módulos. Falta: variedade de itens individuais e atributos, grade 10, árvores extensas, tipos adicionais de dano, mapas distintos e objetivos, áudio contextual amplo e apresentação raster consistente. Multiplayer permanece fora do escopo offline. Não incorporar arte/áudio/código do APK sem licença. Não afirmar equivalência até comparação de capturas e playtest em aparelho.

## Evolução 0.28.0
Coleção de instâncias individuais recuperadas de caixas; grau 1–10, atributos variáveis, escolha e reciclagem. Difere do SAS 4: aprimoramentos permanecem por plataforma, apenas um atributo por instância e catálogo de oito armas. Não há equivalência visual ou de conteúdo. Priorizar missões com geometrias próprias, rasterização e habilidades nas próximas etapas.

## Evolução 0.29.0
Sete habilidades por classe, pré-requisitos e redistribuição, com quatro especializações adicionais por classe. As habilidades originais e pontos já gastos são preservados. Há uma habilidade ativa por classe; não equivalem a todas as habilidades originais do SAS 4. Próxima prioridade: mapas próprios e detalhamento visual.

## Evolução 0.30.0
Doze setores autorais em quatro capítulos, cobertura e interiores distintos, pisos vetoriais próprios e spawn adaptado. Dimensões, portões e capítulo final de operação preservados. Ainda não há paridade gráfica ou de estrutura de missões com SAS 4. Próxima prioridade: arte ambiental raster e iluminação.

## Evolução 0.31.0
Materiais raster procedurais de maior resolução, superfícies específicas, detalhes de telhados, manchas e iluminação ambiental diferenciada. São recursos originais e não equivalem à arte pintada do SAS 4. Ainda faltam variedade de props detalhados, cenas autorais de maior densidade, animações e som. A qualidade real deve ser avaliada pelas capturas e playtest.

## Evolução 0.32.0
Solicitação explícita de mapas maiores, salas espalhadas, variação por partida, mobiliário e caixas empurráveis. Área de 9,504 milhões de px² (+83,3%), 18 interiores, pátios, loot e objetos originais. Rotas principais fixas preservadas; as salas novas usam posições e tamanhos por seed em regiões planejadas, não labirintos completamente aleatórios. Assets vetoriais originais e superfícies raster de 0.31, não reprodução do SAS 4. Avaliar qualidade e custo no Android.

## Revisão 0.33.0
Inspeção direta dos 13 arquivos minimap do APK 2.2.2: Compound, Crash_Site, Epsilon, Last_Stand, Onslaught, Power_Out, Roadblock, Sea_Lab, Survivors, Uranium_Mine, Vaccine, VIP e Zombie_Pods. Estruturas observadas: corredores ramificados, geometrias curvas e radiais, instalações compactas, alas complexas, espaços externos. Roadblock é 1004×708 no atlas; essas dimensões não são escala de mundo. O novo módulo de arquitetura substitui a grade de salas na extensão sul por seis plantas próprias, com conexões internas e funções distintas. Não há reprodução das plantas, assets ou código proprietários. O setor inicial e portões obrigatórios continuam com geometria prévia; a geração não é um labirinto procedural integral. Curvas e topologias radiais, integração plena entre regiões e arte detalhada ainda são prioridades.

## Evolução 0.34.0
Rotas alternativas ligam efetivamente a expansão ao restante da campanha; duas passagens por fronteira, ambas dependem da progressão. Seis instalações em L substituem blocos sólidos nos capítulos 1–4, com usos específicos por capítulo. A arquitetura principal ainda conserva fronteiras e objetivos sequenciais; não é equivalência de planta ao SAS 4. Próxima prioridade: topologias não ortogonais, caminhos de missão distribuídos, composição visual e raster de props.

## Evolução 0.35.0
Doze instalações poligonais, quatro tipos de planta (octogonal, trapezoidal, assimétrica e octogonal alongada), paredes diagonais com colisão real e piso recortado. A fase sequencial e limites do mapa ainda são os anteriores; não se declara fidelidade visual alcançada. Próximo foco: topologia global independente por missão, integração dos objetivos a locais variados e densidade artística raster.

## Evolução 0.36.0
Os capítulos 1–4 passam a ter circulação aberta com três travessias por fronteira, objetivos em instalações, escolha de ordem de visita, encontros locais e extração dependente do objetivo. Elimina o bloqueio sequencial geográfico nesses capítulos, sem reconstruir o mundo inteiro: dimensões, arquitetura regional e três regiões espaciais permanecem. O quinto capítulo e modos livres continuam no modelo anterior. Ainda faltam plantas globais independentes e arte raster detalhada; não há paridade comprovada com SAS 4.

## Evolução 0.37.0
Acabamento raster derivado dos SVGs próprios, microtextura, desgaste por material, variação visual de props e decoração dos pisos. O resultado não é arte raster pintada/3D pré-renderizada nem constitui equivalência visual. Próxima etapa: conjuntos artísticos específicos por ambiente e composição de áreas menos vazias, seguida de avaliação real em aparelho.

## Evolução 0.38.0
Conjuntos específicos para ambientes temáticos, com 12 modelos originais e seleção por função da sala, preservando circulação. Direção artística mais coerente, ainda derivada de ilustrações vetoriais finalizadas por rasterização; não demonstra equivalência visual ao SAS 4. Próxima etapa iluminação e sombras avançadas, depois plantas globais independentes.

## Evolução 0.39.0
Iluminação local com sombras dinâmicas coerentes com obstáculos, caixotes, portas e paredes diagonais. Luzes ambientais internas e de emergência, ambientação de chuva e contraste preservando leitura. Não é equivalência artística ou iluminação 3D avançada. Próxima prioridade: plantas globais independentes e integração de objetivos em geometrias realmente diferentes.

## Evolução 0.40.0
Substituição da geometria efetiva dos capítulos 1–4 por quatro plantas mundiais independentes, com entradas, saídas, pontos de missão e rede viária próprios. Sem fronteiras artificiais a cada 1200px, embora índice geográfico ainda sirva a dificuldade e iluminação. Ambientes de 12–14 salas mais três instalações poligonais; mesmas dimensões de mundo. Arte original, não reprodução do mapa SAS 4. Geração de loot preservada; plantas fixas, não totalmente procedurais. Operação final e modos livres seguem estrutura anterior.

## Revisão audiovisual 0.41.0
Nova inspeção do APK enviado 2.2.2: 2815 entradas ZIP; 395 WAV, 18 MP3; 536 arquivos sob assets/Assets/Textures/High (inclui XML/atlas, não são 536 imagens independentes). Categorias de áudio por prefixo incluem 68 fire, 42 reload, 34 player, 33 attack, 27 die, 23 spawn, 21 hit, 19 break, 15 loop. Minimap Roadblock 1004×708; atlas player 848×652; level_select 1692×1832. Diferença de qualidade resulta de variedade e composição, não só resolução. Implementação própria usa recursos CC0 externos e render 3D, não incorpora o APK proprietário. Ainda faltam cenários de arte integrada, animação e variedade equivalente de áudio. CI pendente.

## Reauditoria direta — 07/12/2026, APK 2.2.2
- Arquivo 156.160.174 bytes, 2.815 entradas. Confirma 395 WAV, 18 MP3, 268 pares de atlas/descritores em alta resolução. Prefixos: fire 68, reload 42, hit 21, break 19, die 27, spawn 23, attack 33, loop 15. São arquivos, não contagem de sons únicos.
- Inspeção visual interna de Compound_01 (1124×1088), Sea_Lab_01 (1176×984), labsbG1 (1564×888), powergridpowerGrid1 (1816×1736), transmissionbG1 (2004×1736) e player (848×652). A arte de fundo apresenta sombras e iluminação integradas, transições entre áreas, desgaste localizado, áreas escuras fora da arquitetura e composição assimétrica. Atlas de jogador agrega peças de equipamento; resolução isolada não explica qualidade.
- COLAPSO 0.42 aprovado no CI #97; 0.43 em validação #98; 0.44 em branch de preparação. Não há equivalência de arte, conteúdo, animação, variedade de áudio nem evidência de paridade de gameplay. Captura publicada do COLAPSO não pôde ser baixada neste ambiente; inspeção atual do COLAPSO baseada em código e CI. APK de referência não foi executado.
- Primeira correção: quatro atlas originais de piso, iluminação e desgaste integrados por ambiente usando exclusivamente materiais CC0 já importados. 52 salas, composição 1800×1320 por mapa, textura em escala mundial, sombras de contato, iluminação assimétrica e desgaste por seed. Sem dados de mapa/arte do APK original. Próximas lacunas: geometria e arquitetura detalhada, atlas de personagens e armas, áudio por ação/material, conteúdo de missões e teste comparativo de jogo real. Não declarar paridade perfeita.

## Art pass HD 0.44.0
0.43 aprovada no CI #98. Novo pipeline usa sete materiais de 2K, solicita 4K real para três fontes de piso/asfalto quando oferecido, aplica microrelevo pré-calculado de normais OpenGL quando disponível, e produz quatro atlas nativos 3600×2640. A composição passa de 256 para 1024 amostras por repetição, preservando mais detalhes do material. Não implica fidelidade perfeita, renderização 3D em tempo real ou FPS medido. CI pendente.
