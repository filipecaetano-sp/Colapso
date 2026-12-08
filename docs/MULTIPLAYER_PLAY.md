# Multiplayer e publicação — 0.95.0

Implementado nesta etapa: transporte ENet UDP porta 24560, lobby direto por IP, anfitrião + três clientes, lista e prontidão controladas pelo anfitrião, mensagens de falha, timeout e desconexão. Sem autenticação, criptografia, descoberta automática, convite, partida cooperativa ou persistência online. Não exponha a porta à internet pública nesta etapa; a conexão é experimental em rede de confiança. Nenhuma interação com saves.

## Próximos marcos
1. Separar sessão de transporte de simulação; servidor headless autoritativo, tick de 60 Hz, snapshots inicialmente 15–20 Hz, input sequenciado e limitado, replicação de entidades com IDs estáveis, interpolação e reconciliação. Cliente nunca escolhe dano, recompensas, spawn ou inventário.
2. Implementar autenticação via HTTPS, tokens curtos vinculados à sessão, diretório privado/público e matchmaking, código de sala com expiração, rate limit, regras por região e reconexão com estado revalidado. Validar transporte protegido, mitigação de abuso e custos de servidor.
3. Integrar primeiro contenção cooperativa, validar dois e quatro clientes com perda de pacotes, latência e desconexão; expandir campanha, resgate, extração, vacina, chefes e eventos apenas após estabilização. Rankings somente com resultados verificados pelo servidor.

## Play Store
- Preset Google Play AAB separado, Gradle, API 36, arm64, pacote com.filipecaetano.colapso, versão 131. Requer template Gradle e SDK 36, upload key protegida e Play App Signing. Não alterar certificado do APK de testes.
- Verificar 16 KB com bundletool e ELF, instalação de APKs do bundle e requisitos vigentes no momento de lançamento. AAB ainda não exportado.
- Para contas pessoais novas, teste fechado com pelo menos 12 testadores por 14 dias contínuos antes de solicitar produção.
- Antes de lançamento público: política de privacidade real publicada, formulário Data safety, classificação indicativa, exclusão de conta se houver criação de conta, retenção e minimização de dados, processo de suporte e revisão de permissões. Não há anúncios, compras ou telemetria remota nesta versão.
- Fontes oficiais: https://developer.android.com/google/play/requirements/target-sdk ; https://developer.android.com/guide/practices/page-sizes ; https://support.google.com/googleplay/android-developer/answer/14151465 ; https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_android.html ; https://docs.godotengine.org/en/4.6/tutorials/networking/high_level_multiplayer.html

## Protocolo de medição
Comparar mesma missão, aparelho, resolução, tier Ultra, seed, horda e temperatura inicial. ADB logcat COLAPSO_PERF registra FPS, CPU/processo, física, chamadas de desenho, RAM estática e VRAM reportada. Usar Godot Profiler/Visual Profiler para atribuição de custo e ferramenta de frame timeline Android para p95/p99. Benchmark headless não representa FPS GPU/mobile. Não reduzir assets, iluminação ou resolução no Ultra. Metas 60/90/120 dependem do hardware e refresh.
