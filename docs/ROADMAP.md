# COLAPSO — Roadmap oficial do recomeço (2026-12-09)

## Decisões irrevogáveis para a primeira versão
- Nome COLAPSO. Recomeço do zero após a limpeza da main. Não reutilizar nenhum código, asset, mapa, sistema, arquivo ou save legado. Não copiar conteúdo proprietário de SAS Zombie Assault 4.
- Referência de experiência: SAS 4, twin-stick top-down militar. Identidade original terrestre, sombria, semirrealista, pós-apocalíptica.
- Godot 4.6, GDScript, física 2D, arte 2.5D pré-renderizada em Blender, câmera ortográfica superior inclinada. Projeção e escala únicas para cenário, atores, colisão, sombras e pivôs. Testar OpenGL Compatibility e Mobile Vulkan na mesma cena antes de alterar o padrão.
- Android horizontal, tela cheia e áreas seguras; offline; sem anúncios, compras, login ou multiplayer na primeira versão.
- Usuário só dispõe de celular e ChatGPT Plus; não exigir modelagem, programação, recortes ou operação de editor. Desenvolvimento, testes, produção artística automatizada e publicação via GitHub Actions, dentro das cotas gratuitas disponíveis. Não prometer qualidade AAA nem FPS sem medir.
- Qualidade acima de quantidade. Um mapa aprovado antes de qualquer expansão. Nenhum avanço de escopo para esconder problemas de arte, controles, física ou desempenho.
- APK Gradle, assinatura consistente, validação de manifesto, instalação e abertura obrigatórias. ID novo com armazenamento separado do legado. Guardar fontes e proveniência de arte/áudio. Não publicar candidatos como se fossem aprovados.
- Meta de 60 FPS (16,67 ms), teste com 64–100 inimigos quando existirem e estabilidade térmica de 30 minutos no dispositivo; metas condicionadas às medições.

## História
O Projeto Gênesis desenvolvia armas biológicas. O agente fictício GEN-X escapou e provocou o Grande Colapso. A Divisão Ômega investiga a origem da catástrofe, resgata sobreviventes e encontra evidências da Diretoria Atlas. Slogan: O mundo caiu. A missão continua. Primeira campanha Protocolo Zero.

## Primeira missão: Quarentena
Um hospital urbano após o Colapso. Chegar ao estacionamento; investigar recepção e corredores; restabelecer energia de emergência; encontrar pesquisador; recuperar documentos; enfrentar horda durante fuga; derrotar chefe e extrair. Recepção, estacionamento/ambulâncias, enfermarias, centro cirúrgico, laboratório, farmácia e saída de emergência. Arquitetura autoral interligada, caminhos alternativos, distribuição variável de eventos e loot sem salas aleatórias genéricas.

Escopo da primeira versão jogável: 1 operador; faca, pistola, fuzil e espingarda; 3 infectados com silhuetas, animações e comportamentos distintos; 1 chefe; granada, barris, portas, caixas, objetos destrutíveis; munição, dinheiro, vida e armas. Missão de 8–15 minutos como alvo. Menu, pausa, carregamento, HUD twin-stick, recarga, granadas, troca, interação, configurações e resultado. Sem multiplayer.

## Sequência e gates
| Etapa | Entrega | Critério de aprovação |
|---|---|---|
| 00 | Limpeza integral | Concluído: 341 arquivos removidos, árvore vazia no commit 819be4f |
| 01 | Fundação Godot | 0.0.1: projeto novo, importação sem erros e Gradle reproduzível; CI pendente |
| 02 | Pipeline artístico | 0.0.1: script de renderização original, projeção e manifesto espacial; revisão visual pendente |
| 03 | Protótipo de ambiente | 0.0.1: recepção experimental com colisões; revisar captura e APK |
| 04 | Personagem, câmera e movimentação | Primeiro movimento/mira no laboratório; refinar após teste físico |
| 05 | Animações direcionais | 8 direções, respiração, passos, corrida, strafe, marcha ré, disparo, recarga, faca, reação, queda/morte; sem saltos de pivô ou escala |
| 06 | Física e interação | Formas coerentes, massa/atrito/impulso, portas, caixas e cobertura; testes de cantos e obstáculos |
| 07 | Combate | Quatro armas, cadências, munição, recarga, dispersão, recuo, impacto, hitscan/projéteis, sem atravessar cobertura |
| 08 | IA dos infectados | Três famílias realmente distintas, navegação, ataques, antecipação, hordas sem spawn visível injusto, chefe |
| 09 | Hospital completo | Layout autoral, salas interligadas, rotas e objetivos, materiais/props específicos |
| 10 | Iluminação e materiais | Bake consistente, luzes interativas, sombras de contato, oclusão, sem excesso de escurecimento |
| 11 | Áudio e ambiente | Foley licenciado/original, espacialização, variações de armas, ambiência contextual |
| 12 | UI/UX definitiva | HUD discreto, controles configuráveis, áreas seguras, telas de menu/pausa/resultado, multi-touch |
| 13 | Quarentena jogável | Sequência completa com vitória, derrota, reinício, narrativa integrada e recompensas |
| 14 | Otimização Android | Perfil CPU/GPU, memória, carregamento, 30 min térmico, 60 FPS alvo, comparar renderizadores |
| 15 | Aprovação do usuário | APK instalado no celular, combate, exploração e aparência satisfatórios |
| 16 | Expansão | Somente depois da aprovação: novos mapas, classes, progressão, multiplayer |

