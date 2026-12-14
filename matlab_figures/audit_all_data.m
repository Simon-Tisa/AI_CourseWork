function audit_all_data()
%AUDIT_ALL_DATA Check public CSVs and splits, plus any local experiment outputs.

paths = project_paths();
summary = readtable(fullfile(paths.tables, 'segmentation_results.csv'), ...
    'TextType', 'string');
metricNames = ["iou", "dice", "precision", "recall", "specificity"];

assert(height(summary) > 0 && numel(unique(summary.name)) == height(summary), ...
    'Expected a nonempty summary with one row per run.');
messages = strings(0, 1);
recomputed = nan(height(summary), numel(metricNames));
pixelStats = nan(height(summary), 4);
predictionCounts = nan(height(summary), 1);
splitCounts = zeros(height(summary), 1);
perRunMaxDiff = nan(height(summary), 1);
metricsCsvMaxDiff = zeros(height(summary), 1);

for runIndex = 1:height(summary)
    runName = summary.name(runIndex);
    dataset = lower(summary.dataset(runIndex));
    seed = summary.seed(runIndex);
    splitPath = fullfile(paths.splits, dataset + "_seed" + seed + "_val.txt");
    ids = read_id_list(splitPath);
    assert(~isempty(ids) && numel(unique(ids)) == numel(ids), ...
        'Expected distinct validation IDs in %s.', splitPath);
    splitCounts(runIndex) = numel(ids);

    % Always verify committed results, even without masks or model weights.
    runMetrics = readtable(fullfile(paths.results, runName, 'metrics.csv'), ...
        'TextType', 'string');
    assert(height(runMetrics) == 1 && runMetrics.name == runName && ...
        runMetrics.dataset == dataset && runMetrics.seed == seed, ...
        'Run identity mismatch for %s.', runName);
    summaryValues = summary{runIndex, metricNames};
    runValues = runMetrics{1, metricNames};
    assert(all(isfinite([summaryValues runValues])), ...
        'Non-finite metrics for %s.', runName);
    metricsCsvMaxDiff(runIndex) = max(abs(summaryValues - runValues));
    assert(metricsCsvMaxDiff(runIndex) < 1e-12, ...
        'Summary and metrics.csv disagree for %s.', runName);

    if ~isfolder(fullfile(paths.data, dataset, 'masks', '0')) || ...
            ~isfolder(fullfile(paths.results, runName, 'predictions'))
        messages(end + 1, 1) = "SKIPPED pixel audit for " + runName + ...
            " (local masks or predictions unavailable)"; %#ok<AGROW>
        continue
    end

    tp = 0;
    fp = 0;
    fn = 0;
    tn = 0;
    foundPredictions = 0;

    for sampleIndex = 1:numel(ids)
        sampleId = ids(sampleIndex);
        [~, maskPath, predictionPath] = sample_paths(dataset, sampleId, runName);
        assert(isfile(maskPath), 'Missing mask: %s', maskPath);
        assert(isfile(predictionPath), 'Missing prediction: %s', predictionPath);

        groundTruth = read_binary_mask(maskPath, [256, 256]);
        prediction = read_binary_mask(predictionPath, [256, 256]);
        foundPredictions = foundPredictions + 1;

        tp = tp + nnz(groundTruth & prediction);
        fp = fp + nnz(~groundTruth & prediction);
        fn = fn + nnz(groundTruth & ~prediction);
        tn = tn + nnz(~groundTruth & ~prediction);
    end

    predictionCounts(runIndex) = foundPredictions;
    pixelStats(runIndex, :) = [tp, fp, fn, tn];
    values = [
        safe_divide(tp, tp + fp + fn)
        safe_divide(2 * tp, 2 * tp + fp + fn)
        safe_divide(tp, tp + fp)
        safe_divide(tp, tp + fn)
        safe_divide(tn, tn + fp)
    ]';
    recomputed(runIndex, :) = values;
    perRunMaxDiff(runIndex) = max(abs(values - summaryValues));
    assert(predictionCounts(runIndex) == splitCounts(runIndex), ...
        'Prediction count mismatch for %s.', runName);
    assert(perRunMaxDiff(runIndex) < 5e-6, ...
        'Pixel metrics exceed the resize tolerance for %s.', runName);
end

audit = table( ...
    summary.name, summary.dataset, summary.seed, ...
    splitCounts, predictionCounts, ...
    pixelStats(:, 1), pixelStats(:, 2), pixelStats(:, 3), pixelStats(:, 4), ...
    recomputed(:, 1), recomputed(:, 2), recomputed(:, 3), ...
    recomputed(:, 4), recomputed(:, 5), ...
    perRunMaxDiff, metricsCsvMaxDiff, ...
    'VariableNames', { ...
    'name', 'dataset', 'seed', 'split_count', 'prediction_count', ...
    'tp', 'fp', 'fn', 'tn', ...
    'recomputed_iou', 'recomputed_dice', 'recomputed_precision', ...
    'recomputed_recall', 'recomputed_specificity', ...
    'max_abs_diff_vs_summary', 'max_abs_diff_summary_vs_metrics_csv'});

writetable(audit, fullfile(paths.output, 'data_integrity_audit.csv'));

