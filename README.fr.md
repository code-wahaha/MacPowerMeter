# Mac Power Meter

[English](README.md) · [简体中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md) · **Français** · [Deutsch](README.de.md) · [MIT](LICENSE)

Suivez la puissance instantanée (W) de votre Mac Intel dans la barre des menus. L’app cumule séparément l’énergie consommée (kWh) sur secteur et sur batterie. L’interface est disponible en anglais et en chinois simplifié.

<img src="panel-en.png" width="350" alt="Mac Power Meter">

## Compiler et lancer l’app

Il faut macOS 15 ou version ultérieure, un Mac Intel dont le capteur AppleSMC `PSTR` est accessible et les outils en ligne de commande de Xcode avec Swift et le SDK de macOS 15 ou ultérieur. L’app a été testée sur un MacBook Pro Intel. Les Mac à puce Apple n’ont pas été testés.

Téléchargez le dépôt et exécutez ces commandes dans le dossier contenant `build.sh`.

```sh
zsh build.sh
open build/MacPowerMeter.app
```

Le script compile l’app, lui applique une signature ad hoc locale et lance les tests de mesure. Pour un usage quotidien, quittez l’app, déplacez-la dans Applications et relancez-la. Vous pouvez l’ajouter dans **Réglages Système → Général → Ouverture et extensions**. N’exécutez qu’une seule copie à la fois.

## Utilisation

- Cliquez sur la puissance pour ouvrir ou fermer le panneau. Un clic droit permet de choisir la langue ou de quitter l’app.
- Le panneau affiche l’énergie et la durée mesurée pour chaque source, ainsi que l’énergie totale. La vitesse des ventilateurs est relevée uniquement quand le panneau est ouvert.
- **New note** lance un relevé nommé qui se poursuit même si vous débranchez le Mac. **End** l’enregistre. **Reset totals** conserve tous les relevés, y compris celui en cours.

## Mesure et stockage

L’app relève la puissance environ une fois par seconde. Elle multiplie la moyenne de deux valeurs successives par le temps écoulé. À 50 W en moyenne pendant deux heures, la consommation est de 0,10000 kWh. Cette estimation porte sur le système. La consommation à la prise et la charge de la batterie ne sont pas mesurées séparément.

La veille, les longues interruptions, les valeurs manquantes et l’intervalle de changement de source sont exclus. Un tiret indique une valeur indisponible. Les données restent dans `~/Library/Application Support/MacPowerMeter/energy-v1.json` sans transmission réseau. Au redémarrage, le cumul reprend à la dernière sauvegarde. Un arrêt forcé peut faire perdre environ 15 secondes de données.

## Tests sur le Mac

Ces tests utilisent des données temporaires. Laissez le panneau ouvert jusqu’à la fin de chaque test.

```sh
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --english
build/MacPowerMeter.app/Contents/MacOS/MacPowerMeter --ui-check --chinese
```