## Padrão artístico e físico
Modelos originais com materiais, bevels, iluminação e escala compartilhados; renderização ortográfica em oito direções inicialmente; separar chão, objetos, oclusores e atores em futuras etapas. A 0.0.1 usa cenário estático completo como prova de perspectiva, sem oclusão dinâmica, e poses estáticas de operador; não tratar como arte definitiva. Refinar modelo articulado, animações, atlas, pivôs e sombreamento antes de produzir os demais mapas. O manifesto espacial deve ser gerado da mesma geometria que o render, sem colisões invisíveis arbitrárias. Usar física localizada para grandes hordas.

## Referências técnicas
Godot 4.6: https://docs.godotengine.org/en/4.6/tutorials/editor/command_line_tutorial.html
Godot Gradle: https://docs.godotengine.org/en/stable/tutorials/export/android_gradle_build.html
Blender background: https://docs.blender.org/manual/en/4.0/advanced/command_line/arguments.html
Nenhum arquivo de jogos terceiros utilizado.

## Registro de validação — correção da primeira compilação 0.0.1
Run 48432516825 falhou na primeira renderização, antes do Godot/Android, com `RuntimeError: Error: Build without OpenImageDenoiser` no Blender Ubuntu 4.0.2. Substituição pelo binário oficial Blender 4.5.3 LTS com verificação SHA-256 publicada pelo fabricante, teste mínimo real de Cycles CPU com OIDN e seleção explícita do denoiser. Nenhuma redução de resolução, amostragem ou qualidade; etapa 02 permanece em validação até o novo CI renderizar e a cena ser conferida. Referência oficial: https://download.blender.org/release/Blender4.5/ .

## Validação 0.0.1 — Android SDK
Run 48432967240: Cycles OIDN aprovado, render original e oito poses aprovados, dimensões PNG e manifesto aprovados, Godot importou e testou movimento/mira e colisão (12 footprints). Falhou exclusivamente na action android-actions/setup-android@v3, que executou sdkmanager tools e recebeu `Failed to find package 'tools'`. Atualizada para v4 (Node24, packages: platform-tools, cmdline tools 12266719); SDK/Java e ferramentas conferidos explicitamente; wrapper Gradle validado; cache de certificado salva antes de exportar, com comparação SHA-256 do certificado de assinatura. Nenhum arquivo legado incorporado e nenhum ajuste gráfico. CI seguinte ainda precisa aprovar exportação, instalação, abertura e captura Android. Etapas 01–04 em validação; não ampliar escopo sem APK.

## Validação 0.0.1 — configuração de textura mobile
Run 48433932986: render, importação, movimento, colisão, SDK e Gradle 8.11.1 aprovados; exportador Godot rejeitou o preset Android com mensagem vazia (`Cannot export project with preset Android due to configuration errors`). Investigação do código oficial 4.6-stable: `platform/android/export/export_plugin.cpp`, `has_valid_project_configuration`, retorna false sem mensagem quando `ResourceImporterTextureSettings::should_import_etc2_astc()` é falso; em Linux desktop a função depende do override `rendering/textures/vram_compression/import_etc2_astc` em `editor/import/resource_importer_texture_settings.cpp`. A configuração estava ausente; agora ativada e confirmada por teste headless. Reimportação, logs verbosos e preflight de Java/ADB/template/keystore; sem redução de resolução, sem avançar escopo. Próxima compilação deve comprovar exportação e instalação. Causa inferida com forte evidência de código-fonte, não confirmação de correção por APK ainda.

## 0.0.2 — movimento articulado (09/12/2026)
0.0.1: CI 48435609216 concluído com sucesso, APK instalado e jogo aprovado pelo usuário no aparelho. Etapas 01–03 validadas como fundação/prova de perspectiva; etapa 04 aprovada em sua forma inicial. Início da etapa 05: hierarquia de quadril/joelho/tornozelo, IK sagital, torso e pernas independentes com 8 direções, 4 quadros idle + 10 walk + 10 run por camada/direção (384 renders), atlas sem perda, pivô fixo e escala anterior, fase por deslocamento físico, marcha ré, lead de câmera. Materiais e detalhes de equipamento refinados. Testes: direções, fase, ré, colisão e configuração Android. Pendentes: validação do novo CI e do jogador, oclusão por objetos, animações de combate, rig skinned se necessário após inspeção, armas e física interativa. Nenhuma expansão de mapa nem reutilização do legado. Novo APK mantém ID e assinatura da 0.0.1 e incrementa versionCode para 2.

