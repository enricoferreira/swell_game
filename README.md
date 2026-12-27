# Swell

Swell é um jogo de surf em primeira pessoa para Windows, em que o mar do jogo segue o mar real do dia em cada pico. A parte do mar real ainda não está pronta: hoje o jogador escolhe o tamanho do mar.

Feito na Godot 4.7, com GDScript e shaders.

## Como abrir

1. Baixe a Godot 4.7, versão padrão (sem .NET): https://godotengine.org/download/archive/
2. Descompacte este projeto em uma pasta.
3. Na Godot, clique em **Importar** e escolha o arquivo `project.godot`.
4. Aperte **F5** para jogar.

Quase tudo é criado por código quando o jogo começa. Por isso `main.tscn` aparece vazia no editor: a cena de verdade só existe com o jogo rodando.

## Onde está cada coisa

| Arquivo | O que faz |
| --- | --- |
| `scripts/main.gd` | Fluxo do jogo, câmeras, luz, som, pegadas, qualidade automática |
| `scripts/sea.gd` | Séries de ondas: nascem, crescem, quebram e morrem; espuma e vapor |
| `scripts/wave.gd` | Forma de uma onda na CPU, usada pela física |
| `scripts/water.gd` | Malhas e texturas da água |
| `scripts/player.gd` | Andar, remar, furar onda, drop, surfe, voo, vaca e nota |
| `scripts/body.gd` | Esqueleto e posturas do surfista |
| `scripts/board.gd` | As três pranchas |
| `scripts/scenery.gd` | Praia, relevo, coqueiros e vegetação |
| `scripts/hud.gd` | Menu, pausa e informações na tela |
| `shaders/wave.gdshaderinc` | Forma da onda na placa de vídeo (mesma conta de `wave.gd`) |
| `shaders/water.gdshader` | Cor, luz e espuma da água |
| `shaders/veil.gdshader`, `mist.gdshader` | Cortina do tubo e vapor na base |
| `shaders/sky.gdshader` | Céu e nuvens |
| `shaders/skin.gdshader` | Pele, bermuda e cabelo |
| `data/` | Dados gerados: seção da onda, mar, espuma, relevo, corpo e sons |

## Para mexer primeiro

- **Pranchas:** a tabela `BP` no topo de `scripts/player.gd` (remada, estabilidade, giro, arrasto).
- **Tamanho do mar:** a linha `"mar"` da função `on_opt` em `scripts/main.gd`.
- **Cor da água:** `deep_col` e `glow_col` em `shaders/water.gdshader`.

Se mudar a forma da onda em `wave.gdshaderinc`, mude também em `wave.gd`. Se as duas ficarem diferentes, a prancha descola da água.

## O que é simulado

- **Água em volta da prancha** (`scripts/ondula.gd`, `shaders/ondula.gdshader`): equação da onda numa janela de 20 m que segue o surfista. A prancha empurra a água, e a espuma é arrastada e some sozinha.
- **Gotas** (`shaders/borrifo.gdshader`, `gota.gdshader`): nascem da própria onda e da borda da prancha, em rajadas irregulares, com arrasto do ar.
- **Respingos** (`assets/agua/respingo*.img`): 8 filmes gerados por `ferramentas/splash.c`, com 90 a 130 mil gotas cada.
- **Luz no tubo** (`data/tubo_sdf.bin`): campo de distância da seção da onda. O shader segue o raio do sol pela lâmina e o reflexo dentro do tubo.
- **Prancha** (`scripts/player.gd`): inclinação com inércia, raio de curva, força lateral máxima, derrapagem e pernas que comprimem e soltam.

## Créditos

Tudo abaixo é CC0 (domínio público): pode usar, mudar e vender, sem obrigação de citar.

- Céus fotografados: ambientCG (DaySkyHDRI040B, 069B, 031B, 020B e EveningSkyHDRI046B)
- Areia, rochas, casca de coqueiro, samambaia, pedras e árvore usada nas fotos da mata: Poly Haven e ambientCG
- Corpo, pele, cabelo e olhos do surfista: MakeHuman, sistema de assets. As texturas vieram do pacote do Ubuntu (versão 1.1.1), cujos arquivos ainda trazem o aviso antigo AGPL; a equipe do MakeHuman publica hoje os mesmos assets como CC0. Antes de vender o jogo, troque pelos arquivos do pacote oficial: https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html

A mata distante usa impostores: cada árvore foi fotografada de 8 ângulos (`assets/mata/atlas_A.img`) e o shader `copa.gdshader` escolhe as fotos conforme a posição da câmera.
