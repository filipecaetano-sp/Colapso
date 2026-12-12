# COLAPSO — fluxo de desenvolvimento acelerado
Decisão solicitada por Filipe em 11/12/2026. Base estável 0.0.33 (CI 48898191197), 0.0.32 também aprovada.

## Dia a dia
- Trabalhar sobre main, ler arquivos por lote e escrever um commit coerente com os arquivos relacionados e testes. Não criar APK a cada ajuste.
- Cada push de código em main dispara fast-ci.yml: dois jobs paralelos (Python/configuração/validadores e Godot/análise GDScript/lógica independente de assets). O job rápido antigo é cancelado quando chega um commit mais recente; o job de release nunca é cancelado por esta regra.
- Não declarar teste runtime completo a partir do CI rápido: sem arte gerada, sem Blender, SDK, emulador ou APK. Guardar um marco funcional e não acumular código quebrado.
- Reutilizar versão nativa durante desenvolvimento. Avançar versionCode e versionName juntos apenas no próximo lote publicável.

## Release deliberada
- Quando o usuário solicitar APK ou quando concluir um lote importante, preparar no mesmo commit project.godot, export_presets.cfg e .github/release-request.json, com versão e code correspondentes. O assistente faz isso diretamente via GitHub. Alternativa local: python3 tools/release_request.py --prepare "Descrição do lote". O arquivo dispara android.yml em main. Também existe workflow_dispatch para recuperação/reexecução.
- O CI completo mantém todos os gates de arte, navegação, runtime, assinatura, upgrade, Android real no emulador e publicação. Continuar desenvolvendo depois do envio sem interromper essa versão; não solicitar outro release antes de validar ou corrigir o atual.
- Se o CI completo falhar por código e a versão ainda não publicada for corrigida, atualizar a razão no marcador junto com a correção para disparar novamente. Não alterar marcador para cada ajuste menor.
- Versão 0.0.33 permanece publicada. A implantação deste fluxo não gera APK repetido.

## Reuso
- Cache de executável Godot 4.6-stable compartilhado pelos fluxos, verificação de versão, download fallback.
- Cache somente dos templates Android e verificação de integridade ZIP; download oficial fallback. Não cachear arquivo de assinatura junto com ferramentas. Preservar cache de assinatura e verificação SHA-256 já existentes.
- Caches independentes de mapas, operadores, infectados e Gradle permanecem intactos. Não invalidar arte por alterações de gameplay. Mudança no conteúdo exige reconstrução dos recursos afetados.
- Render distribuído por direções em runners paralelos será introduzido no próximo rig que realmente precisar de render; não alterar renderizadores aprovados somente para forçar reconstrução. Medir ganho real e custo de concorrência. Ainda não é implementação de renderização distribuída.
- Não diminuir qualidade, remover regressões de release, mudar pacote ou quebrar saves para obter velocidade.

## Render paralelo — 0.0.35
Implementado primeiro bake distribuído por categoria: dois runners simultâneos para operador e infectados, cache validado por hash, build final dependente e revalidação. Não reduzir amostras ou resolução. A duração real depende da fila/cache; não estimar ganho antes da execução.

## Falha tardia de 0.0.35
A primeira geração dos atores passou; teste final falhou ao comparar arrays de números provenientes de JSON. Corrigir contrato e antecipar testes de JSON, manifestos reais, texturas e lógica antes de Android. CI completo passa pelo gate de fonte antes de renderizar. Logs de Blender no arquivo com cauda limitada no console. Não alterar fontes/chaves de arte quando o problema é somente teste/runtime. Reuso de cache depende de disponibilidade do GitHub.
