# U-KAN for medical image segmentation

**Team course project** · [Validation results](#validation-results) · [Prediction gallery](#prediction-gallery) · [Reproduction guide](#reproduction-guide)

Does attention help U-KAN recover fine boundaries in ultrasound and colonoscopy images? Our team reproduced [U-KAN](https://github.com/CUHK-AIM-Group/U-KAN) and compared four models. I added a channel and spatial attention module and led our team’s review of the results.

![At four decoder scales, the network adds the encoder skip features to the upsampled decoder features and applies channel attention followed by spatial attention.](docs/skip-attention.svg)

At each of four scales, the decoder adds the corresponding encoder features to its upsampled output. The [attention variant](src/ukan_course/models/attention_ukan.py) then reweights channels and spatial locations in sequence. The [baseline](src/ukan_course/models/ukan.py) passes this sum forward unchanged.

## Validation results

We compared four models on the same image-level split within each dataset, using 256 × 256 inputs, 100 epochs and seed `2981`. The table reports validation Dice from [checkpoint evaluation](scripts/evaluate.py). Higher scores indicate greater overlap with the reference mask.

| Model | Parameters | BUSI Dice | CVC-ClinicDB Dice |
| :--- | ---: | ---: | ---: |
| [U-Net](src/ukan_course/models/unet.py) | 7,763,041 | 0.7782 | 0.8766 |
| [U-KAN without KAN layers](configs/busi_no_kan.yaml) | 2,764,561 | 0.7869 | 0.8700 |
| [U-KAN](src/ukan_course/models/ukan.py) | 6,356,689 | **0.8147** | **0.8810** |
| [U-KAN with attention](src/ukan_course/models/attention.py) | 6,362,713 | 0.8074 | 0.8656 |

**Attention.** Validation Dice fell by 0.74 percentage points on BUSI and 1.54 points on CVC-ClinicDB. These paired runs cover one seed and one training budget. Additional runs with seed `6142` or extended training have no matched attention counterpart.

**KAN ablation.** Replacing the KAN layers with linear layers lowered Dice in the checkpoint evaluations. This change reduced the parameter count from 6.36M to 2.76M, so the comparison leaves the effect of model capacity unresolved.

**A discrepancy on BUSI.** At seed `2981`, the best logged validation IoU favored the model without KAN layers (0.6793 vs. 0.6581). Re-evaluating the saved checkpoints reversed the ranking (0.6486 vs. 0.6874). The [diagnostics](experiments/tables/training_diagnostics.csv) record both sets of values. The cause remains unresolved, so we treat the BUSI ablation as provisional.

[All runs and metrics](experiments/tables/segmentation_results.csv) · [Training diagnostics](experiments/tables/training_diagnostics.csv) · [Configurations](configs/) · [Split lists](data/splits/)

## Prediction gallery

Each row shows the image, reference mask, U-KAN prediction, attention prediction and the attention model’s error map. **Red** marks false positives, **blue** marks false negatives and **white** marks correctly segmented foreground. Open a figure to inspect the boundary pixels.

| BUSI · Breast ultrasound | CVC-ClinicDB · Colonoscopy |
| :---: | :---: |
| [![Four BUSI validation images, reference masks, both predictions and spatial error maps](experiments/figures/busi_prediction_comparison.png)](experiments/figures/busi_prediction_comparison.png) | [![Four CVC-ClinicDB validation images, reference masks, both predictions and spatial error maps](experiments/figures/cvc_prediction_comparison.png)](experiments/figures/cvc_prediction_comparison.png) |

<details>
<summary>Dataset samples and training curves</summary>

| BUSI | CVC-ClinicDB |
| :---: | :---: |
| ![BUSI samples](experiments/figures/busi_samples.png) | ![CVC-ClinicDB samples](experiments/figures/cvc_samples.png) |
| ![BUSI training curves](experiments/figures/busi_training_curves.png) | ![CVC-ClinicDB training curves](experiments/figures/cvc_training_curves.png) |

[Prediction plotting script](scripts/visualize_predictions.py) · [MATLAB figures and audits](matlab_figures/README.md)

</details>

## Reproduction guide

```bash
git clone --branch course-paper-ukan https://github.com/Simon-Tisa/AI_CourseWork.git
cd AI_CourseWork
```

A fresh clone includes [per-run metrics](experiments/results/), split lists, summary tables and the figures above. From the repository root, you can use MATLAB to check the tables and regenerate four figures without downloading images or training models. The [MATLAB guide](matlab_figures/README.md) lists optional inputs and explains skipped checks.

```powershell
matlab -batch "cd('matlab_figures'); run_all_figures; audit_all_data"
```

To train locally, install the Python dependencies in an activated environment from the repository root.

```bash
python -m pip install -r requirements.txt
python scripts/doctor_env.py
```

<details>
<summary>Environment, optional dependencies and Windows launcher</summary>

The PowerShell launcher checks for the original training environment at `C:\ProgramData\Anaconda\envs\torch\python.exe`, then falls back to `python` on PATH if that interpreter is missing. Run the scripts directly with `python` to select your active environment explicitly.

Run diagnostics:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\doctor_env.py
```

Install dependencies when required:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 -m pip install -r requirements.txt
```

Optional developer dependencies can be installed with:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 -m pip install -r requirements-optional.txt
```

`pytest` is only needed for automated tests. `matplotlib` improves figure rendering, but the project also includes lightweight fallbacks for basic visualization. `timm` and `medpy` are not required by this reimplemented training pipeline.

Main dependencies:

```text
torch
torchvision
opencv-python
albumentations
numpy
pandas
scikit-learn
PyYAML
Pillow
tensorboardX
```

</details>

### Data preparation

Raw datasets are not committed to this repository. Download the public datasets manually and place them under `data/raw`. Processing scripts create standardized datasets under `data/processed`.

Recommended download pages:

```text
BUSI: https://www.kaggle.com/datasets/aryashah2k/breast-ultrasound-images-dataset
CVC-ClinicDB: https://www.kaggle.com/datasets/balraj98/cvcclinicdb
```

After downloading and unzipping, organize the raw files as follows. The BUSI folder should contain `Dataset_BUSI_with_GT`, and the CVC folder should contain the `PNG/Original` and `PNG/Ground Truth` subfolders.

Expected local layout:

```text
data/raw/busi/Dataset_BUSI_with_GT/...
data/raw/cvc/PNG/Original
data/raw/cvc/PNG/Ground Truth
```

Prepare datasets, deterministic splits, and dataset reports:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\prepare_busi.py --raw-dir data\raw\busi --out-dir data\processed
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\prepare_cvc.py --raw-dir data\raw\cvc --out-dir data\processed
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\make_splits.py --dataset busi --seed 2981
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\make_splits.py --dataset cvc --seed 2981
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\dataset_report.py --dataset busi
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\dataset_report.py --dataset cvc
```

### Training and evaluation

The project uses deterministic split files under `data/splits`. Main experiments use seed `2981`, and supplemental BUSI stability checks use seed `6142`.

Run a one-batch smoke test before full training:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\train.py --config configs\busi_ukan.yaml --epochs 1 --limit-train-batches 1 --limit-val-batches 1 --output-dir experiments\smoke --run-name smoke_busi_ukan_seed2981 --overwrite
```

Training starts from scratch. If an experiment directory already contains `log.csv`, use `--overwrite` intentionally or choose another `--run-name`/`--output-dir`.

<details>
<summary>Run all four models, evaluate checkpoints and regenerate the figures</summary>

Run the main experiment matrix:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\train.py --config configs\busi_unet.yaml
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\train.py --config configs\busi_no_kan.yaml
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\train.py --config configs\busi_ukan.yaml
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\train.py --config configs\busi_attention_ukan.yaml
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\train.py --config configs\cvc_unet.yaml
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\train.py --config configs\cvc_no_kan.yaml
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\train.py --config configs\cvc_ukan.yaml
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\train.py --config configs\cvc_attention_ukan.yaml
```

Evaluate trained checkpoints:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\evaluate.py --name busi_unet_seed2981
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\evaluate.py --name busi_no_kan_seed2981
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\evaluate.py --name busi_ukan_seed2981
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\evaluate.py --name busi_attention_ukan_seed2981
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\evaluate.py --name cvc_unet_seed2981
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\evaluate.py --name cvc_no_kan_seed2981
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\evaluate.py --name cvc_ukan_seed2981
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\evaluate.py --name cvc_attention_ukan_seed2981
```

Aggregate results and generate prediction figures:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\plot_training_curves.py --names busi_unet_seed2981 busi_no_kan_seed2981 busi_ukan_seed2981 busi_attention_ukan_seed2981 --out experiments\figures\busi_training_curves.png
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\plot_training_curves.py --names cvc_unet_seed2981 cvc_no_kan_seed2981 cvc_ukan_seed2981 cvc_attention_ukan_seed2981 --out experiments\figures\cvc_training_curves.png
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\visualize_predictions.py --dataset busi --ukan-name busi_ukan_seed2981 --attention-name busi_attention_ukan_seed2981 --output-path experiments\figures\busi_prediction_comparison.png
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\visualize_predictions.py --dataset cvc --ukan-name cvc_ukan_seed2981 --attention-name cvc_attention_ukan_seed2981 --output-path experiments\figures\cvc_prediction_comparison.png
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 .\scripts\summarize_results.py
```

Expected outputs:

```text
experiments/results/<run_name>/metrics.csv       Evaluation metrics for one run.
experiments/results/<run_name>/predictions/      Saved binary prediction masks.
experiments/results/<run_name>/log.csv           Epoch-level training log.
experiments/results/<run_name>/model.pth         Best validation checkpoint.
experiments/tables/segmentation_results.csv      Aggregated metrics table.
experiments/tables/training_diagnostics.csv      Training-curve diagnostics.
experiments/figures/*.png                        Python-generated figures.
matlab_figures/output/*.png                      MATLAB-generated figures.
```

</details>

<details>
<summary>Project structure and module reference</summary>

### Project structure

```text
configs/         YAML experiment configuration files.
data/            Raw, processed, and split-list data folders.
scripts/         Data preparation, training, evaluation, and result commands.
src/             Reimplemented U-KAN, Attention-U-KAN, datasets, losses, and metrics.
tests/           Unit and smoke tests.
experiments/     Metrics, prediction masks, logs, checkpoints, and generated figures.
matlab_figures/  MATLAB scripts for data-driven result visualizations.
```

### Module overview

```text
src/ukan_course/datasets/segmentation_dataset.py
    Loads processed images and masks, applies Albumentations transforms, and returns tensors.

src/ukan_course/models/unet.py
    Implements the CNN baseline used for comparison.

src/ukan_course/models/kan.py
    Implements the KAN-style processing blocks used by U-KAN.

src/ukan_course/models/ukan.py
    Implements the reproduced U-KAN segmentation model and no-KAN ablation variant.

src/ukan_course/models/attention.py
    Implements lightweight channel-spatial attention.

src/ukan_course/models/attention_ukan.py
    Inserts attention modules into U-KAN skip-fusion locations.

src/ukan_course/losses.py
    Defines the BCE + Dice segmentation loss.

src/ukan_course/metrics.py
    Computes IoU, Dice, precision, recall, and specificity.

src/ukan_course/utils.py
    Provides seed control, configuration loading, and common helpers.
```

Key command scripts:

```text
prepare_busi.py / prepare_cvc.py    Convert raw public datasets into a unified layout.
make_splits.py                      Generate deterministic train/validation split files.
train.py                            Train one configured model and save logs/checkpoints.
evaluate.py                         Evaluate a saved checkpoint and export predictions.
summarize_results.py                Aggregate per-run metrics into one CSV table.
analyze_training_logs.py            Summarize convergence and best-epoch diagnostics.
plot_training_curves.py             Draw training curves from log.csv files.
visualize_predictions.py            Create qualitative prediction comparison figures.
```

</details>

### Tests

Run lightweight tests after installing optional dependencies:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\run_python.ps1 -m pytest tests
```

The tests cover dataset loading, model forward passes, metric calculations, and data-preparation utilities. The training script also supports a one-batch smoke test before long experiments.

## Sources

Our team reimplemented the segmentation pipeline from [U-KAN Makes Strong Backbone for Medical Image Segmentation and Generation](https://github.com/CUHK-AIM-Group/U-KAN). This repository contains our course experiments, including data preparation, training, evaluation and visualization code.

[BUSI dataset](https://www.kaggle.com/datasets/aryashah2k/breast-ultrasound-images-dataset) · [CVC-ClinicDB dataset](https://www.kaggle.com/datasets/balraj98/cvcclinicdb)
