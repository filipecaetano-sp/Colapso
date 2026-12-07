# COLAPSO

Novo projeto de jogo de sobrevivência e ação 2D para Android, em orientação horizontal.

## Direção aprovada

- Twin-stick shooter com visão superior, movimentação livre e mira independente, tendo SAS: Zombie Assault 4 como referência de experiência.
- Sprites de alta definição, animações fluidas, efeitos de combate e áudio de qualidade, com arte e código próprios ou devidamente licenciados.
- Campanha planejada: 10 regiões, 10 fases por região, 3 trechos por fase. Cada trecho mantém a temática da região e varia o percurso e o cenário.
- Priorizar uma única missão jogável e a qualidade do combate antes da expansão de conteúdo.
- Android, Godot 4, 2D, offline, salvamento local. Meta de fluidez: 60 FPS em dispositivos compatíveis, sujeita a testes.

## Diretrizes obrigatórias de desenvolvimento

- SAS: Zombie Assault 4 (APK 2.2.2 fornecido pelo usuário) é a referência prioritária de experiência. Preservar de forma próxima a perspectiva, escala visual, ritmo, controles twin-stick, peso das armas, resposta dos disparos, recargas, comportamento das hordas, atmosfera, clareza da interface e identidade sonora. Não redesenhar arbitrariamente a proposta nem retornar ao runner.
- Buscar fidelidade de sensação e estilo, com definição de imagem um pouco superior, sprites consistentes, animações fluidas e sons de qualidade. Implementar código original e usar assets próprios ou licenciados; não redistribuir código, sprites, áudio ou mapas extraídos do jogo de referência sem autorização.
- A instrução "continue" significa executar uma etapa substancial, reunindo mudanças relacionadas de ponta a ponta. Inspecionar o estado atual, implementar, integrar assets quando disponíveis, revisar regressões, testar, corrigir problemas, atualizar a documentação e enviar as mudanças ao GitHub. Evitar fragmentar o trabalho em alterações pequenas que exigem vários comandos do usuário.
- Priorizar uma missão completa e divertida em vez de acumular mapas, conteúdo vazio ou versões incrementais sem impacto perceptível.
- Entregar APK somente após confirmar sua compilação e publicação. Informar testes realmente executados, commit e limitações remanescentes. Não declarar qualidade gráfica, sonora ou desempenho como validados sem evidência.

## Estado

0.8.0 — operação principal com emboscadas por proximidade, terminais de segurança e seis modos selecionáveis. Pipeline de sprites licenciados do sobrevivente com 14 sequências, materiais fotográficos, previews de armas e sons adicionais opcionais; créditos no jogo. Build #50 aprovado, com 24 sons CC0, 30 recursos raster e APK assinado. O log confirmou ausência do sobrevivente raster (nome real do ZIP não correspondia ao filtro), portanto a versão utilizou a arte provisória. 0.8.1 corrige o localizador do arquivo e exige 14 sequências/118 texturas carregadas antes da publicação; validação em CI pendente. Arte, som e gameplay ainda não equivalem ao SAS 4.

0.8.1 validada no build #51: 148 recursos raster, 118 frames do sobrevivente, 14 sequências e 24 sons; APK assinado publicado. 0.9.0 amplia animações direcionais, entradas seguras de inimigos na operação e prioridade de áudio de combate; CI pendente.

0.9.0 validada no build #53; 0.10.0 altera a operação para três ambientes originais (residencial, depósito, quarentena) e interface industrial escura com vermelho/azul, inspirada na referência sem incorporar arquivos do APK original. CI pendente. A equivalência com SAS 4 não está demonstrada.

0.11.0 refina a resposta dos disparos: impactos agregados por alvo, recoil por arma, stagger cumulativo, traços a partir do cano e cadáveres raster consistentes. CI e teste em aparelho pendentes.

0.12.0 introduz steering de hordas em frequência limitada, aproximação lateral, separação local, recuperação de rotas e compromisso com o alvo do ataque. CI e playtest Android pendentes.

0.13.0 adiciona três classes com habilidades ativas, dois aprimoramentos por classe até nível 5, pontos derivados de XP, seleção persistente e tela de treinamento. Valores originais para COLAPSO, sujeitos a balanceamento. CI pendente.

0.14.0 melhora profundidade visual, luzes locais limitadas por setor, sombras de contato, paredes texturizadas e áudio com prioridade de recargas, atenuação por cobertura e redução temporária de ambiência. A 0.13.0 teve falha de tipagem corrigida em af04615; validação da correção e da 0.14.0 ainda pendente. Sem alegação de paridade com SAS 4.