## 0.0.2 — hardening da compilação
Run 48437402502: renderização 384 quadros, 48 atlas e testes Godot aprovados. Gradle falhou no download de dependências com HTTP 429 do Maven Central; log também apontou ícone ausente (não causou o 429). Ações: mirror HTTPS documentado pelo Google, patch estrito dos repositórios da distribuição oficial Godot, preflight Gradle, cache persistente de arte já validada antes do Android e cache de dependências, retries limitados para falhas transitórias com cooldown, ícone original e verificação de versão e sintaxe, CRC integral PNG, certificado da versão instalada fixado, atualização real de 0.0.1 para 0.0.2 com marcador de dados privados, verificação do APK antes de publicar release draft. Sem redução gráfica; sem novo conteúdo. Referências: https://central.sonatype.org/faq/429-error/ ; https://docs.cloud.google.com/docs/buildpacks/java ; https://docs.github.com/en/actions/tutorials/build-and-test-code/java-with-gradle ; https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_android.html . A nova execução ainda precisa comprovar o sucesso de ponta a ponta. A chave é de desenvolvimento em cache, não chave de produção; futura solução permanente necessária antes de distribuir comercialmente.

## 0.0.3 — primeira física de cenário
0.0.2 publicada com CI 48440012009 aprovado; usuário enviou captura instalada e solicitou continuidade. Mantida projeção, escala e rig. Fase 06: passes de piso/mobiliário, Y-sort por âncora de chão, três corpos móveis com massa e amortecimento, porta deslizante com proteção contra fechamento ocupado, botão contextual e desgaste de piso. Colisões projetadas dos footprints; rotação dos móveis bloqueada devido ao sprite único. Testes headless da porta, impulso, locomoção e integridade; APK 0.0.3 deve atualizar 0.0.2 preservando dados. Ainda sem destruição, combate e hospital completo; oclusão aproximada por âncora, sombra móvel local, não iluminação dinâmica completa. CI e validação visual pendentes.

## 0.0.4 — primeira etapa de combate
0.0.3: CI 48442533015 aprovado, APK publicado. Fase 06 aprovada em testes automatizados (camadas, porta, corpos móveis), avaliação física no aparelho pendente. Fase 07 iniciada: fuzil fictício automático, 30+90 munições, intervalo de disparo configurado, recarga temporizada, raycast de colisão desde o operador para impedir atravessar cobertura próxima, dano e recuperação de dois alvos, efeitos limitados, áudio sintetizado original, impulso em móveis, interface de munição/recarga, botão contextual e controles preservados. Testes de cadência, recarga, cobertura, dano, reinício de alvos e limites. Sem alterações aos renders ou mapa; cache reutilizável. Recuo visual experimental e ponto de saída aproximado; animações específicas de disparo/recarga, granadas, outras armas, infectados e destruição pendentes. CI e avaliação no celular ainda necessárias. Versão 0.0.4, versionCode 4, assinatura original e teste de atualização de 0.0.3.

## 0.0.5 — direção artística antes dos infectados
0.0.4 validada em CI 48445210271. Por solicitação do jogador, priorizar biblioteca mestre de assets militares/pós-apocalípticos, curadoria e padrão artístico antes de expandir combate. Catálogo 12 packs, 3 entradas CC0 de produção (duas superfícies ambientCG e modelo Medical Box Poly Haven), materiais mestres, paleta de skins e política de licença, inventário separado de 4 ZIPs Kenney. Integração Blender de materiais PBR e modelo médico na bancada sem modificar colisões, cenário ou gameplay. Quaternius candidato: verificar edição/licença e aquisição, depois rig/retarget/preview; não redistribuir originais. Render, testes de regressão e atualização 0.0.4→0.0.5 pendentes. Migração do mapa para prefabs e skins definitivas seguem no roadmap.

## 0.0.6 — correção de prioridade visual
0.0.5 compilou mas usuário informou ausência de melhoria visível; imagem publicada repetiu digest de 0.0.4. Substituição real de móveis por seis modelos Poly Haven, layout data-driven, texturas reforçadas, iluminação e faixas de quarentena; preservação de física e combate. Gate antes/depois dos renders e captura Android, comparação quantitativa e prova visual, sem publicação se repetição. Não confundir alteração de biblioteca com melhoria perceptível. Modelo do operador e infectados não mudaram. Packs grandes continuam pendentes. CI pendente.

