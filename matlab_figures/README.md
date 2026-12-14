# MATLAB figures and data checks

Run the following command from the repository root. The plotting scripts use MATLAB functions such as `clim`, `tiledlayout` and `exportgraphics`. You can also run `audit_all_data` on its own from this directory.

```bash
matlab -batch "cd('matlab_figures'); run_all_figures; audit_all_data"
```

## What a fresh clone supports

The [results table](../experiments/tables/segmentation_results.csv) supplies figures 03, 10, 11 and 14. These cover model comparisons, inference cost, a metric heatmap and the original workflow. Figure 14 describes the original hardware and training setup. It does not measure your machine.

The audit checks validation IDs and compares five segmentation metrics for each run with its own `metrics.csv`. These checks establish agreement between the archived tables. Testing the underlying predictions requires local masks and predictions. See the [BUSI discrepancy](../README.md#validation-results) for the difference between logged and re-evaluated IoU.

The batch reports `SKIPPED` for missing optional inputs. Missing required tables, malformed inputs, incomplete predictions during a pixel audit and errors in a selected plot still fail. Outputs go to the Git-ignored `matlab_figures/output/` directory. See `data_integrity_audit.txt` for coverage and `data_integrity_audit.csv` for per-run results. Unavailable pixel measurements are left missing.

## Optional local inputs

| Figures | Inputs relative to the repository root |
| :--- | :--- |
| 01, 02 | Processed masks in `data/processed/<dataset>/masks/0/`, plus `images/` under each dataset for 01 |
| 04, 05 | `experiments/results/<run>/log.csv` for all four main runs of the corresponding dataset |
| 06–08, 12, 13 | Processed masks and `experiments/results/<run>/predictions/*.png` for the relevant models, plus processed images for 06–08 |
| 09 | `experiments/tables/busi_seed_stability.csv` and `experiments/tables/cvc_continued_training.csv` |
| 15 | Local screenshots named `busi.png`, `cvc.png` and `evaluation.png` under `matlab_figures/output/captures/` |

The [training guide](../README.md#reproduction-guide) explains how to generate masks, logs and predictions. The audit checks each optional table, dataset and run independently. Once a run's prediction and mask directories exist, every validation image must have a matching mask and prediction.

## Scripts

- `fig01_dataset_samples.m`: BUSI/CVC image and mask examples.
- `fig02_mask_ratio_distribution.m`: foreground mask-ratio distribution.
- `fig03_main_results.m`: main IoU/Dice comparison.
- `fig04_busi_training_curves.m`: BUSI training curves.
- `fig05_cvc_training_curves.m`: CVC training curves.
- `fig06_busi_prediction_comparison.m`: BUSI prediction comparison.
- `fig07_cvc_prediction_comparison.m`: CVC prediction comparison.
- `fig08_error_cases.m`: representative U-KAN error cases.
- `fig09_supplemental_experiments.m`: seed-stability and continued-training checks.
- `fig10_efficiency_tradeoff.m`: accuracy, inference time, and parameter tradeoff.
- `fig11_metric_heatmap.m`: metric heatmap.
- `fig12_failure_distribution_size.m`: per-image Dice distribution and lesion-size grouping.
- `fig13_error_composition.m`: false-positive and false-negative error composition.
- `fig14_runtime_evidence.m`: original workflow and selected metrics.
- `fig15_runtime_screenshots.m`: optional training and evaluation captures.
- `audit_all_data.m`: checks archived results and available local evidence.
- `run_all_figures.m`: selects figures based on available inputs.
