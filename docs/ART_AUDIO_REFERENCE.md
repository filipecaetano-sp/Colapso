# Referência técnica de fidelidade — COLAPSO

Base examinada: APK SAS: Zombie Assault 4 2.2.2 fornecido pelo usuário. Dados observados por inspeção dos cabeçalhos PNG e metadados XML dentro do APK, sem execução do aplicativo nem importação de seus recursos para COLAPSO.

## Dados observados
| Recurso | Dimensão do atlas | Células |
|---|---:|---:|
| Jogador | 848 × 652 | 485 |
| Infectado lento | 420 × 404 | 161 |
| Infectado rápido | 452 × 432 | 143 |
| Infectado grande | 944 × 436 | 116 |

O APK contém 395 arquivos WAV. As células XML possuem coordenadas, recorte, dimensão lógica e deslocamento de alinhamento. Células não equivalem necessariamente a quadros de animação únicos. O código nativo compilado não fornece o projeto-fonte integral.

## Critérios de arte e som para a próxima entrega
- Não utilizar os atlas nem os arquivos sonoros originais sem licença. Produzir arte e áudio próprios ou devidamente licenciados.
- Manter escala aparente dos personagens, legibilidade das armas e enquadramento superior; usar resolução maior nos atlas de autoria original sem aumentar arbitrariamente o tamanho dos personagens na tela.
- Alinhar corpo, pernas, arma e efeitos com pivôs estáveis, evitando deslizamento e mudanças bruscas durante o movimento.
- Separar ciclos de marcha, corrida, mira, disparo, recarga, ataque, reação ao dano e morte. Variar visuais por tipo de infectado.
- Criar cenário residencial detalhado com superfícies, objetos e sombras que não comprometam a identificação de obstáculos reais.
- Substituir sons provisórios por gravações licenciadas específicas: ataques, recarga por tipo de arma, explosão, passos, impactos, gritos e ambiente. Ajustar volume, variação, espacialização e sobreposição.
- Validar a experiência em uma missão jogável, com vídeo/captura real do motor e teste no Android; não tratar maior resolução como prova de qualidade artística.

## Limites da versão 0.1.0
Arte vetorial original temporária, movimento de pernas simplificado, som de granada provisório, amostras iniciais reaproveitadas sob CC0 e ausência de avaliação real de fluidez no dispositivo. A primeira missão existe, mas a experiência ainda não é equivalente ao jogo de referência.

## Materiais originais 0.31.0
`tools/generate_environment.py` gera seis superfícies periódicas 512×512 e uma mancha RGBA 256×256 com ruído multiescala e padrões de materiais; sem dependências externas ou conteúdo do APK de referência. Proveniência e SHA256 incluídos no relatório de arte. Fallbacks vetoriais permanecem para edição local sem importação. Sombra direcional é geometria estática, não shadow mapping em tempo real.

## Acabamento 0.37.0
`tools/generate_props.py`: rasterização de SVGs autorais com librsvg, acabamento com Pillow (ruído multiescala, bordas por luminância, luz direcional, riscos recortados pela silhueta). 36 variantes de 18 props, quatro decalques e uma sombra. 384/512 px no maior lado, orçamento de 28 MiB RGBA sem mipmaps ou overhead de GPU; 41 hashes distintos e preservação de alfa verificadas pelo gerador. Dependências apenas de build. Sem conteúdo extraído do APK de referência.

## Arte temática 0.38.0
Doze SVGs autorais dedicados a equipamentos industriais, comerciais, médicos, elétricos, de segurança e pesquisa, rasterizados a 512 px pelo pipeline de props, um sprite por tipo. Total de 53 imagens geradas; orçamento RGBA 35 MiB, excluindo mipmaps/overhead. A geometria física preexistente é reutilizada. Nenhum asset do SAS 4 foi incorporado.

## Iluminação 0.39.0
Textura neutra original de luz radial e sombras Light2D PCF5 com occluders filhos dos corpos físicos. Mantém sombras de contato raster estáticas existentes; não implementa SSAO, iluminação global nem normal maps. Até 96 oclusores selecionados por distância, duas luzes com sombras, fallback sem sombras dinâmicas por método interno. Avaliar custo real em dispositivo. Referência técnica: https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html
