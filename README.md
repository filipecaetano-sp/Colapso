# COLAPSO — novo projeto

O mundo caiu. A missão continua.

Recomeço absoluto, sem código, arte, saves ou sistemas do projeto anterior. Android horizontal, offline, Godot 4.6 e arte 2.5D pré-renderizada por Blender. SAS 4 é referência de experiência, não fonte de código ou assets.

## 0.0.1 — fundação e prova de perspectiva
Uma recepção hospitalar experimental, com iluminação e materiais renderizados, operador em oito direções estáticas, colisões derivadas da geometria, movimentação e mira twin-stick. Não é ainda a missão Quarentena nem um combate funcional. A aparência dos modelos procedurais ainda precisa de avaliação visual no aparelho. O roteiro completo e os critérios de aceitação estão em [docs/ROADMAP.md](docs/ROADMAP.md).

A pipeline executa Blender em modo background no GitHub Actions, importa os PNG e o manifesto espacial produzidos, valida a cena e exporta um APK Gradle. Não exige computador nem intervenção artística do jogador. Os PNG são produtos de build, não arquivos do projeto antigo. A versão Android tem identificador novo com dados independentes do COLAPSO legado.

## Execução de desenvolvimento
```sh
blender -b --python-exit-code 1 --python art/render_lab.py
godot --headless --editor --path . --import
godot --path .
```

Desktop: WASD e mouse. Android: analógico esquerdo de movimento e direito de orientação. A compilação de distribuição é bloqueada se a instalação e abertura do APK no emulador não forem aprovadas.

### Ambiente de renderização
O CI usa Blender oficial 4.5.3 LTS (arquivo Linux x64 verificado pelo SHA-256 publicado pelo Blender), em vez do pacote Ubuntu 4.0.2 sem OpenImageDenoiser. O teste de um render de 64×64 com Cycles CPU e OIDN é obrigatório antes da arte. A resolução e amostragem da arte continuam inalteradas.

O Android SDK é configurado pela action setup-android v4 com command-line tools 12266719 e pacotes explícitos (sem o pacote obsoleto `tools`). O certificado de desenvolvimento independente é salvo antes da exportação, com verificação de identidade do APK. A cache de CI não é armazenamento permanente de chaves de produção; assinatura de publicação definitiva ainda deve ser planejada.

A importação mobile ETC2/ASTC está habilitada explicitamente em project.godot. O teste headless confirma a configuração antes da exportação Android. Isso habilita os formatos de importação exigidos pelo exportador, sem alterar as dimensões ou os PNG originais da arte. O exportador utiliza logs verbosos e checagem de arquivos de SDK/template/chave.

## 0.0.2 — locomoção articulada
A 0.0.1 passou pelo CI 48435609216 e foi instalada e aprovada pelo jogador em 09/12/2026. Mantemos a mesma recepção e projeção. O operador agora usa rig hierárquico de peças articuladas, IK sagital das pernas, oito direções independentes de tronco e pernas, idle/caminhada/corrida, ciclo por distância real percorrida, marcha ré, orientação independente e lead suave da câmera. São 384 renders originais em 48 atlas PNG sem perda de resolução. O rig é segmentado (não um mesh humanoide skinned), e os encaixes e a qualidade visual precisam ser avaliados no Android. Ainda não há combate, animações de disparo/recarga ou oclusão dinâmica do cenário. Não confundir com missão completa.

## Build resilience
The 0.0.2 art and Godot movement tests passed in run 48437402502. Android Gradle dependency downloads hit Maven Central HTTP 429. CI now uses Google's documented Maven Central mirror, bounded retries only for transient network errors, persistent validated art/dependency caches, source/icon/version preflight, and a pinned certificate from the user-approved 0.0.1 release. The emulator must install the verified 0.0.1 APK, upgrade to 0.0.2, preserve private app data and start the articulated laboratory before draft publication. Cache loss cannot silently rotate the signing key. Remaining dependency service outages, cache eviction, emulator infrastructure failure and physical-device performance still require verification; this is not an assertion that all future errors are eliminated.

