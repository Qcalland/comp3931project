classdef AudioMapChart < matlab.graphics.chartcontainer.ChartContainer

    properties (Constant, Access = public)

        MINIMUM_POSITION = -25
        MAXIMUM_POSITION = 25
        LISTENER_DIRECTION_LENGTH = 3
        LABEL_OFFSET = 0.5

        EMITTER_COLOR = [1, .1, .1]
        LISTENER_COLOR = [.1, .1, 1]
        LISTENER_ARROW_COLOR = [.1, 1, .1]

    end

    properties

        AudioManager AudioManager = AudioManager.empty()

    end

    properties (Access = private, Transient, NonCopyable)

        ChartAxes matlab.graphics.axis.Axes

    end

    methods (Access = protected)

        function setup(chart)

            chartLayout = getLayout(chart);
            chart.ChartAxes = axes(chartLayout);

        end

        function update(chart)

            chart.drawAudioPositions();

        end

    end

    methods (Access = public)

        function refresh(chart)

            chart.drawAudioPositions();

        end

    end

    methods (Access = private)

        function drawAudioPositions(chart)

            axesHandle = chart.ChartAxes;
            audioManager = chart.AudioManager;

            cla(axesHandle);
            hold(axesHandle, "on");

            if ~isempty(audioManager)

                chart.drawAudioEmitters(axesHandle, audioManager.audioEmitters);
                chart.drawAudioListener(axesHandle, audioManager.audioListener);

            end

            xlabel(axesHandle, "X Position (meters)");
            ylabel(axesHandle, "Y Position (meters)");
            axis(axesHandle, "equal");
            xlim(axesHandle, [chart.MINIMUM_POSITION, chart.MAXIMUM_POSITION]);
            ylim(axesHandle, [chart.MINIMUM_POSITION, chart.MAXIMUM_POSITION]);
            box(axesHandle, "on");
            grid(axesHandle, "on");
            axesHandle.XMinorGrid = "on";
            axesHandle.YMinorGrid = "on";
            axesHandle.Layer = "top";
            legend(axesHandle, "show", "Location", "northeast");
            hold(axesHandle, "off");

        end

        function drawAudioEmitters(chart, axesHandle, audioEmitters)

            emitterCount = numel(audioEmitters);
            emitterXPositions = zeros(1, emitterCount);
            emitterYPositions = zeros(1, emitterCount);

            for emitterIndex = 1:emitterCount

                emitterXPositions(emitterIndex) = ...
                    audioEmitters(emitterIndex).positionX;
                emitterYPositions(emitterIndex) = ...
                    audioEmitters(emitterIndex).positionY;

            end

            if emitterCount > 0

                scatter( ...
                    axesHandle, ...
                    emitterXPositions, ...
                    emitterYPositions, ...
                    "filled", ...
                    "MarkerFaceColor", chart.EMITTER_COLOR, ...
                    "DisplayName", "Audio Emitters");

                for emitterIndex = 1:emitterCount

                    emitterLabel = sprintf("Audio Emitter %d", emitterIndex);

                    if ~ismissing(audioEmitters(emitterIndex).fileName) ...
                            && strlength(audioEmitters(emitterIndex).fileName) > 0

                        emitterLabel = sprintf( ...
                            "%s", ...
                            audioEmitters(emitterIndex).fileName);

                    end

                    text( ...
                        axesHandle, ...
                        emitterXPositions(emitterIndex) + chart.LABEL_OFFSET, ...
                        emitterYPositions(emitterIndex) + chart.LABEL_OFFSET, ...
                        emitterLabel, ...
                        "Color", chart.EMITTER_COLOR);

                end

            end

        end

        function drawAudioListener(chart, axesHandle, audioListener)

            listenerXPosition = audioListener.centerPositionX;
            listenerYPosition = audioListener.centerPositionY;
            listenerRotation = audioListener.headRotationRad;
            directionX = chart.LISTENER_DIRECTION_LENGTH * cos(listenerRotation);
            directionY = chart.LISTENER_DIRECTION_LENGTH * sin(listenerRotation);

            scatter( ...
                axesHandle, ...
                listenerXPosition, ...
                listenerYPosition, ...
                "filled", ...
                "MarkerFaceColor", chart.LISTENER_COLOR, ...
                "DisplayName", "Audio Listener");
            quiver( ...
                axesHandle, ...
                listenerXPosition, ...
                listenerYPosition, ...
                directionX, ...
                directionY, ...
                0, ...
                "Color", chart.LISTENER_ARROW_COLOR, ...
                "LineWidth", 2, ...
                "MaxHeadSize", 0.75, ...
                "DisplayName", "Facing Direction");

        end

    end
end