0.15.0: seis armas, desbloqueio por extração, compatibilidade com saves anteriores, estatísticas em cache, HUD a 15 Hz e fallback de publicação por artefato de CI. O build #58 passou nos testes e exportação, mas falhou na publicação (HTTP 403); build #59 ainda em validação. Novas armas reutilizam famílias de animação e gravações existentes. CI pendente.

A 0.15.0 também incorpora três assets originais de cenário (contêiner, barreira e furgão danificado) e benchmark headless de 8/32 infectados, com métricas de tempo de CPU por tick e orçamento de efeitos. Benchmark não mede FPS de Android.

0.15.0: build #61 aprovado, APK e artefato publicados; benchmark CPU headless 8/32 infectados: média 0,521/0,976 ms, P95 0,704/1,532 ms. 0.16.0 adiciona Carcereiro (três fases, onda de choque e leque de projéteis), recompensa de extração, armaduras aprimoráveis, HUD e captura do chefe. CI pendente; arte original ainda provisória, sem paridade com SAS 4.

0.17.0: oficina com três módulos por arma, três níveis, um ativo por vez; escolha persistente e efeitos no combate. Sobrevivência ganha Arauto a cada quinta onda, ataque radial e recompensa por onda completada. CI pendente. Arauto reaproveita silhueta do Carcereiro com cor própria; arte provisória.

0.18.0: terceira habilidade por classe com pré-requisito, módulos incendiário/criogênico, efeitos temporários não cumulativos, regenerador e guarda glacial com sprites originais. Oficina em grade. Testes automatizados adicionados; CI e avaliação Android pendentes.

0.19.0 introduz campanha inicial de cinco capítulos, desbloqueio sequencial, até três estrelas, recorde de tempo e recompensa de primeira conclusão. Quatro layouts derivados com obstáculos e marcações específicos, quinto preserva a operação. Modos livres mantidos. CI pendente; não representa as dez regiões completas.

0.20.0 substitui menu vertical por centro de comando horizontal com preview do equipamento, campanha, seis modos livres e três atalhos de progressão. Tema compartilhado, fundo vetorial original, cinco capturas adicionais e teste de limites do menu. CI e teste real Android pendentes.

0.21.0 reorganiza HUD, ícone de arma, alertas temporários, objetivo contextual, feedback de dano/acerto, controles inativos discretos e explosões com sprites originais e marcas limitadas. Corrige captura de input durante pausa e reduz redesenhos ociosos. CI pendente.

0.22.0: animação por velocidade efetiva, fase de passada estável, recuperação de tiro separada do clarão, início/cancelamento explícito de recarga, último quadro de ataque, reação direcional, morte com deslocamento limitado por parede e sprite próprio do Arauto. Novos testes e captura, CI pendente. Não implementa ragdoll físico.

0.23.0: cinco novos assets vetoriais de equipamento e infectados, identidade de classe sincronizada no menu e gameplay, detalhes de armadura aprimorada, feedback de habilidade e congelamento do quadro real na morte. Testes e captura de personagens adicionados. CI pendente; sem novos modelos raster completos.

0.24.0: barricadas de madeira e barreiras de concreto destrutíveis, dano visual progressivo, detritos por material, fragmentos limitados com trajetória bloqueada por cobertura, atualização de rotas e exposição de explosão calculada antes da remoção dos objetos. Corrige referência inválida no teste de captura do Arauto. Build #70 aprovou gameplay 0.22, falhou na captura. CI pendente. Não simula corpos rígidos de destroços.

0.25.0: corrige barricada que bloqueava terminal da operação; DPS ideal sustentado em 60 Hz e estimativa geométrica a 250 px no arsenal/oficina; carabina 27 de dano, revólver 72 e rifle de precisão 125, ajustes de recarga/cadência. Sobrevivência com pesos progressivos, curva assintótica de vida/dano, ataques especiais escalados, pressão por dano recebido e uma peça a cada duas ondas. Relatório CI balance.json com 3600 configurações, 120 ondas e 16000 sorteios. CI pendente; simulação não substitui playtest.

0.26.0: oito armas, metralhadora de apoio e rifle fictício de pulso com previews originais e caches extras na operação; rifle de precisão perfura dois alvos (65% de retenção), pulso três (70%). Cenários bloqueiam todos os tiros; resolução antes de aplicar dano. IDs antigos preservados. Testes de perfuração, cobertura, munição e desbloqueio; 4800 configurações no balanceamento. CI pendente. Animações e áudio reaproveitam famílias existentes.

0.27.0: revisão de fidelidade ao APK SAS 4 2.2.2. Oito categorias originais de caixas, loot físico a cada oito abates em missões de extração, abertura pós-extração, duplicatas em peças, cinco espaços de armadura com raridades e até três módulos simultâneos por arma conforme raridade. Sem compras ou serviços online. Saves anteriores migrados; testes e captura adicionados. Não é cópia integral nem paridade artística.

