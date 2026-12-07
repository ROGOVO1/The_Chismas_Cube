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

**En te promenant** (vue à la première personne) :

| Action | Contrôle |
|---|---|
| Marcher | ZQSD sur AZERTY (WASD sur QWERTY) ou les flèches |
| Regarder autour | Souris |
| Courir | Maj |
| Sauter | Espace |
| Résoudre le cube (près du socle) | E |
| Pause (reprendre, paramètres, menu) | Échap |

**Au poste de résolution** :

| Action | Contrôle |
|---|---|
| Tourner une tranche | Clic gauche sur le cube + glisser |
| Tourner autour du cube | Clic droit + glisser (ou glisser à côté du cube) |
| Zoom | Molette |
| Annuler | Ctrl+Z |
| Quitter le poste | E |
| Résoudre (debug) | `` ` `` (touche en haut à gauche, ² sur AZERTY) |

## Cubes

| Cube | Récompense | Prix pour débloquer |
|---|---|---|
| 2x2 | 10 or | gratuit |
| 3x3 | 50 or | 30 or |
| 4x4 | 200 or | 150 or |
| 5x5 | 1000 or | 600 or |

Un cube résolu part par la **cheminée** vers le Père Noël, qui répond par une lettre...
de plus en plus étrange.

## Le monde

- **L'atelier** : une cabane en bois avec fenêtres, toit enneigé, cheminée avec du feu,
  sapin décoré, établis, étagères pleines de cadeaux, guirlande lumineuse.
- **Dehors** : il neige ! Forêt de sapins enneigés, bonshommes de neige, traîneau,
  lampadaires, boîte aux lettres du Père Noël.

## Structure

```
project.godot
scenes/menu.tscn        Menu d'accueil (scène de départ)
scenes/main.tscn        Le jeu
scripts/menu.gd         Menu d'accueil : cube qui flotte, neige, boutons
scripts/main.gd         Le jeu : modes marche / résolution, interface, menu pause
scripts/player.gd       Le lutin (déplacement à la première personne)
scripts/workshop.gd     L'atelier (murs, fenêtres, toit, meubles...)
scripts/outside.gd      L'extérieur (neige, forêt, décors)
scripts/props.gd        Les modèles 3D (cadeaux, sapins, bonhomme de neige...)
scripts/settings.gd     Paramètres du joueur (autoload)
scripts/settings_panel.gd  Panneau « Paramètres » (menu et pause)
scripts/ui_style.gd     Style commun des boutons et panneaux
scripts/rubik_cube.gd   Cube N x N (construction, rotations, détection « résolu »)
scripts/game_state.gd   Argent, déblocages, sauvegarde (autoload)
tests/test_cube.gd      Tests : godot --headless --path . -s tests/test_cube.gd
```
