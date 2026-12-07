# The_Chrismas_Cube
work in a factory where you solve rubiks cube


Un jeu Godot 4 où tu es un lutin de l'atelier du Père Noël. Ton travail : résoudre des
Rubik's cubes et les envoyer au Père Noël. Plus le cube est grand, plus tu gagnes d'or...
mais l'atelier devient de plus en plus inquiétant.

## Jouer

1. Installe [Godot 4.7](https://godotengine.org/download) (ou plus récent).
2. Dans Godot : **Importer** puis choisis le fichier `project.godot`.
3. Appuie sur **F5** : le menu d'accueil s'ouvre (**Commencer**, **Paramètres**, **Quitter**).

Dans **Paramètres** : volume, luminosité, sensibilité de la souris, plein écran et
effacement de la sauvegarde.

## Contrôles

| Action | Contrôle |
|---|---|
| Tourner une tranche | Clic gauche sur le cube + glisser |
| Tourner la caméra | Clic droit + glisser (ou glisser dans le vide) |
| Zoom | Molette |
| Annuler | Ctrl+Z |
| Pause (reprendre, paramètres, menu) | Échap |
| Résoudre (debug) | `` ` `` (touche en haut à gauche, ² sur AZERTY) |

## Cubes

| Cube | Récompense | Prix pour débloquer |
|---|---|---|
| 2x2 | 10 or | gratuit |
| 3x3 | 50 or | 30 or |
| 4x4 | 200 or | 150 or |
| 5x5 | 1000 or | 600 or |

## Horreur

- La **jauge de peur** monte pendant que tu résous. La lampe vacille, et des yeux rouges
  s'approchent dans le noir. À 100 %, *quelque chose* vient mélanger ton cube.
- Les **lettres du Père Noël** deviennent de plus en plus étranges à chaque livraison.
- Plus tu livres de cubes, plus les couleurs « saignent » et la guirlande vire au rouge.

## Structure

```
project.godot
scenes/menu.tscn        Menu d'accueil (scène de départ)
scenes/main.tscn        Le jeu
scripts/menu.gd         Menu d'accueil : cube qui flotte, neige, boutons
scripts/main.gd         Atelier, caméra, interface, peur, menu pause
scripts/settings.gd     Paramètres du joueur (autoload)
scripts/settings_panel.gd  Panneau « Paramètres » (menu et pause)
scripts/ui_style.gd     Style commun des boutons et panneaux
scripts/rubik_cube.gd   Cube N x N (construction, rotations, détection « résolu »)
scripts/game_state.gd   Argent, déblocages, sauvegarde (autoload)
tests/test_cube.gd      Tests : godot --headless --path . -s tests/test_cube.gd
```
