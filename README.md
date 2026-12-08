# The_Chrismas_Cube
work in a factory where you solve rubiks cube


Un jeu Godot 4 où tu es un lutin de l'atelier du Père Noël. Ton travail : résoudre des
Rubik's cubes et les envoyer au Père Noël. Plus le cube est grand, plus tu gagnes d'or...
mais l'atelier devient de plus en plus inquiétant.

## Jouer

1. Installe [Godot 4.7](https://godotengine.org/download) (ou plus récent).
2. Dans Godot : **Importer** puis choisis le fichier `project.godot`.
3. Appuie sur **F5** : le menu d'accueil s'ouvre (**Commencer**, **Paramètres**, **Quitter**).
4. **Commencer** lance la cinématique d'introduction (**Entrée** pour la passer), puis le jeu.

## L'arrivée à l'usine

La toute première fois, tu arrives **en voiture** : un renne conduit, toi tu es à la place
du passager (la souris permet de regarder autour de toi, **Entrée** pour passer). La voiture
traverse la forêt et s'arrête devant le **portail** de l'usine. Appuie sur **E** pour
**sortir de la voiture**... et regarde le renne repartir comme dans un dessin animé
(klaxon, roues qui patinent, boing ! et zoum vers le ciel).

Le portail est fermé par un **code à 4 chiffres** (différent à chaque partie). Le renne
te donne un indice... **Regarde** le tapis « BIENVENUE » devant le portail (« E : pousser
le tapis » ne s'affiche que quand tu vises le tapis) et appuie sur **E** pour le pousser.
Ensuite, vise le boîtier du pilier de droite et appuie sur **E** pour taper le code
(à la souris ou avec les chiffres du clavier, **Entrée** pour valider).

Une fois le portail ouvert, c'est enregistré : les parties suivantes commencent dans
l'atelier. « Effacer la sauvegarde » fait revivre l'arrivée.

Dans **Paramètres** : volume, musique, luminosité, sensibilité de la souris, plein écran et
effacement de la sauvegarde.

Le plein écran (**F11**) ne marche pas quand le jeu s'affiche dans l'onglet « Jeu » de
l'éditeur : c'est une limite de Godot. Pour l'essayer, désactive l'option « Intégrer le jeu »
(*Embed Game*) de cet onglet, ou exporte le jeu.

## Contrôles

**En te promenant** (vue à la première personne) :

| Action | Contrôle |
|---|---|
| Marcher | W A S D (disposition QWERTY) ou les flèches |
| Regarder autour | Souris |
| Courir | Maj |
| Sauter | Espace |
| Utiliser ce que tu vises (résoudre le cube, pousser le tapis, taper le code) | E |
| Sortir de la voiture (à l'arrivée) | E |
| Pause (reprendre, paramètres, menu) | Échap |
| Plein écran | F11 |

**Au poste de résolution** :

| Action | Contrôle |
|---|---|
| Tourner une tranche | Clic gauche sur le cube + glisser |
| Tourner autour du cube | Clic droit + glisser (ou glisser à côté du cube) |
| Zoom | Molette |
| Annuler | Ctrl+Z |
| Quitter le poste | E |
| Résoudre (debug) | `` ` `` (touche en haut à gauche, sous Échap) |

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
  sapin décoré, établis, étagères pleines de cadeaux, guirlande lumineuse, une horloge
  arrêtée à minuit moins une et l'affiche de « l'employé du mois »...
- **Dehors** : il neige ! Forêt de sapins enneigés, bonshommes de neige, traîneau,
  lampadaires, boîte aux lettres du Père Noël, un étang gelé (avec un trou dans la glace),
  et des traces de pas qui partent de la route... jusqu'à un bonnet de lutin abandonné.
- **La route** : talus de neige, jalons rouges et blancs, panneaux « USINE DU PÈRE NOËL »
  et « attention rennes ».
- **La cour** : une clôture en bois avec une guirlande lumineuse, un portail en fer forgé
  avec un clavier à code, une caméra de surveillance qui te suit des yeux, et la cabane
  du gardien (il y a quelqu'un à la fenêtre... quand on la regarde de loin).

## Sons

Tous les sons sont fabriqués par synthèse, sans fichier téléchargé, par
`tools/generate_sounds.py` (il faut Python 3 et numpy). Pour les refaire ou les modifier :

```
python3 tools/generate_sounds.py
```

Musique de boîte à musique (« Jingle Bells », domaine public), pas sur le bois et dans la
neige, feu de cheminée, vent dehors, clic du cube, carillon de victoire, grelots de l'envoi,
machine à écrire et grondements de la cinématique, moteur de la voiture, portière,
grincement du portail, bips du clavier à code, tapis qui glisse, et le départ du renne
(klaxon, boing, zoum et petite étoile qui scintille).

## Structure

```
project.godot
scenes/menu.tscn        Menu d'accueil (scène de départ)
scenes/intro.tscn       Cinématique d'introduction
scenes/main.tscn        Le jeu
scripts/menu.gd         Menu d'accueil : cube qui flotte, neige, boutons
scripts/intro.gd        La cinématique (dessinée en code)
scripts/sound.gd        Les sons et la musique (autoload)
scripts/main.gd         Le jeu : modes marche / résolution, interface, menu pause
scripts/arrival.gd      L'arrivée en voiture (conduite par un renne) et son départ
scripts/gate.gd         La clôture, le portail, le clavier à code, le tapis, la cabane
scripts/keypad_ui.gd    Le clavier à code (à l'écran)
scripts/player.gd       Le lutin (déplacement à la première personne)
scripts/workshop.gd     L'atelier (murs, fenêtres, toit, meubles...)
scripts/outside.gd      L'extérieur (neige, forêt, décors)
scripts/props.gd        Les modèles 3D (cadeaux, sapins, voiture, renne...)
scripts/settings.gd     Paramètres du joueur (autoload)
scripts/settings_panel.gd  Panneau « Paramètres » (menu et pause)
scripts/ui_style.gd     Style commun des boutons et panneaux
scripts/rubik_cube.gd   Cube N x N (construction, rotations, détection « résolu »)
scripts/game_state.gd   Argent, déblocages, sauvegarde (autoload)
sounds/                 Les sons (.wav)
tools/generate_sounds.py  Fabrique les sons
tests/test_cube.gd      Tests : godot --headless --path . -s tests/test_cube.gd
```