0.28.0: itens individuais gerados por caixas, IDs únicos, grade 1–10, um atributo variável por item, coleção filtrável com paginação (96 itens), escolha de variante por modelo/slot e reciclagem confirmada. Ranks/módulos e melhor raridade histórica permanecem na plataforma; variante selecionada usa sua raridade real. Caixas não são consumidas com coleção cheia. Saves anteriores mantidos, sem fabricar instâncias antigas. CI pendente.

0.29.0: sete habilidades por classe (21 habilidades, 105 ranks), quatro novas especializações por classe, pré-requisitos, redistribuição gratuita confirmada, efeitos em recarga, precisão, munição, cura, granadas, recuo e proteção. Corrige identificadores e explicita tipos no script de itens que falhou na importação #76; checagem direta adicionada ao CI. Correção e novos testes ainda pendentes.

0.30.0: doze setores autorais em quatro capítulos, pisos industriais/clínicos, transformadores, divisórias, portas mais largas e cobertura própria. Spawn em células livres, minimapa de cobertura e quatro capturas. Operação final e modos livres preservados. Pré-verificação da grade concluída; CI pendente.

0.31.0: sete materiais raster originais determinísticos (seis 512×512 e decalque de óleo 256×256), detalhes de telhado, sombras direcionais estáticas, pisos específicos e iluminação por capítulo/interior com pool de três luzes. Preserva texturas licenciadas de asfalto quando disponíveis, colisões e layouts. Geração integrada ao build, proveniência e quatro capturas internas. CI pendente; arte procedural não equivale à pintura detalhada SAS 4.

0.32.0: expansão de 3600×1440 a 3600×2640 em todos os modos, 18 interiores (6 existentes +12 opcionais com dimensões, posições e mobiliário por seed), seis caixotes grandes móveis/destrutíveis, 12 pontos adicionais de loot, seis assets originais, rotas e minimapa ampliados. Caixotes deslocados por contato, teste de volume de colisão e atualização de navegação por célula, dentro de área de manobra. Corrige erro de inferência da 0.31. CI pendente. Não é geração procedural integral nem física rígida.

0.33.0: substitui fileiras repetidas da expansão por seis plantas arquitetônicas originais (garagens/oficinas, comércio, triagem, energia, segurança, pesquisa), combinações diferentes por capítulo, 3/4/5 salas por complexo, portas compartilhadas, galpões, áreas externas e quatro novos objetos. Espelhamento por seed, loot variável e detalhes de interior; minimapa sem distorção. Pré-verificação geométrica de 12 variantes; CI pendente. Parte inicial dos mapas e objetivos permanece preservada.

0.34.0: correção Rect2 da 0.33; nos cinco capítulos, duas passagens por fronteira com abertura sincronizada ao objetivo, indicação de caminho por comprimento A* e minimapa. Nos quatro primeiros capítulos, seis antigos blocos sólidos transformados em instalações exploráveis com plantas côncavas, recuos, mobiliário e pontos de spawn. Modos livres e objetivos existentes preservados. Testes de conectividade e bloqueio, duas capturas adicionais. CI pendente.

0.35.0: quatro plantas poligonais originais, doze instalações com paredes diagonais reais, colisores rotacionados, ocupação AStar por distância a segmento, piso raster recortado, circulação radial, minimapa e iluminação interna coerentes. Três por capítulo 1–4; demais instalações em L, objetivos e salvamentos preservados. Pré-verificação geométrica das doze plantas sem mobiliário; testes de jogo e captura pendentes. Não equivale a arquitetura integral do SAS 4.

0.36.0: campanha 1–4 deixa de bloquear deslocamento por três fases geográficas; três cruzamentos por fronteira, objetivos distribuídos nas instalações existentes, encontros locais ativados por interação, ordem livre nos dois primeiros objetivos e dependência final de resgate/pesquisa. Extração condicionada a todos os objetivos, com locais distintos e prazo de 180s para a amostra. Operação final e modos livres preservados. Testes de rotas, ativação, spawn, conclusão sintética de quota e extração, captura adicional. CI pendente.

0.37.0: pipeline original de acabamento raster para 18 tipos de objeto em duas variantes (384/512 px), relevo por luminância, desgaste específico de madeira, metal, tecido e concreto, sombras de contato e quatro decalques RGBA. Até 108 detalhes decorativos sem colisão; 41 texturas novas, orçamento RGBA de 28 MiB verificado no gerador. Fallbacks SVG, geometria e saves preservados. CI pendente; não equivale a arte pintada à mão do SAS 4.

