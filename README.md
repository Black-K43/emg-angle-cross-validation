# Joint angle prediction from EMG

This repository contains two methods, evaluated with the same leave-one-subject-out cross-validation:

1. **ARMA + Random Forest** (folder `arma_emg_loso/`).
2. **Neural network** (script `validacion_cruzada_sujetos.m`).

---

# Forearm angle prediction with ARMA + EMG + Random Forest

MATLAB script that predicts the forearm angle **H = 50 samples into the future** (≈ 48.8 ms at Fs = 1024 Hz) from two sEMG channels, using a Random Forest. Each window of 50 samples is described by AR/ARMA coefficients and other features of the EMG envelope. Evaluation is leave-one-subject-out (LOSO): to test subject k, the model is trained on the others, and subject k never enters training. No input or output is normalized.

Two sessions, each trains and tests with **the same movement**:

| Session | Trains and tests with |
|---|---|
| `pronsup` | pronation–supination |
| `flex` | flexion–extension |

The EMG envelope is a causal exponential filter (EMA): `y[n] = a·|x[n]| + (1−a)·y[n−1]`, with `a = 1 − exp(−2π·fc/Fs)` and `fc = 20 Hz`.

## What the script does

1. Loads the training and test files of each subject (`cfg.sujetos`).
2. Computes the EMA envelope of each channel.
3. Chooses the ARMA order by BIC and fits an AR/ARMA model per block of 50 samples.
4. Builds the features (ARMA coefficients, envelope statistics, multiscale means, channel balances).
5. Trains a Random Forest (100 trees) on the training subjects.
6. Predicts the test subject's angle sample by sample, using only past samples, and computes R, R², RMSE, MAE, Fitness (%) and lag.
7. Prints tables in the console, opens one tabbed window per session, and saves the CSV files and `resultados_final.mat`.

## Requirements

- **MATLAB R2019b or later** (uses `tiledlayout` inside tabs, `writecell`, `uitabgroup`).
- **Statistics and Machine Learning Toolbox** (`fitrensemble` for the Random Forest, and `predict`).
- **Econometrics Toolbox** (`arima`, `estimate`, `forecast`; ARMA order by BIC).
- **Parallel Computing Toolbox** (`parpool`, `parfor`). Recommended: without it, everything runs on a single core.

No external libraries are required. To check the installed toolboxes, type `ver` in the MATLAB command window.

### Data

Four text files per subject, with the subject number `n` at the start of the name:

```
n_pronsup_train_0.txt    n_pronsup_test_0.txt
n_flex_train_0.txt       n_flex_test_0.txt
```

Each file has 5 columns: `raw1, raw2, filtered1, filtered2, angle`. The code uses columns **3, 4 and 5**. The files can be in one folder or spread over subfolders (the search is recursive). If `cfg.carpetaDatos` is empty, MATLAB opens a window to choose the folder. Only the subjects in `cfg.sujetos` are read; if a file is missing, the program stops and lists which ones.

## Folder structure

```
arma_emg_loso/
├── main_loso_arma_emg.m      <- this is the file you run
├── configuracion.m           <- run parameters (the only file you edit)
└── funciones/                <- one function per file
    ├── datos/   senal/   arma/   modelo/
    └── validacion/   metricas/   presentacion/   sistema/
```

## Running

1. Set MATLAB's current folder to the folder where you want the results (the folder `resultados_loso_arma_emg/` will be created there).
2. Check `configuracion.m` (above all `cfg.sujetos`).
3. Run `main_loso_arma_emg` with **Run** or `F5`, or type in the command window:

```matlab
main_loso_arma_emg
```

4. If `cfg.carpetaDatos` is empty, choose the folder that contains the `.txt` files.

Things to respect:

- Do not run the script section by section (F9): MATLAB would not find the `funciones/` folder.
- Do not move `funciones/`: it must stay next to `main_loso_arma_emg.m`. The script adds the path itself, including on the pool workers.
- Do not keep on your MATLAB path other `.m` files with the same names as the functions (for example an old `metricas.m`). Check with `which -all metricas`.

## Schemes: order in which the functions run

### General flow (`main_loso_arma_emg.m`)

```mermaid
flowchart TD
    A["configuracion()<br/>parameters + validations"] --> B["Choose the data folder<br/>(uigetdir if cfg.carpetaDatos is empty)"]
    B --> C["buscarArchivoSujeto + leerCrudo<br/>one unit = subject x movement"]
    C --> D["configurarPoolParalelo<br/>+ addpath on the workers"]
    D --> E["calcularEnvolvente (EMA)<br/>for all files"]
    E --> F["For each session: pronsup, flex"]
    F --> G["correrSesion<br/>(see below)"]
    G --> F
    G --> H["Comparison table and ARMA order used"]
    H --> I["Save CSV and resultados_final.mat<br/>open the windows"]
```

### Inside a session (`correrSesion`)

