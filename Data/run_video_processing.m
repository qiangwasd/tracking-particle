function outputDir = run_video_processing()
%RUN_VIDEO_PROCESSING Export the two videos with the final time-bar style.
%   Run this function from the MATLAB Editor or the Command Window.
%   Paths are relative to this file, so the package can be moved as a unit.

packageDir = string(fileparts(mfilename("fullpath")));
inputDir = fullfile(packageDir, "input_videos");
outputRoot = fullfile(packageDir, "output_videos");
if ~isfolder(outputRoot)
    mkdir(outputRoot);
end

workDir = string(tempname(outputRoot));
mkdir(workDir);
cleanup = onCleanup(@() rmdir(workDir, "s"));
intermediateDir = fullfile(workDir, "timing");
finishedDir = fullfile(workDir, "finished");

export_paper_timing(inputDir, intermediateDir);
standardize_colorbars(intermediateDir, finishedDir);

runTime = string(datetime("now", "Format", "yyyyMMdd_HHmmss_SSS"));
[~, runId] = fileparts(workDir);
runId = extractAfter(runId, strlength(runId) - 8);
outputDir = fullfile(outputRoot, "run_" + runTime + "_" + runId);
[ok, message] = movefile(finishedDir, outputDir);
if ~ok
    error("Could not save videos in %s: %s", outputDir, message);
end
fprintf("Saved two videos in %s\n", outputDir);
end