0.38.0: 12 objetos especializados originais rasterizados em 512 px, 19 tipos de salas recebem substituições sem alterar colisão; oficinas, lojas, hospitais, energia, segurança e laboratórios ganham identidade própria. 53 imagens no pipeline, limite RGBA de 35 MiB; detalhes de piso e áreas de equipamento. CI pendente.

0.39.0: sombras dinâmicas 2D reais com LightOccluder2D nos colisores, incluindo paredes diagonais e caixotes móveis; remoção ao destruir/abrir. PCF5, até dois emissores com sombra e 96 oclusores próximos, seleção espacial limitada; luz neutra, iluminação de chuva e luminária de interior, oscilação de emergência, fallback por API. Validação antecipada de SVGs. Testes e duas capturas novas, CI pendente; não é GI/SSAO nem benchmark Android.

0.40.0: quatro plantas globais próprias (distrito comercial, usina, hospital, pesquisa), 12–14 salas retangulares por mundo e três instalações poligonais, seis caixotes, estradas ramificadas, entradas e saídas específicas. Sem divisórias regionais obrigatórias. Objetivos por sala, spawn global limitado a 48 candidatos, luzes de instalações próximas. Área 3600×2640 mantida, modos livres e operação final preservados. Pré-verificação geométrica local e CI pendente.

0.41.0: grande revisão audiovisual — Powered by Poly Haven. Pipeline de download verificado de sete materiais fotográficos (três 2K, quatro 1K) e três modelos CC0 glTF, renderizados em Blender CPU em perspectiva ortográfica transparente até 1024px. Integra pisos, asfalto, paredes, telhado, terreno, caixote, barril e armário; arquivo de concreto quebrado preparado para destruição. Três ambientes sonoros CC0 e quatro passos no concreto, mix por capítulo/interior. Corrige entrada do polígono comercial da 0.40. Sem assets do SAS4. Dependências externas e renderização ainda pendentes no CI; não se declara instalação nem equivalência antes de validar.

0.42.0: corrige descoberta do canal Diffuse na API Poly Haven (builds #91/#92 falharam na importação). Biblioteca planejada passa a nove modelos 3D CC0, com seis novos modelos e prioridade de sprite temático, câmera levemente oblíqua e enquadramento pelos vértices projetados. Cache de fontes com MD5, testes de contrato offline e captura de oficina. CI pendente; não afirmar assets renderizados até confirmação.

0.42.0: build #97 integralmente aprovada, APK assinado publicado (71.381.095 bytes). 0.43.0 integra 109 móveis físicos adicionais, 47 superfícies fotográficas externas e quatro capturas de ambientes mobiliados. CI pendente; sem alegação de paridade visual ou FPS Android.

0.43.0 aprovada integralmente na build #98. 0.44.0 integra animações específicas de infectados, composição nativa dos 52 interiores e sete materiais fotográficos 2K, com fonte 4K quando disponível e microrelevo de normais pré-calculado. Testes e APK 0.44 pendentes; orçamento bruto de texturas aumentado e desempenho Android a medir.

0.44.0 HD aprovada na build #99 (108.045.255 bytes). 0.45.0 amplia pipeline para quinze modelos CC0, adiciona seleção temática e preservação de proporções de sprites estáticos, cache de renderização validado e testes de integração. CI pendente; desempenho Android e paridade SAS 4 não comprovados.

0.45.0 aprovada integralmente na build #100 (110.876.963 bytes). 0.46.0 integra instalações técnicas, quatro modelos médicos, quatro perfis gráficos, seis equipamentos táticos e correções de compatibilidade e custo de atualização das luzes. CI pendente; não há medição de FPS em Android nem equivalência SAS 4 comprovada.

0.47.0: mudança de prioridade após teste manual do jogador. Campanha com faca, pistola, loot temporário, caixas raras permanentes, subchefe/chefe final e ajustes de controle e vento. Modos livres ainda legados. CI pendente; 0.46.0 é a última versão aprovada (#101).

0.48.0: HUD de combate reformulado com radar circular, controles vermelhos, botões independentes, armas e munição inferiores e contadores superiores. CI e teste Android pendentes. Menu e economia ainda serão revisados.

0.49.0: três PNGs de HUD derivados da arte gerada, controles funcionais e câmera 0,84×. Correção do teste de oito botões e limpeza de toque na pausa. CI pendente.

0.50.0: nine scalable HUD assets, actual vest protection and mission-cash ammo/grenade purchases. Prepared while 0.49 CI runs; device validation pending.

0.50 HUD refinement: premium damage charges (+30% per successful shot), interactive crate summary, mask/knife icons, animated button feedback, smooth visual joystick return. CI pending.