### Correção 0.0.6 — validação visual no aparelho virtual
Run 48494349422: 57,11% dos pixels do cenário renderizado mudaram, seis modelos importados, testes e APK aprovados; captura externa idêntica bloqueou release. Causa da captura idêntica ainda não confirmada. Agora CI solicita quadro único com nonce no armazenamento privado, aguarda frame_post_draw do Godot, exporta PNG da viewport e metadados da câmera, compara pixels do mundo contra renders antigo/novo com limiar de proximidade e erro absoluto, preserva captura ADB separada como diagnóstico. Casos sintéticos positivo, antigo, preto e nonce velho. Não contornar validação, não aumentar custo de render no jogador. Inventário Kenney separado substituído por cópia CC0 fixada em commit e checkout seletivo; sem aprovação artística automática. Quaternius permanece candidato. CI novo ainda pendente.

### 0.0.6 — correção do backend gráfico e orientação
Run 48502533658: render, importação Godot, APK assinado e atualização de dados aprovados; framebuffer 1080×2400 praticamente preto, CanvasShaderGLES3 e SceneShaderGLES3 falharam com GL_MAX_FRAGMENT_UNIFORM_VECTORS (261) usando SwiftShader OpenGL. Gate bloqueou publicação corretamente. Inventário de assets run 48502533739 aprovado. Ajustes: backend do emulador para swangle (ANGLE sobre SwiftShader), orientação Sensor Landscape (4), rejeição explícita de erro de shader e captura vertical, teste de regressão. Mantidos limiares visuais, renderer do jogo, qualidade, assets, assinatura e versão. Novo CI precisa confirmar renderização e aprovação. Referências: https://github.com/godotengine/godot/issues/109550 ; https://developer.android.com/studio/run/emulator-acceleration ; https://docs.godotengine.org/en/4.6/classes/class_projectsettings.html .

### 0.0.6 — validação automatizada concluída em 10/12/2026
Run [48513689640](https://github.com/filipecaetano-sp/Colapso/actions/runs/48513689640) aprovado de ponta a ponta: render comparativo, testes Godot, APK assinado, upgrade com preservação de dados, emulador em paisagem e gate de framebuffer real. [Release 0.0.6](https://github.com/filipecaetano-sp/Colapso/releases/tag/rebuild-0.0.6-48513689640) publicada com APK e comparação visual. Avaliação humana no celular ainda pendente. Inventário [48502533739](https://github.com/filipecaetano-sp/Colapso/actions/runs/48502533739) confirmou 388 GLB: Furniture 140, Industrial 25, Factory 143, Survival 80.

### Biblioteca mestre — seleção e revisão visual (próximo gate)
Seleção explícita de 24 modelos CC0 (seis por kit), caminhos conferidos no commit fixado do espelho, SHA-256 obrigatório antes de importar. Pipeline separado renderiza 512 px por candidato em Cycles CPU com OIDN, mesma direção ortográfica do jogo (0,-8,22), dimensões originais e escala de revisão documentadas; quatro folhas de contato, validação de enquadramento e pixels visíveis, metadados e proveniência. Normalização apenas para inspeção, não para colisões. Nenhuma aprovação artística automática ou fonte bruta no APK. Arquivos exclusivos de curadoria não disparam compilação Android redundante. Novo CI de curadoria pendente; após inspeção, escolher modelos compatíveis e adaptar materiais, escala/pivô e footprints antes de integrar à recepção ou ampliar o hospital. Quaternius segue pendente de licença e aquisição.

## 0.0.7 — prioridade absoluta: controle e locomoção (10/12/2026)
0.0.6 publicada, CI 48513689640 aprovado e jogador confirmou instalação e teste. Feedback: movimentação, direcionamento e controles precisam de fluidez. Retornar à etapa 05 antes de expandir o mapa ou infectados. 24 direções reais igualmente espaçadas na tela (15°, em vez de aproximadamente 45°), 1152 quadros originais de tronco/pernas, 144 atlas com crop comum por camada sem redimensionamento, pivô original preservado. Direção contínua da mira, margem angular pequena, fase de marcha ré integrada com sinal, histerese de caminhada/corrida e disparo, velocidade progressiva, analógicos adaptados à altura do viewport, cancelamento de toque/foco/pausa. Teste circular completo, multitoque, histerese, regressões de física e combate, verificação APK, upgrade assinado 0.0.6→0.0.7 e framebuffer Android. Cenário, armas, qualidade de render e escopo mantidos. CI e sensação no aparelho pendentes; não afirmar FPS sem medir. Próxima etapa condicionada ao feedback: animações específicas de strafe, tiro e recarga, ajuste de controle e eventual 32+ direções após perfil de memória.
