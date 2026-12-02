function standardize_colorbars(inputDir, outDir)
% Copy the two clips that were already rendered with the unified time bar
% into the final output directory. All bars are produced by renderTrace in
% export_paper_timing, so no further re-layout is needed here.
arguments
    inputDir (1,1) string
    outDir (1,1) string
end
names = [
    "Fig4c_trefoil.mp4"
    "Fig5a_forward.mp4"
];
inputs = fullfile(inputDir, names);
outputs = fullfile(outDir, names);
if any(~isfile(inputs))
    error("The input directory must contain both exported videos.");
end
if any(isfile(outputs))
    error("Use a new output directory to avoid overwriting videos.");
end
if ~isfolder(outDir)
    mkdir(outDir);
end
for k = 1:numel(names)
    copyfile(inputs(k), outputs(k));
end
end