```mermaid
flowchart TD
    A["resolverOrden<br/>(estimarOrdenARMA, BIC)"] --> B["calcularCacheSujeto, per file:<br/>ARMA coefficients of 2000 train blocks<br/>and of all test windows"]
    B --> C["tablaParametros<br/>session parameters"]
    C --> D["LOSO rounds, one per test subject:<br/>ejecutarRonda (see below)<br/>+ medirLatencia with that round's model"]
    D --> E["CSV per subject, summary and resources"]
    E --> F["entrenarModelos with all subjects<br/>modelo_final.mat"]
    F --> G["Tables A-F in the console<br/>with imprimirTabla"]
    G --> H["One tabbed window:<br/>Parameters, Summary, Tables, Subjects"]
```

The ARMA coefficients are computed **once per file**: from each train file, 2000 random blocks; from each test file, one window per sample (this simulates online use, with only past samples).

### One LOSO round (`ejecutarRonda`)

```mermaid
flowchart LR
    A["Training subjects<br/>(all except k)"] --> B["entrenarModelos<br/>stacks the train rows"]
    B --> C["entrenarRF<br/>Random Forest"]
    C --> D["estimarConModelo<br/>on subject k's test file"]
    D --> E["metricas<br/>R, R², RMSE, MAE, Fitness, lag"]
```

### How each row of model inputs is built

```
 filtered EMG1, EMG2 (cols. 3 and 4)
        │
        ├─ calcularEnvolvente ──► EMA envelope of each channel
        │
        └─ for each block of W = 50 samples:
              ajustarARMABloque ──► AR/ARMA coefficients of EMG1 and EMG2 ─┐
              estadisticosBloques9 ► 6 envelope statistics                  ├─► featuresEMGPura ──► input row
              mediaCausal ────────► multiscale means [25 100 250 500]       │      (≈ 23, depends on the order)
              channel balances + log(n1/n2) ───────────────────────────────┘
                                                                              │
                                              entrenarRF / estimarConModelo ◄─┘
                                                      │
                                                      └─► angle at t + H
```

### Full call tree

<details>
<summary>Show the tree (which function calls which)</summary>

```
main_loso_arma_emg
├─ buscarArchivoSujeto
├─ calcularEnvolvente
├─ configurarPoolParalelo
├─ correrSesion
│  ├─ calcularCacheSujeto
│  │  ├─ ajustarBloquesChunk
│  │  │  └─ ajustarARMABloque
│  │  └─ estadisticosBloques9
│  ├─ dibujarResumen
│  ├─ ejecutarRonda
│  │  ├─ entrenarModelos
│  │  │  ├─ entradasNivel
│  │  │  ├─ entrenarRF
│  │  │  ├─ featuresEMGPura
│  │  │  │  └─ mediaCausal
│  │  │  ├─ iniciosTrain
│  │  │  └─ prepararBosqueRapido
│  │  │     └─ predecirBosqueRapido
│  │  ├─ estimarConModelo
│  │  │  ├─ anclarEstimacion
│  │  │  ├─ entradasNivel
│  │  │  ├─ featuresEMGPura
│  │  │  │  └─ mediaCausal
│  │  │  ├─ pronosticarPuntos
│  │  │  │  ├─ pronosticarBloque
│  │  │  │  │  └─ estabilizarPolinomio
│  │  │  │  └─ pronosticoARRapido
│  │  │  │     └─ estabilizarPolinomio
│  │  │  └─ rellenarCoefs
│  │  ├─ memoriaMatlabMB
│  │  └─ metricas
│  │     ├─ calcularLag
│  │     └─ calcularR2
│  ├─ entrenarModelos
│  │  ├─ entradasNivel
│  │  ├─ entrenarRF
│  │  ├─ featuresEMGPura
│  │  │  └─ mediaCausal
│  │  ├─ iniciosTrain
│  │  └─ prepararBosqueRapido
│  │     └─ predecirBosqueRapido
│  ├─ estimarConModelo
│  │  ├─ anclarEstimacion
│  │  ├─ entradasNivel
│  │  ├─ featuresEMGPura
│  │  │  └─ mediaCausal
│  │  ├─ pronosticarPuntos
│  │  │  ├─ pronosticarBloque
│  │  │  │  └─ estabilizarPolinomio
│  │  │  └─ pronosticoARRapido
│  │  │     └─ estabilizarPolinomio
│  │  └─ rellenarCoefs
│  ├─ filaAgregada
│  │  └─ fmtN
│  ├─ filaEstad
│  │  └─ fmtN
│  ├─ fmtN
│  ├─ graficarSujeto
│  ├─ guardarFigura
│  ├─ guardarTablaCSV
│  ├─ imprimirTabla
│  ├─ medirLatencia
│  │  ├─ ajustarARMABloque
│  │  ├─ entradasNivel
│  │  ├─ estadisticosBloques9
│  │  ├─ featuresEMGPura
│  │  │  └─ mediaCausal
│  │  ├─ predecirBosqueRapido
│  │  ├─ pronosticarBloque
│  │  │  └─ estabilizarPolinomio
│  │  └─ pronosticoARRapido
│  │     └─ estabilizarPolinomio
│  ├─ resolverOrden
│  │  └─ estimarOrdenARMA
│  ├─ rotuloUnidad
│  ├─ tablaEnTab
│  ├─ tablaParametros
│  │  ├─ ternario
│  │  └─ textoEnvolvente
│  ├─ ternario
│  └─ textoCorto
│     └─ textoEnvolvente
├─ fmtN
├─ imprimirTabla
├─ leerCrudo
└─ textoEnvolvente
```

