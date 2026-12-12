# Operador militar V2 — prova visual isolada
Base: d801f413a38602cccee0f7bd44ec3663dc9295be, versão 0.0.32 em CI. Não substituir a abertura nem interromper publicação. Branch preview/operator-military-v2.
Comparar o modelo de produção antigo e uma revisão própria: anatomia menos arredondada, proporção craniana, tronco mais natural, cinto modular, pouches, colete MOLLE, proteção auricular, detalhes de capacete, joelheiras, botas e rifle. Postura com joelhos flexionados, inclinação para frente, apoio e clearance dos pés, passos táticos, recuo, deslocamento lateral, corrida e poses de combate. O preview não usa assets externos nem muda o APK.
Workflow separado gera 64 poses por modelo em oito direções e resolução 256 original, mesma câmera e âncora. Testes matemáticos e validação de imagens/muzzle. Diferença de pixels não demonstra qualidade estética; inspeção humana é obrigatória.
Após aprovação: separar rig de produção de render de cenário, renderizar camadas superior/inferior nas 48 direções, conferir alinhamento, sockets e ciclos; executar gate Android. Ainda não é substituição funcional do jogador, não prometer novo APK com este protótipo.

## Integração 0.0.33
Prova visual aprovada em CI 48896665826. Pipeline de produção separado em render_operator_v2.py, pacote e validação próprios; APK e teste de runtime exigem as texturas novas. Preview permanece referência, não prova de qualidade final.

## Ranger V5 — 0.0.36
Substituição de botas cúbicas por malha anatômica assimétrica, solado separado, calcanhar estreito e biqueira arredondada. Capacete aberto, rosto, óculos, equipamento curvo, uniforme verde-oliva e colete cáqui. Escala visual 1,24 (era 1,16); preserva âncora, colisão, câmera, 48 direções e sockets. Inspeção humana da prévia e teste em celular continuam obrigatórios. Cache de infectados e mapas não muda.

## Ranger — movimento expandido 0.0.37
720 atlas em 48 direções; ciclos de caminhada, corrida, deslocamento lateral e recuo de 16 quadros; idle de 8, disparo de 6, recarga de 12 e transição reversível de arma de 10 quadros. Controle direito levanta arma, soltá-lo baixa a arma junto ao peito. No PC, botão direito mira e esquerdo dispara. Fase da passada baseada no deslocamento, rotação gradual e cache LRU de 64 atlas para limitar memória de texturas. Validação da postura e transição no jogo de produção; a fluidez efetiva deve ser medida no aparelho. Esta etapa usa o mesmo fuzil visual (não cria modelos separados de pistola ou faca).
