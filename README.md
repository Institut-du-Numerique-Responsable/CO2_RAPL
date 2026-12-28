<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Institut-du-Numerique-Responsable/.github/main/profile/assets/inr-logo-horizontal-blanc.svg">
    <img src="https://raw.githubusercontent.com/Institut-du-Numerique-Responsable/.github/main/profile/assets/inr-logo-horizontal-couleur.svg" alt="Institut du Numérique Responsable" width="300">
  </picture>
</p>

🇬🇧 [English version](README.en.md)

# CO2_RAPL : estimer l'empreinte carbone d'un processeur sous Linux

Ce script Bash affiche en continu la puissance électrique du processeur d'une machine Linux et les émissions de CO2 équivalent (CO2e) associées. Il lit les compteurs d'énergie RAPL intégrés au processeur : aucun wattmètre, aucun agent à installer.

**[Page du projet](https://institut-du-numerique-responsable.github.io/CO2_RAPL/)** : présentation courte et questions fréquentes.

Il mesure **le processeur, pas le serveur entier**. Lisez les [limites](#limites) avant d'utiliser ses chiffres.

## Démarrage rapide

```bash
git clone https://github.com/Institut-du-Numerique-Responsable/CO2_RAPL.git
cd CO2_RAPL
sudo ./co2_rapl.sh
```

Le script affiche une ligne par seconde. `Ctrl+C` l'arrête.

```
⚡ Consommation CPU : 15.2340 W | 🌍 CO2e estimé : 173.4983 µg/s
⚡ Consommation CPU : 18.5670 W | 🌍 CO2e estimé : 211.4575 µg/s
```

## RAPL en bref

RAPL (*Running Average Power Limit*) est une interface qu'Intel a introduite avec les processeurs Sandy Bridge, en 2011. Elle remplit deux fonctions : plafonner la puissance du processeur et compter l'énergie qu'il consomme. AMD propose une interface similaire depuis l'architecture Zen, en 2017.

Le noyau Linux expose ces compteurs sous forme de fichiers, grâce au système [powercap](https://www.kernel.org/doc/html/latest/power/powercap/powercap.html) :

| Fichier dans `/sys/class/powercap/intel-rapl:0/` | Contenu |
|---|---|
| `name` | Nom de la zone mesurée, par exemple `package-0` |
| `energy_uj` | Énergie cumulée, en microjoules |
| `max_energy_range_uj` | Valeur maximale du compteur avant son retour à zéro |

RAPL découpe la machine en domaines :

| Domaine | Ce qu'il couvre | Lu par ce script |
|---|---|---|
| `package` | Un processeur entier, y compris `core` et `uncore` | Oui, pour chaque processeur |
| `core` | Les cœurs | Non, déjà compris dans `package` |
| `uncore` | Certains composants du processeur hors des cœurs | Non, déjà compris dans `package` |
| `dram` | La mémoire vive, sur certains modèles | Non |
| `psys` | La plateforme, sur certaines machines ; son contenu varie | Non |

### Du compteur au CO2e

RAPL donne une énergie, pas une puissance. Le script lit le compteur deux fois et divise l'écart par le temps écoulé :

```
Puissance (W)     = énergie consommée (J) ÷ durée (s)
Émissions (µg/s)  = puissance (W) × facteur d'émission (kg/kWh) ÷ 3600 × 1 000 000
```

Exemple : un processeur qui consomme 15,234 W avec un facteur de 0,041 kg CO2e/kWh émet environ 173,5 µg de CO2e par seconde.

Le compteur revient à zéro après avoir atteint son maximum, au bout d'une soixantaine de secondes sous forte charge selon Intel. Le script corrige ce débordement.

## Pourquoi cette approche est pertinente

- **Elle s'appuie sur les compteurs du processeur.** Selon [Raffin et Trystram (2024)](https://arxiv.org/abs/2401.15985), RAPL est plus précis que les modèles statistiques d'estimation.
- **Elle suit bien la consommation réelle.** [Khan et al. (2018)](https://doi.org/10.1145/3177754) ont mesuré une corrélation de 0,99 entre RAPL et la prise électrique, sur une machine Haswell et avec un test de charge mémoire. [Jay et al. (2023)](https://doi.org/10.1109/CCGrid57682.2023.00020) trouvent environ 0,95 entre plusieurs outils logiciels et un wattmètre externe.
- **Elle coûte peu.** Khan et al. jugent négligeable l'effet des lectures RAPL sur les performances. Vous n'achetez aucun matériel.
- **Elle réagit vite.** Vous voyez en une seconde l'effet d'un réglage, d'une requête ou d'une nouvelle version de votre code.

RAPL convient donc pour **comparer** : deux versions d'un programme sur la même machine, avec la même charge, ou un serveur avant et après réglage.

## Limites

**Le périmètre se réduit au processeur.** Le script ne compte ni la mémoire vive, ni les disques, ni la carte graphique dédiée, ni le réseau, ni les ventilateurs, ni les pertes de l'alimentation. Il ignore aussi la climatisation du centre de données. Le total réel est plus élevé.

**Aucun coefficient fixe ne rattrape l'écart.** Jay et al. constatent une différence importante et variable entre les outils logiciels et le wattmètre. Pour connaître la consommation d'un serveur, mesurez-la à la prise ou avec une alimentation instrumentée.

**La fabrication n'est pas comptée.** L'extraction des matières, la production, le transport et la fin de vie du matériel exigent une analyse du cycle de vie. Le CO2e ne dit rien non plus de l'eau consommée ou des ressources épuisées.

**Le facteur d'émission est une moyenne annuelle nationale.** L'intensité carbone de l'électricité change d'une heure à l'autre. Le résultat est un ordre de grandeur, et les quatre décimales affichées ne reflètent pas sa précision.

**RAPL mesure la machine, pas un programme.** Tout ce qui tourne en même temps entre dans le chiffre. Mesurez d'abord la machine au repos, puis répétez vos essais.

**L'accès dépend du matériel.** Beaucoup de machines virtuelles et d'offres cloud n'exposent pas ces compteurs. Leur précision varie selon la génération du processeur, et le filtrage de sécurité d'Intel, s'il est actif, ajoute du bruit aux mesures.

| Votre besoin | RAPL convient-il ? |
|---|---|
| Comparer deux versions d'un code sur la même machine | Oui |
| Suivre l'évolution de la charge d'un processeur | Oui |
| Connaître la consommation totale d'un serveur | Non, utilisez un wattmètre |
| Comparer deux machines différentes | Avec prudence, le périmètre peut varier |
| Établir le bilan carbone d'un service numérique | Non, ce n'est qu'une donnée d'entrée |

## Prérequis

- Linux sur une machine physique
- Processeur Intel (Sandy Bridge ou plus récent) ou AMD Zen, pris en charge par votre noyau
- `bash`, `awk` et `date` (GNU coreutils)
- Accès root

Vérifiez la présence de RAPL :

```bash
cat /sys/class/powercap/intel-rapl:*/name
```

La commande doit afficher au moins `package-0`. Le dossier s'appelle `intel-rapl` sur les processeurs AMD aussi.

## Pourquoi `sudo` ?

En 2020, l'attaque [PLATYPUS](https://platypusattack.com/) a montré qu'un programme sans privilège pouvait déduire des clés de chiffrement en observant les compteurs RAPL (CVE-2020-8694). Depuis Linux 5.10, seul root peut lire `energy_uj`. [Intel recommande](https://www.intel.com/content/www/us/en/developer/articles/technical/software-security-guidance/advisory-guidance/running-average-power-limit-energy-reporting.html) de conserver cette restriction.

> [!WARNING]
> Les versions précédentes de ce README conseillaient d'ouvrir ces fichiers à tous avec `chmod a+r` ou une règle udev. N'appliquez plus ce conseil. Si vous l'avez suivi, annulez-le :
>
> ```bash
> sudo rm -f /etc/udev/rules.d/99-rapl.rules
> sudo chmod 400 /sys/class/powercap/intel-rapl*/*/energy_uj
> ```

## Configuration

Modifiez ces valeurs en tête de `co2_rapl.sh` :

| Variable | Rôle | Défaut |
|---|---|---|
| `CO2_FACTOR` | Facteur d'émission, en kg CO2e/kWh | `0.041` (France, 2025) |
| `SAMPLE_INTERVAL` | Intervalle entre deux mesures, en secondes. Restez sous 60 | `1` |

### Facteurs d'émission par pays

Valeurs 2025, sur le cycle de vie de la production d'électricité :

| Pays | Facteur (kg CO2e/kWh) |
|---|---|
| Norvège | 0.028 |
| France | 0.041 |
| Allemagne | 0.330 |
| États-Unis | 0.384 |
| Chine | 0.525 |

Source : [Ember (2026), via Our World in Data](https://ourworldindata.org/grapher/carbon-intensity-electricity), arrondi au gramme. Vous y trouverez les autres pays. Pour un bilan réglementaire, prenez le facteur que votre méthode impose, par exemple celui de la [Base Empreinte de l'ADEME](https://base-empreinte.ademe.fr/).

## Dépannage

**« aucun compteur RAPL »** : chargez le module du noyau, puis relancez le script.

```bash
sudo modprobe intel_rapl_msr
```

Pour le charger à chaque démarrage :

```bash
echo "intel_rapl_msr" | sudo tee /etc/modules-load.d/intel-rapl.conf
```

Si l'erreur persiste, votre processeur ou votre noyau ne prend pas RAPL en charge, ou vous êtes dans une machine virtuelle.

**« lecture de l'énergie réservée à root »** : lancez le script avec `sudo`.

## Tester le script

Le test utilise de faux compteurs. Il ne demande ni RAPL, ni root.

```bash
bash tests/test_co2_rapl.sh
```

## Pour aller plus loin

- [Scaphandre](https://hubblo-org.github.io/scaphandre-documentation/) : agent de suivi de la consommation d'énergie
- [Alumet](https://alumet.dev/) : outil de mesure qui réunit plusieurs sources, dont RAPL et les cartes graphiques Nvidia

### Références

- G. Raffin, D. Trystram, [*Dissecting the software-based measurement of CPU energy consumption: a comparative analysis*](https://arxiv.org/abs/2401.15985), 2024
- M. Jay et al., [*An experimental comparison of software-based power meters: focus on CPU and GPU*](https://doi.org/10.1109/CCGrid57682.2023.00020), CCGrid 2023 ([texte intégral](https://perso.ens-lyon.fr/laurent.lefevre/pdf/CCGRID2023_Ostapenco_Jay_Lefevre.pdf))
- K. N. Khan et al., [*RAPL in Action: Experiences in Using RAPL for Power Measurements*](https://doi.org/10.1145/3177754), ACM TOMPECS, 2018 ([texte intégral](https://helda.helsinki.fi/server/api/core/bitstreams/bdc6c9a5-74d4-494b-ae83-860625a665ce/content))
- M. Lipp et al., [*PLATYPUS: Software-based Power Side-Channel Attacks on x86*](https://platypusattack.com/), IEEE S&P 2021

## Contribuer

Ouvrez une issue ou une pull request. Le [guide de contribution](CONTRIBUTING.md) décrit les étapes.

## Licence

[CC0 1.0](LICENSE)