`pronosticarPuntos`, `pronosticarBloque`, `pronosticoARRapido`, `anclarEstimacion` and `estabilizarPolinomio` are only used in the modes that include the angle (`cfg.modos` different from `{'EMG'}`). `estimarUnaPrediccion` is the reference version of a real-time prediction; the run does not call it, and `medirLatencia` repeats its steps with a timer per stage.

</details>

---

# Leave-one-subject-out cross-validation for angle prediction from EMG

MATLAB script that predicts the joint angle `H` samples into the future from two EMG channels, using a neural network (`fitnet`, Levenberg-Marquardt) with autoregressive feedback. Evaluation is done by leave-one-subject-out cross-validation: the network is trained on 9 subjects and tested on the remaining one, and the process is repeated for all 10 subjects.

## What the script does

1. Loads the training and test data of each subject.
2. Orders the training subjects by Mahalanobis distance (progressive training).
3. Extracts causal EMG features (iEMG and zero crossings over a 100 ms window).
4. Trains the network (with closed-loop iterations, `iter_cl`).
5. Predicts the test subject's angle and computes R, R², RMSE and Fitness (%).
6. Prints tables in the console and tabbed figures, and saves `resultados_validacion_cruzada.mat`.

## Requirements

- **MATLAB R2019b or later** (uses `tiledlayout`, `readmatrix`, `yline`).
- **Deep Learning Toolbox** (`fitnet`, `train`, `mapminmax`).
- **Parallel Computing Toolbox** (`parfor`, `parpool`, `parallel.pool.DataQueue`). It is required even if you only have one core.

No external libraries are required and there is nothing else to install.

To check the installed toolboxes, type `ver` in the MATLAB command window.

## Folder structure

The data must be next to the script, like this:

```
my-repo/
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

Each `.txt` file must contain at least 5 columns: column 3 is the EMG of channel 1, column 4 is the EMG of channel 2, and column 5 is the angle.

For the flexion movement, the files are named `N_flex_train_0.txt` and `N_flex_test_0.txt`.

## Running

1. Download or clone this repository into a folder on your computer.
2. Place the `subject 1` ... `subject 10` folders with the data in that same folder.
3. Open MATLAB and go to that folder (`cd 'path/to/the/folder'`) or open it in the "Current Folder" panel.
4. Open `validacion_cruzada_sujetos.m` and click **Run**, or type in the command window:

```matlab
validacion_cruzada_sujetos
```

## Switching between pronsup and flex

At the start of the script, in the parameters section, there is this line:

```matlab
p.movimiento = 'pronsup';   % 'pronsup' or 'flex'
```

- To use the pronation/supination data: `'pronsup'`.
- To use the flexion data: `'flex'`.

There is nothing else to change. The script looks for `N_<movement>_train_0.txt` and `N_<movement>_test_0.txt` in each subject's folder.

## Main parameters

| Parameter | Value | Description |
|---|---|---|
| `p.fs_hz` | 1024 | Sampling frequency (Hz) |
| `p.H` | 50 | Prediction horizon (samples) |
| `p.nu`, `p.ny` | 3, 3 | Input and output delays |
| `p.nh` | 10 | Hidden-layer neurons |
| `p.ventana_ms` | 100 | Feature window (ms) |
| `p.iter_cl` | 5 | Closed-loop training iterations |
| `p.pct_ent` | 100 | Percentage of the training data used |
| `p.progresivo` | true | Progressive training, subject by subject |
| `p.movimiento` | 'pronsup' | Movement to use (`'pronsup'` or `'flex'`) |
| `n_sujetos` | 10 | Number of subjects |
| `usar_paralelo` | true | Use `parfor` with a local pool |

## Outputs

- Metrics and resources tables (time, RAM, latency) in the console.
- Tabbed figure: one tab per test subject, a summary, the resources and a table.
- File `resultados_validacion_cruzada.mat` containing all the results.

## Troubleshooting

- **"No se encontro ... dentro de la carpeta subject N"**: check that the folder and the file name match, and that `p.movimiento` has the right value.
- **Error with `parpool` or `DataQueue`**: the Parallel Computing Toolbox is not installed.
- **Out of memory**: set `usar_paralelo = false` or reduce `p.pct_ent`.
