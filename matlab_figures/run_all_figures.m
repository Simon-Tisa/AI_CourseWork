function run_all_figures()
%RUN_ALL_FIGURES Generate figures supported by this checkout.
% Empty dependency lists mean the figure needs only the committed results.
% Missing local inputs are optional. Malformed inputs and plot errors fail.

paths = project_paths();
datasets = ["busi", "cvc"];
masks = fullfile(paths.data, datasets, 'masks', '0');
images = fullfile(paths.data, datasets, 'images');
variants = ["unet", "no_kan", "ukan", "attention_ukan"];
busi = fullfile(paths.results, "busi_" + variants + "_seed2981");
cvc = fullfile(paths.results, "cvc_" + variants + "_seed2981");
busiPred = fullfile(busi, 'predictions');
cvcPred = fullfile(cvc, 'predictions');
tables = fullfile(paths.tables, ["busi_seed_stability.csv", "cvc_continued_training.csv"]);
captures = fullfile(paths.output, 'captures', ["busi.png", "cvc.png", "evaluation.png"]);
none = strings(1, 0);

% Function, optional local files, optional local directories.
jobs = {
    @fig01_dataset_samples,          none,                      [masks images]
    @fig02_mask_ratio_distribution,  none,                      masks
    @fig03_main_results,             none,                      none
    @fig04_busi_training_curves,     fullfile(busi, 'log.csv'), none
    @fig05_cvc_training_curves,      fullfile(cvc, 'log.csv'),  none
    @fig06_busi_prediction_comparison, none, [masks(1) images(1) busiPred(3:4)]
    @fig07_cvc_prediction_comparison,  none, [masks(2) images(2) cvcPred(3:4)]
    @fig08_error_cases,              none, [masks images busiPred(3) cvcPred(3)]
    @fig09_supplemental_experiments, tables,                    none
    @fig10_efficiency_tradeoff,      none,                      none
    @fig11_metric_heatmap,           none,                      none
    @fig12_failure_distribution_size, none, [masks busiPred cvcPred]
    @fig13_error_composition,        none, [masks busiPred(3:4) cvcPred(3:4)]
    @fig14_runtime_evidence,         none,                      none
    @fig15_runtime_screenshots,      captures,                  none
};

failures = strings(0, 1);
for index = 1:size(jobs, 1)
    plotJob = jobs{index, 1};
    name = func2str(plotJob);
    files = jobs{index, 2};
    folders = jobs{index, 3};
    missing = strings(1, 0);
    if ~isempty(files)
        missing = files(~isfile(files));
    end
    if ~isempty(folders)
        missing = [missing folders(~isfolder(folders))]; %#ok<AGROW>
    end
    if ~isempty(missing)
        fprintf('SKIPPED %s (missing %s)\n', name, strjoin(missing, ', '));
        continue
    end
    try
        plotJob();
    catch exception
        failures(end + 1, 1) = string(name) + ": " + string(exception.message); %#ok<AGROW>
        fprintf(2, 'FAILED %s: %s\n', name, exception.message);
    end
end
if ~isempty(failures)
    error('MATLABFigures:GenerationFailed', ...
        'One or more figures failed:\n%s', strjoin(failures, newline));
end
fprintf('Finished generating available figures.\n');
end