## 0.0.3 — ambiente interativo
Recepção em camadas com piso e sombras estáticas, passes transparentes de mobiliário, recortes nativos e ordenação por Y. Maca, carrinho e caixa empurráveis com RigidBody2D, massa, amortecimento e força de contato. Porta deslizante em vestíbulo curto, botão contextual ou E, proteção de ocupação. Rotação bloqueada para respeitar a perspectiva dos sprites. Sombras móveis aproximadas. Ainda sem combate e destruição. CI deve validar atualização da 0.0.2.

## 0.0.4 — primeiro combate
Fuzil experimental automático (30+90 munições), recarga manual ou automática ao tentar disparar vazio, hitscan bloqueado por cobertura, alvos de treinamento que reaparecem quando a área está livre, impulso em móveis, recuo visual, flash/tracer/impacto e áudio sintetizado original. Android: mire com o analógico direito além da zona morta de disparo, toque em RECARGA. Desktop: WASD, mouse, botão esquerdo, R, E. REPOR só aparece quando ambas as reservas zeram, exclusivamente no laboratório. A arte do fuzil atual é preservada; recuo por deslocamento da camada superior e som experimental, não nova animação esquelética de disparo/recarga. A mira física usa o chão; alinhamento visual do cano ainda aproximado. Nenhum infectado nem missão final. Teste real de atualização da 0.0.3 e assinatura preservada.

## 0.0.5 — biblioteca mestre e primeiro lote visual
Catálogo de 12 packs candidatos, materiais e famílias de skins centralizados; fluxo separado de inventário Kenney CC0 e aquisição para render de duas superfícies ambientCG e modelo Medical Box Poly Haven. Fonte 2K, materiais de escala mundial, modelo normalizado para bancada; sem aumentar o mapa ou alterar o combate. Quaternius ainda não baixado nem aprovado. Ver docs/ASSET_BIBLE.md. Compilação e avaliação visual pendentes.

## 0.0.6 — substituição visual real
O jogador observou que 0.0.5 não mudou visivelmente; a captura publicada tem mesmo SHA256 de 0.0.4. Esta versão remove os móveis primitivos principais e usa seis modelos CC0 de Poly Haven em 12 instâncias, com layout JSON reutilizável, escala/footprints, materiais mais marcantes e iluminação reformulada. A maca é substituída por cadeira de rodas empurrável. O operador e combate permanecem. CI compara composição renderizada com 0.0.5 (>=8% pixels com diferença >=18) e região central da captura Android (>=3,5% pixels com diferença >=16); bloqueia publicação caso falhe. Antes/depois de render publicado junto ao APK. Testes ainda pendentes; não equivale a aprovação humana. Kenney e Quaternius continuam pendentes; nenhum arquivo bruto redistribuído.

### 0.0.6 visual validation correction
CI 48494349422 imported all six external models, passed scene/physics/combat/Android upgrade, and measured 57.11% changed authored pixels. OS screenshot comparison returned zero; root cause of identical display capture remains unproven. Retain the authored comparison, replace stale screenshot baseline with opt-in fresh Godot viewport readback after frame_post_draw, unique request, manifest revision, camera transform and pixel comparison against both authored scenes. The OS screen remains a separate diagnostic, not the published viewport proof. Reject old, stale, blank or mismatching framebuffer. No continuous capture or new permissions. Kenney inventory uses sparse checkout from pinned CC0 mirror shorepine/kenney (3694c6879e487c108f55677be7dd2ca75b07cc3b) because direct ZIPs failed; verify GLB structure/dependencies and file hashes, no automatic art approval. New CI pending.

