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