for dataset = ["busi", "cvc"]
    if isfolder(fullfile(paths.data, dataset, 'masks', '0'))
        audit_mask_statistics(paths, dataset);
    else
        messages(end + 1, 1) = "SKIPPED mask statistics for " + dataset + ...
            " (local masks unavailable)"; %#ok<AGROW>
    end
end

if isfile(fullfile(paths.tables, 'busi_seed_stability.csv'))
    audit_busi_table(paths, summary);
else
    messages(end + 1, 1) = "SKIPPED busi_seed_stability.csv (optional)";
end
if isfile(fullfile(paths.tables, 'cvc_continued_training.csv'))
    audit_cvc_table(paths, summary);
else
    messages(end + 1, 1) = "SKIPPED cvc_continued_training.csv (optional)";
end

for runIndex = 1:height(summary)
    runName = summary.name(runIndex);
    logPath = fullfile(paths.results, runName, 'log.csv');
    if isfile(logPath)
        audit_training_log(logPath, runName);
    else
        messages(end + 1, 1) = "SKIPPED training log for " + runName + ...
            " (local log unavailable)"; %#ok<AGROW>
    end
end

reportPath = fullfile(paths.output, 'data_integrity_audit.txt');
fileId = fopen(reportPath, 'w', 'n', 'UTF-8');
assert(fileId >= 0, 'Cannot write %s.', reportPath);
cleanup = onCleanup(@() fclose(fileId));
for out = [1 fileId]
    fprintf(out, 'PASS: %d per-run metrics files and validation lists.\n', height(summary));
    fprintf(out, 'Pixel audits completed: %d/%d runs, %d predictions.\n', ...
        nnz(isfinite(predictionCounts)), height(summary), sum(predictionCounts, 'omitnan'));
    fprintf(out, 'Optional checks skipped: %d.\n', numel(messages));
    for index = 1:numel(messages)
        fprintf(out, '%s\n', messages(index));
    end
end
end

function value = safe_divide(numerator, denominator)
if denominator == 0
    value = 1;
else
    value = numerator / denominator;
end
end

function audit_mask_statistics(paths, dataset)
expected = struct( ...
    'busi', [780, 0.0782656678353302], ...
    'cvc', [612, 0.09300126662354757]);
files = dir(fullfile(paths.data, dataset, 'masks', '0', '*.png'));
ratios = zeros(numel(files), 1);
for index = 1:numel(files)
    mask = read_binary_mask(fullfile(files(index).folder, files(index).name));
    ratios(index) = mean(mask(:));
end
target = expected.(dataset);
assert(numel(files) == target(1), 'Unexpected %s mask count.', dataset);
assert(abs(mean(ratios) - target(2)) < 1e-14, ...
    'Unexpected %s mean mask ratio.', dataset);
end

function audit_busi_table(paths, summary)
seedTable = readtable(fullfile(paths.tables, 'busi_seed_stability.csv'), ...
    'TextType', 'string');
assert(height(seedTable) == 2, 'Expected two BUSI variants.');
variants = ["U-KAN(no-KAN)", "U-KAN"];
runPairs = {
    ["busi_no_kan_seed2981", "busi_no_kan_seed6142"]
    ["busi_ukan_seed2981", "busi_ukan_seed6142"]
};

for index = 1:2
    assert(seedTable.variant(index) == variants(index));
    [found, rows] = ismember(runPairs{index}, summary.name);
    assert(all(found), 'Missing BUSI seed pair.');
    iou = summary.iou(rows);
    dice = summary.dice(rows);
    assert(abs(seedTable.seed2981_iou(index) - round(iou(1), 4)) < 1e-12);
    assert(abs(seedTable.seed2981_dice(index) - round(dice(1), 4)) < 1e-12);
    assert(abs(seedTable.seed6142_iou(index) - round(iou(2), 4)) < 1e-12);
    assert(abs(seedTable.seed6142_dice(index) - round(dice(2), 4)) < 1e-12);
    assert(abs(seedTable.mean_iou(index) - round(mean(iou), 4)) < 1e-12);
    assert(abs(seedTable.mean_dice(index) - round(mean(dice), 4)) < 1e-12);
end
end

function audit_cvc_table(paths, summary)
continueTable = readtable(fullfile(paths.tables, 'cvc_continued_training.csv'), ...
    'TextType', 'string');
assert(isequal(continueTable.name, ["cvc_ukan_seed2981"; "cvc_ukan_seed2981_ft50"]), ...
    'Expected the CVC baseline followed by the continued run.');
for index = 1:height(continueTable)
    row = summary.name == continueTable.name(index);
    assert(nnz(row) == 1);
    assert(abs(round(summary.iou(row), 4) - continueTable.iou(index)) < 1e-12);
    assert(abs(round(summary.dice(row), 4) - continueTable.dice(index)) < 1e-12);
end
end

function audit_training_log(logPath, runName)
logTable = readtable(logPath);
expectedRows = 100;
if contains(runName, "_ft50")
    expectedRows = 50;
end
assert(height(logTable) == expectedRows, ...
    'Unexpected epoch count for %s.', runName);
assert(all(logTable.epoch' == 0:(expectedRows - 1)), ...
    'Epoch sequence is not continuous for %s.', runName);
assert(all(isfinite(logTable.loss)) && all(isfinite(logTable.val_iou)), ...
    'Non-finite training values found for %s.', runName);
end