## 0.0.7 — controle e movimentação
A versão 0.0.6 passou no CI 48513689640 e foi instalada pelo jogador. 24 direções reais (15 graus em tela), 1152 quadros renderizados na resolução de origem, 144 atlas com crop comum por camada, mira independente, marcha ré com fase contínua, velocidade progressiva, zona morta e histerese de disparo, raio responsivo e cancelamento de toque. Cenário e combate preservados. CI e teste no celular pendentes.

## 0.0.8 — deslocamento lateral e analógicos adaptativos (10/12/2026)
0.0.7 publicada e aprovada no CI 48559199796; instalação, upgrade e framebuffer validados no emulador. Validação física pelo jogador ainda pendente. Continuação prioritária das etapas 04–05: dois ciclos dedicados de deslocamento lateral, esquerdo/direito, 12 quadros por direção, tronco e arma mantêm a mira, transição com histerese para avanço e marcha ré. 24 direções mantidas, 1728 quadros previstos e 192 atlas (576 quadros adicionais; crop sem redimensionamento). Origem adaptativa dos analógicos acompanha apenas o excedente do raio para reduzir distância de reversão; multitoque independente preservado. Testes de seleção de clip, reversão do toque, física, combate, validação de assets e upgrade 0.0.7→0.0.8. Arte de cenário, mapa, combate, assinatura e arquitetura preservados. Nova renderização e teste de Android pendentes; qualidade dos passos laterais, eventuais interseções e fluidez no dispositivo precisam de avaliação visual. Próximas etapas: ajustar animações e sensibilidade a partir do teste real, implementar transições e clipes de disparo/recarga; ampliar direções somente após avaliar memória e desempenho.

## 0.0.9 — fluidez direcional e orçamento de desempenho (10/12/2026)
Pedido do jogador: movimento e direcional ainda mais fluido sem sacrificar FPS. 48 direções renderizadas, espaçamento de 7,5° em tela, 3456 quadros previstos e 384 atlas recortados sem redimensionamento; passos laterais mantidos. Lookup angular O(1) com handedness da projeção, margem reduzida, reversão com aceleração específica. Interpolação física ativada a 60 ticks/s, câmera no callback físico e reset de interpolação em teletransportes de teste. Sem dobrar ticks ou desenhar sprites simultâneos. Custo de memória e armazenamento pode subir; relatório de bytes PNG e estimativa RGBA8 gerado pelo CI, não equivale a VRAM ou FPS medido. Referência: https://docs.godotengine.org/en/4.6/tutorials/physics/interpolation/using_physics_interpolation.html . 0.0.8 ainda estava renderizando quando esta etapa foi preparada; teste de upgrade parte do último APK publicado e verificado, 0.0.7. Validação da nova build, perfil real de FPS/memória no aparelho e inspeção das animações permanecem pendentes; manter qualidade e não avançar para novos mapas/infectados.

## 0.0.10 — animações de combate (11/12/2026)
0.0.9 publicada no CI 48630762565 e aprovada pelo jogador no celular. Etapa 05 continua: 48 direções preservadas, quatro poses de disparo e oito de recarga renderizadas por direção, mãos e antebraços articulados, carregador com deslocamento, socket do cano por quadro, estados de ação independentes das pernas, duração de recarga sincronizada à munição, três cues de foley sintetizado, faíscas pré-calculadas. 4032 quadros e 480 atlas previstos, sem resampling, mesma projeção e cenário; sem blend de texturas simultâneas. A passagem entre clipes mantém a fase das pernas; não é ainda animação esquelética contínua. Raycast físico continua no chão para impedir atravessar cobertura. CI inclui validação das poses/sockets, testes de ação/recarga/marcha lateral, APK assinado, upgrade desde o APK 0.0.9 verificado por SHA256 e framebuffer. Avaliação visual, FPS, memória física e qualidade sonora pendentes. Não expandir cenário/infectados antes de aprovar. Próxima fase proposta: física e impactos, depois arsenal.
