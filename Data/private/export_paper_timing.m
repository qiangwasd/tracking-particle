function export_paper_timing(inputDir, outDir)
%EXPORT_PAPER_TIMING Make two MP4 copies for comparison with Figures 4 and 5.
%
%   Target times are presentation durations taken from the figures.
%   VideoReader.FrameRate describes the input file, not the CCD clock.
arguments
    inputDir (1,1) string
    outDir (1,1) string
end

sources = [
    fullfile(inputDir, "V3.mp4")
    fullfile(inputDir, "V4.mp4")
];
names = [
    "Fig4c_trefoil.mp4"
    "Fig5a_forward.mp4"
];

if any(~isfile(sources))
    error("Missing source files:%s%s", newline, strjoin(sources(~isfile(sources)), newline));
end
destinations = fullfile(outDir, names);
if any(isfile(destinations))
    error("Output directory already contains one of the target MP4 files. Use a new directory.");
end
if ~isfolder(outDir)
    mkdir(outDir);
end

% Both clips go through renderTrace so that the layout, the trajectory
% overlay and the display-time colorbar are produced identically.
% The trefoil sequence uses the even source frames, as in the old script.
% Frame selections are unchanged.
renderTrace(sources(1), destinations(1), 2:2:400, 6.07, 128, 1, 10, 18);
renderTrace(sources(2), destinations(2), 1:52, 4.30, 165, 6, 5, 14);
end

function renderTrace(input, output, frameIndices, targetSeconds, threshold, count, minArea, markerArea)
%RENDERTRACE Overlay the accumulated trajectory and a time colorbar.
%   targetSeconds defines the physical time span shown on the colorbar and
%   used to colour the trajectory.
reader = VideoReader(input);
maxFrame = frameIndices(end);
allFrames = cell(1, maxFrame);
for k = 1:maxFrame
    if ~hasFrame(reader)
        error("%s ended before input frame %d.", input, k);
    end
    allFrames{k} = readFrame(reader);
end
frameH = size(allFrames{1}, 1);
frameW = size(allFrames{1}, 2);

frameCount = numel(frameIndices);
outputRate = frameCount / targetSeconds;
writer = VideoWriter(output, "MPEG-4");
writer.FrameRate = outputRate;
writer.Quality = 98;

fig = figure("Visible", "off", "Units", "pixels", "Position", [80 80 540 400], ...
    "MenuBar", "none", "ToolBar", "none", "Color", "w", "Resize", "off");
figCleanup = onCleanup(@() close(fig));
ax = axes(fig);
picture = image(ax, zeros(frameH, frameW, 3, "uint8"));
axis(ax, "ij", "image", "off");
hold(ax, "on");
spots = scatter(ax, NaN, NaN, markerArea, 0, "filled", "MarkerEdgeColor", "none");
xlim(ax, [0.5, frameW+0.5]);
ylim(ax, [0.5, frameH+0.5]);
colormap(ax, hot(256));
clim(ax, [0 targetSeconds]);
bar = colorbar(ax);
bar.Units = "pixels";
bar.Position = [400 30 17 340];
bar.Ticks = linspace(0, targetSeconds, 5);
bar.TickLabels = compose("%.2f", bar.Ticks);
bar.FontName = "Arial";
bar.FontSize = 11;
bar.Label.String = "Display time (s)";
bar.Label.FontSize = 12;
ax.Units = "pixels";
ax.Position = [17 21 frameW frameH];

% Process all input frames in sequence, including odd frames of the single
% trefoil, to build the same dense trajectory even when fewer frames are
% written. The palette uses the retimed presentation clock.
history = nan(maxFrame * count, 3);
written = 0;
open(writer);
writerCleanup = onCleanup(@() close(writer));
for k = 1:maxFrame
    frame = allFrames{k};
    gray = im2gray(frame);
    components = bwconncomp(gray >= threshold);
    props = regionprops(components, "Area", "Centroid");
    keep = [props.Area] >= minArea & [props.Area] <= 400;
    if nnz(keep) ~= count
        error("Found %d of %d expected spots at frame %d in %s.", nnz(keep), count, k, input);
    end
    ix = (k-1)*count + (1:count);
    history(ix, 1:2) = vertcat(props(keep).Centroid);
    history(ix, 3) = (k-1)*targetSeconds / maxFrame;

    if k == frameIndices(written+1)
        written = written + 1;
        picture.CData = frame;
        points = history(1:ix(end), :);
        spots.XData = points(:,1);
        spots.YData = points(:,2);
        spots.CData = points(:,3);
        % Keep the captured positions readable above the accumulated past.
        [h, w, ~] = size(frame);
        assert(h == reader.Height && w == reader.Width);
        pixels = getframe(fig).cdata;
        pixels = pixels(1:end-mod(size(pixels,1),2), 1:end-mod(size(pixels,2),2), :);
        writeVideo(writer, pixels);
    end
end
clear writerCleanup figCleanup
fprintf("%s: %d frames at %.8f fps, colorbar 0-%.4f s, playback %.4f s\n", ...
    output, written, outputRate, targetSeconds, written/outputRate);
end