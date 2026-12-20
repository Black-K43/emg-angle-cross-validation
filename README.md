# Validation croisée par sujet (leave-one-subject-out) pour la prédiction d'angle à partir de l'EMG

Script MATLAB qui prédit l'angle articulaire à `H` échantillons dans le futur à partir de deux canaux EMG, à l'aide d'un réseau de neurones (`fitnet`, Levenberg-Marquardt) avec rétroaction autorégressive. L'évaluation se fait par validation croisée par sujet : on entraîne sur 9 sujets et on teste sur le sujet restant, puis on répète l'opération pour les 10 sujets.

## Ce que fait le script

1. Charge les données d'entraînement et de test de chaque sujet.
2. Ordonne les sujets d'entraînement selon la distance de Mahalanobis (entraînement progressif).
3. Extrait des caractéristiques causales de l'EMG (iEMG et passages par zéro sur une fenêtre de 100 ms).
4. Entraîne le réseau (avec des itérations en boucle fermée, `iter_cl`).
5. Prédit l'angle du sujet de test et calcule R, R², RMSE et Fitness (%).
6. Affiche des tableaux dans la console et des figures à onglets, et enregistre `resultados_validacion_cruzada.mat`.

## Prérequis

- **MATLAB R2019b ou version ultérieure** (utilise `tiledlayout`, `readmatrix`, `yline`).
- **Deep Learning Toolbox** (`fitnet`, `train`, `mapminmax`).
- **Parallel Computing Toolbox** (`parfor`, `parpool`, `parallel.pool.DataQueue`). Il est nécessaire même si vous n'avez qu'un seul cœur.

Aucune bibliothèque externe n'est requise et il n'y a rien d'autre à installer.

Pour vérifier les toolboxes installées, tapez `ver` dans la fenêtre de commandes de MATLAB.

## Structure des dossiers

Les données doivent se trouver à côté du script, comme ceci :

```
mon-depot/
├── validacion_cruzada_sujetos.m
├── README.md
├── subject 1/
│   ├── 1_pronsup_train_0.txt
│   └── 1_pronsup_test_0.txt
├── subject 2/
│   ├── 2_pronsup_train_0.txt
│   └── 2_pronsup_test_0.txt
...
└── subject 10/
```

Chaque fichier `.txt` doit contenir au moins 5 colonnes : la colonne 3 correspond à l'EMG du canal 1, la colonne 4 à l'EMG du canal 2 et la colonne 5 à l'angle.

Pour le mouvement de flexion, les fichiers s'appellent `N_flex_train_0.txt` et `N_flex_test_0.txt`.

## Exécution

1. Téléchargez ou clonez ce dépôt dans un dossier de votre ordinateur.
2. Placez les dossiers `subject 1` ... `subject 10` contenant les données dans ce même dossier.
3. Ouvrez MATLAB et placez-vous dans ce dossier (`cd 'chemin/vers/le/dossier'`) ou ouvrez-le dans le panneau « Current Folder ».
4. Ouvrez `validacion_cruzada_sujetos.m` et cliquez sur **Run**, ou tapez dans la fenêtre de commandes :

```matlab
validacion_cruzada_sujetos
```

## Basculer entre pronsup et flex

Au début du script, dans la section des paramètres, se trouve cette ligne :

```matlab
p.movimiento = 'pronsup';   % 'pronsup' ou 'flex'
```

- Pour utiliser les données de pronation/supination : `'pronsup'`.
- Pour utiliser les données de flexion : `'flex'`.

Il n'y a rien d'autre à modifier. Le script cherche `N_<mouvement>_train_0.txt` et `N_<mouvement>_test_0.txt` dans le dossier de chaque sujet.

## Paramètres principaux

| Paramètre | Valeur | Description |
|---|---|---|
| `p.fs_hz` | 1024 | Fréquence d'échantillonnage (Hz) |
| `p.H` | 50 | Horizon de prédiction (échantillons) |
| `p.nu`, `p.ny` | 3, 3 | Retards des entrées et de la sortie |
| `p.nh` | 10 | Neurones de la couche cachée |
| `p.ventana_ms` | 100 | Fenêtre des caractéristiques (ms) |
| `p.iter_cl` | 5 | Itérations d'entraînement en boucle fermée |
| `p.pct_ent` | 100 | Pourcentage des données d'entraînement utilisé |
| `p.progresivo` | true | Entraînement progressif sujet par sujet |
| `p.movimiento` | 'pronsup' | Mouvement à utiliser (`'pronsup'` ou `'flex'`) |
| `n_sujetos` | 10 | Nombre de sujets |
| `usar_paralelo` | true | Utiliser `parfor` avec un pool local |

## Sorties

- Tableaux de métriques et de ressources (temps, RAM, latence) dans la console.
- Figure à onglets : un onglet par sujet de test, un résumé, les ressources et un tableau.
- Fichier `resultados_validacion_cruzada.mat` contenant tous les résultats.

## Dépannage

- **« No se encontro ... dentro de la carpeta subject N »** : vérifiez que le dossier et le nom du fichier correspondent, et que `p.movimiento` a la bonne valeur.
- **Erreur avec `parpool` ou `DataQueue`** : le Parallel Computing Toolbox n'est pas installé.
- **Manque de mémoire** : mettez `usar_paralelo = false` ou réduisez `p.pct_ent`.
