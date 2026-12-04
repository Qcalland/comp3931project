classdef projectMain < matlab.apps.AppBase

    % Properties that correspond to app components
    properties (Access = public)

        audioManager (1, 1) AudioManager = AudioManager()

        UIFigure                    matlab.ui.Figure
        HeadRotationPanel           matlab.ui.container.Panel
        SimulationPanel             matlab.ui.container.Panel
        PlayButton                  matlab.ui.control.Button
        SimulateButton              matlab.ui.control.Button
        ExportButton                matlab.ui.control.Button
        OutputFileNameEditField     matlab.ui.control.EditField
        OutputFileNameLabel         matlab.ui.control.Label
        BrowseButton                matlab.ui.control.Button
        OutputFolderEditField       matlab.ui.control.EditField
        OutputFolderLabel           matlab.ui.control.Label
        PreviewFrameSlider          matlab.ui.control.Slider
        PreviewFrameLabel           matlab.ui.control.Label
        HeadRotationEditField       matlab.ui.control.NumericEditField
        HeadRotationEditFieldLabel  matlab.ui.control.Label
        RotationModeButtonGroup     matlab.ui.container.ButtonGroup
        FixedRotationRadioButton    matlab.ui.control.RadioButton
        FixedRateRadioButton        matlab.ui.control.RadioButton
        SinusoidalRadioButton       matlab.ui.control.RadioButton
        RotationRateEditField       matlab.ui.control.NumericEditField
        RotationRateEditFieldLabel  matlab.ui.control.Label
        FixedRateStartingRotationEditField matlab.ui.control.NumericEditField
        FixedRateStartingRotationEditFieldLabel matlab.ui.control.Label
        SinusoidalAmplitudeEditField matlab.ui.control.NumericEditField
        SinusoidalAmplitudeEditFieldLabel matlab.ui.control.Label
        SinusoidalOffsetEditField   matlab.ui.control.NumericEditField
        SinusoidalOffsetEditFieldLabel matlab.ui.control.Label
        SinusoidalPhaseShiftEditField matlab.ui.control.NumericEditField
        SinusoidalPhaseShiftEditFieldLabel matlab.ui.control.Label
        SinusoidalPeriodEditField   matlab.ui.control.NumericEditField
        SinusoidalPeriodEditFieldLabel matlab.ui.control.Label
        AttenuationRateEditField       matlab.ui.control.NumericEditField
        AttenuationRateEditFieldLabel  matlab.ui.control.Label
        SpeedofSoundEditField       matlab.ui.control.NumericEditField
        SpeedofSoundEditFieldLabel  matlab.ui.control.Label
        AddEmitterButton            matlab.ui.control.Button
        AudioEmittersPanel          matlab.ui.container.Panel
        GridLayout                  matlab.ui.container.GridLayout
        EmitterGrid                 matlab.ui.container.GridLayout
        PositionsPanel              matlab.ui.container.Panel
        PositionsGrid               matlab.ui.container.GridLayout
        PositionsChart             AudioMapChart
    end

    properties (Access = private)

        isOutputSimulated (1, 1) logical = false

    end

    % Callbacks that handle component events
    methods (Access = private)

        % Button pushed function: SimulateButton
        function SimulateButtonPushed(app, ~)
            app.PlayButton.Enable = "off";
            app.ExportButton.Enable = "off";
            app.isOutputSimulated = false;
            app.updatePreviewFrame(0);
            app.audioManager.calculateAudioSignals();
            app.configurePreviewFrameSlider();
            app.PlayButton.Enable = "on";
            app.ExportButton.Enable = "on";
            app.isOutputSimulated = true;
        end

        % Value changed function: PreviewFrameSlider
        function PreviewFrameSliderValueChanged(app, ~)

            frameTimes = app.PreviewFrameSlider.MajorTicks;
            [~, frameIndex] = min(abs( ...
                frameTimes - app.PreviewFrameSlider.Value));
            app.PreviewFrameSlider.Value = frameTimes(frameIndex);
            app.updatePreviewFrame(frameTimes(frameIndex));

        end

        % Button pushed function: PlayButton
        function PlayButtonPushed(app, ~)
            if strcmp(app.PlayButton.Enable, "off")

                return;

            end

            app.audioManager.playSound();
        end

        % Button pushed function: BrowseButton
        function BrowseButtonPushed(app, ~)

            startFolder = app.OutputFolderEditField.Value;

            if ~isfolder(startFolder)

                startFolder = pwd;

            end

            selectedFolder = uigetdir(startFolder, "Select Output Folder");

            if isequal(selectedFolder, 0)

                return;

            end

            app.OutputFolderEditField.Value = selectedFolder;

        end

        % Button pushed function: ExportButton
        function ExportButtonPushed(app, ~)

            outputFolder = strtrim(string(app.OutputFolderEditField.Value));
            enteredFileName = strtrim(string( ...
                app.OutputFileNameEditField.Value));

            if ~app.isOutputSimulated

                uialert( ...
                    app.UIFigure, ...
                    "Simulate the output before exporting it.", ...
                    "Output Not Simulated");
                return;

            end

            if strlength(outputFolder) == 0 || ~isfolder(outputFolder)

                uialert( ...
                    app.UIFigure, ...
                    "Select a valid output folder.", ...
                    "Invalid Output Folder");
                return;

            end

            if strlength(enteredFileName) == 0

                uialert( ...
                    app.UIFigure, ...
                    "Enter a file name.", ...
                    "Invalid File Name");
                return;

            end

            [fileFolder, fileName, ~] = fileparts(enteredFileName);

            if strlength(fileFolder) > 0 || strlength(fileName) == 0

                uialert( ...
                    app.UIFigure, ...
                    "Enter a file name without a folder path.", ...
                    "Invalid File Name");
                return;

            end

            outputFilePath = fullfile(outputFolder, fileName + ".mp3");

            if isfile(outputFilePath)

                overwriteChoice = uiconfirm( ...
                    app.UIFigure, ...
                    "The selected file already exists. Overwrite it?", ...
                    "Overwrite File", ...
                    "Options", ["Overwrite", "Cancel"], ...
                    "DefaultOption", 2, ...
                    "CancelOption", 2);

                if overwriteChoice ~= "Overwrite"

                    return;

                end

            end

            try

                audiowrite( ...
                    outputFilePath, ...
                    app.audioManager.audioOutput, ...
                    app.audioManager.fs);
                uialert( ...
                    app.UIFigure, ...
                    "The MP3 file was exported successfully.", ...
                    "Export Complete", ...
                    "Icon", "success");

            catch exportError

                uialert( ...
                    app.UIFigure, ...
                    exportError.message, ...
                    "Export Failed", ...
                    "Icon", "error");

            end

        end

        % Selection changed function: RotationModeButtonGroup
        function RotationModeButtonGroupSelectionChanged(app, event)

            selectedButton = event.NewValue;

            if selectedButton == app.FixedRotationRadioButton

                app.audioManager.audioListener.rotationMode = "fixed";

            elseif selectedButton == app.FixedRateRadioButton

                app.audioManager.audioListener.rotationMode = "fixedRate";

            else

                app.audioManager.audioListener.rotationMode = "sinusoidal";

            end

            app.updateRotationFieldEnable();
            app.applyListenerRotationAtStart();

        end

        % Value changed function: HeadRotationEditField
        function HeadRotationEditFieldValueChanged(app, ~)
            app.audioManager.audioListener.fixedRotationRad = ...
                deg2rad(app.HeadRotationEditField.Value);
            app.applyListenerRotationAtStart();
        end

        % Value changed function: RotationRateEditField
        function RotationRateEditFieldValueChanged(app, ~)
            app.audioManager.audioListener.rotationRateRadPerSec = ...
                deg2rad(app.RotationRateEditField.Value);
            app.applyListenerRotationAtStart();
        end

        % Value changed function: FixedRateStartingRotationEditField
        function FixedRateStartingRotationEditFieldValueChanged(app, ~)
            app.audioManager.audioListener.fixedRateStartingRotationRad = ...
                deg2rad(app.FixedRateStartingRotationEditField.Value);
            app.applyListenerRotationAtStart();
        end

        % Value changed function: SinusoidalAmplitudeEditField
        function SinusoidalAmplitudeEditFieldValueChanged(app, ~)
            app.audioManager.audioListener.sinusoidalAmplitudeRad = ...
                deg2rad(app.SinusoidalAmplitudeEditField.Value);
            app.applyListenerRotationAtStart();
        end

        % Value changed function: SinusoidalOffsetEditField
        function SinusoidalOffsetEditFieldValueChanged(app, ~)
            app.audioManager.audioListener.sinusoidalOffsetRad = ...
                deg2rad(app.SinusoidalOffsetEditField.Value);
            app.applyListenerRotationAtStart();
        end

        % Value changed function: SinusoidalPhaseShiftEditField
        function SinusoidalPhaseShiftEditFieldValueChanged(app, ~)
            app.audioManager.audioListener.sinusoidalPhaseShiftRad = ...
                deg2rad(app.SinusoidalPhaseShiftEditField.Value);
            app.applyListenerRotationAtStart();
        end

        % Value changed function: SinusoidalPeriodEditField
        function SinusoidalPeriodEditFieldValueChanged(app, ~)
            app.audioManager.audioListener.sinusoidalPeriodSeconds = ...
                app.SinusoidalPeriodEditField.Value;
            app.applyListenerRotationAtStart();
        end

        function applyListenerRotationAtStart(app)

            app.audioManager.audioListener.headRotationRad = ...
                app.audioManager.audioListener.rotationAtTime(0);
            app.audioManager.audioListener.updateEarPositions();
            app.AudioConfigurationChanged();

        end

        function configurePreviewFrameSlider(app)

            frameCount = 20;
            lastFrameTime = ...
                (size(app.audioManager.audioOutput, 1) - 1) / app.audioManager.fs;
            frameTimes = linspace(0, lastFrameTime, frameCount);
            frameLabels = repmat({''}, 1, frameCount);
            frameLabels{1} = '0s';
            frameLabels{frameCount} = sprintf('%.2fs', lastFrameTime);
            app.PreviewFrameSlider.Limits = [0 lastFrameTime];
            app.PreviewFrameSlider.MajorTicks = frameTimes;
            app.PreviewFrameSlider.MajorTickLabels = frameLabels;
            app.PreviewFrameSlider.MinorTicks = [];
            app.PreviewFrameSlider.Value = 0;
            app.PreviewFrameSlider.Enable = "on";
            app.updatePreviewFrame(0);

        end

        function updatePreviewFrame(app, timeSeconds)

            app.audioManager.audioListener.headRotationRad = ...
                app.audioManager.audioListener.rotationAtTime(timeSeconds);
            app.audioManager.audioListener.updateEarPositions();
            app.PositionsChart.refresh();

        end

        function updateRotationFieldEnable(app)

            fixedEnable = app.rotationControlEnable( ...
                app.FixedRotationRadioButton.Value);
            rateEnable = app.rotationControlEnable( ...
                app.FixedRateRadioButton.Value);
            sinusoidalEnable = app.rotationControlEnable( ...
                app.SinusoidalRadioButton.Value);
            app.HeadRotationEditField.Enable = fixedEnable;
            app.HeadRotationEditFieldLabel.Enable = fixedEnable;
            app.RotationRateEditField.Enable = rateEnable;
            app.RotationRateEditFieldLabel.Enable = rateEnable;
            app.FixedRateStartingRotationEditField.Enable = rateEnable;
            app.FixedRateStartingRotationEditFieldLabel.Enable = rateEnable;
            app.SinusoidalAmplitudeEditField.Enable = sinusoidalEnable;
            app.SinusoidalAmplitudeEditFieldLabel.Enable = sinusoidalEnable;
            app.SinusoidalOffsetEditField.Enable = sinusoidalEnable;
            app.SinusoidalOffsetEditFieldLabel.Enable = sinusoidalEnable;
            app.SinusoidalPhaseShiftEditField.Enable = sinusoidalEnable;
            app.SinusoidalPhaseShiftEditFieldLabel.Enable = sinusoidalEnable;
            app.SinusoidalPeriodEditField.Enable = sinusoidalEnable;
            app.SinusoidalPeriodEditFieldLabel.Enable = sinusoidalEnable;

        end

        function enableState = rotationControlEnable(~, isEnabled)

            if isEnabled

                enableState = "on";

            else

                enableState = "off";

            end

        end

        % Value changed function: SpeedofSoundEditField
        function SpeedofSoundEditFieldValueChanged(app, ~)
            app.audioManager.speedOfSound = app.SpeedofSoundEditField.Value;
            app.AudioConfigurationChanged();
        end

        % Value changed function: AttenuationRateEditField
        function AttenuationRateEditFieldValueChanged(app, ~)
            app.audioManager.attenuationRatePerMeter = ...
                app.AttenuationRateEditField.Value;
            app.AudioConfigurationChanged();
        end

        % Button pushed function: AddEmitterButton
        function AddEmitterButtonPushed(app, ~)
            newAudioEmitter = app.audioManager.addAudioEmitter();

            if isempty(newAudioEmitter)

                return;

            end

            app.createAudioEmitterComponent(newAudioEmitter);
            app.AudioConfigurationChanged();

            if numel(app.audioManager.audioEmitters) >= AudioManager.MAX_AUDIO_EMITTER_COUNT

                app.AddEmitterButton.Enable = "off";

            end

        end

        function createAudioEmitterComponent(app, audioEmitter)

            newAudioEmitterComponent = AudioEmitterComp(app.EmitterGrid);
            newAudioEmitterComponent.Layout.Row = double(audioEmitter.arrayIndex);
            newAudioEmitterComponent.Layout.Column = 1;
            newAudioEmitterComponent.initializeAudioEmitter( ...
                audioEmitter, ...
                app.audioManager, ...
                @()app.AudioEmitterComponentRemoved(), ...
                @()app.AudioConfigurationChanged());
            app.AudioEmitterComponentAdded();

        end

        function AudioEmitterComponentRemoved(app)
            app.AudioEmitterComponentAdded();
            app.AddEmitterButton.Enable = "on";
            app.AudioConfigurationChanged();
        end

        function AudioConfigurationChanged(app)
            app.PlayButton.Enable = "off";
            app.ExportButton.Enable = "off";
            app.PreviewFrameSlider.Enable = "off";
            app.isOutputSimulated = false;
            app.PositionsChart.refresh();
        end

        function AudioEmitterComponentAdded(app)
            emitterComponents = app.EmitterGrid.Children;

            for componentIndex = 1:numel(emitterComponents)

                if isa(emitterComponents(componentIndex), "AudioEmitterComp")

                    emitterComponents(componentIndex).Layout.Row = ...
                        double(emitterComponents(componentIndex).getAudioEmitterArrayIndex());
                    emitterComponents(componentIndex).Layout.Column = 1;

                end

            end

        end
    end

    % Component initialization
    methods (Access = private)

        % Create UIFigure and components
        function createComponents(app)

            % Create UIFigure and hide until all components are created
            app.UIFigure = uifigure('Visible', 'off');
            app.UIFigure.Position = [100 100 953 637];
            app.UIFigure.Name = 'MATLAB App';

            % Create PositionsPanel
            app.PositionsPanel = uipanel(app.UIFigure);
            app.PositionsPanel.Title = 'Positions';
            app.PositionsPanel.Position = [2 163 682 473];

            % Create PositionsGrid
            app.PositionsGrid = uigridlayout(app.PositionsPanel);
            app.PositionsGrid.ColumnWidth = {'1x'};
            app.PositionsGrid.RowHeight = {'1x'};
            app.PositionsGrid.Padding = [0 0 0 0];

            % Create PositionsChart
            app.PositionsChart = AudioMapChart( ...
                "Parent", app.PositionsGrid, ...
                "AudioManager", app.audioManager);
            app.PositionsChart.Layout.Row = 1;
            app.PositionsChart.Layout.Column = 1;

            % Create AudioEmittersPanel
            app.AudioEmittersPanel = uipanel(app.UIFigure);
            app.AudioEmittersPanel.Title = 'Audio Emitters';
            app.AudioEmittersPanel.Scrollable = 'on';
            app.AudioEmittersPanel.Position = [2 58 682 104];

            % Create GridLayout
            app.GridLayout = uigridlayout(app.AudioEmittersPanel);
            app.GridLayout.ColumnWidth = {'1x'};

            % Create EmitterGrid
            app.EmitterGrid = uigridlayout(app.GridLayout);
            app.EmitterGrid.ColumnWidth = {'1x'};
            app.EmitterGrid.RowHeight = repmat( ...
                {50}, 1, AudioManager.MAX_AUDIO_EMITTER_COUNT);
            app.EmitterGrid.Layout.Row = [1 2];
            app.EmitterGrid.Layout.Column = 1;
            app.EmitterGrid.Scrollable = 'on';

            % Create AddEmitterButton
            app.AddEmitterButton = uibutton(app.UIFigure, 'push');
            app.AddEmitterButton.ButtonPushedFcn = createCallbackFcn(app, @AddEmitterButtonPushed, true);
            app.AddEmitterButton.Position = [8 11 666 41];
            app.AddEmitterButton.Text = 'Add Emitter';
            app.createAudioEmitterComponent(app.audioManager.audioEmitters(1));

            % Create HeadRotationPanel
            app.HeadRotationPanel = uipanel(app.UIFigure);
            app.HeadRotationPanel.Title = 'Head Rotation';
            app.HeadRotationPanel.Position = [684 319 268 318];

            % Create RotationModeButtonGroup
            app.RotationModeButtonGroup = uibuttongroup(app.HeadRotationPanel);
            app.RotationModeButtonGroup.BorderType = 'none';
            app.RotationModeButtonGroup.Position = [8 8 252 280];

            % Create FixedRotationRadioButton
            app.FixedRotationRadioButton = uiradiobutton(app.RotationModeButtonGroup);
            app.FixedRotationRadioButton.Text = 'Fixed';
            app.FixedRotationRadioButton.Position = [4 254 240 22];
            app.FixedRotationRadioButton.Value = true;

            % Create HeadRotationEditFieldLabel
            app.HeadRotationEditFieldLabel = uilabel(app.RotationModeButtonGroup);
            app.HeadRotationEditFieldLabel.HorizontalAlignment = 'right';
            app.HeadRotationEditFieldLabel.Position = [4 228 146 22];
            app.HeadRotationEditFieldLabel.Text = 'Head Rotation (deg)';

            % Create HeadRotationEditField
            app.HeadRotationEditField = uieditfield( ...
                app.RotationModeButtonGroup, ...
                'numeric');
            app.HeadRotationEditField.ValueChangedFcn = createCallbackFcn( ...
                app, ...
                @HeadRotationEditFieldValueChanged, ...
                true);
            app.HeadRotationEditField.Position = [154 228 90 22];
            app.HeadRotationEditField.Value = ...
                rad2deg(app.audioManager.audioListener.fixedRotationRad);

            % Create FixedRateRadioButton
            app.FixedRateRadioButton = uiradiobutton(app.RotationModeButtonGroup);
            app.FixedRateRadioButton.Text = 'Fixed rotation rate';
            app.FixedRateRadioButton.Position = [4 200 240 22];

            % Create RotationRateEditFieldLabel
            app.RotationRateEditFieldLabel = uilabel(app.RotationModeButtonGroup);
            app.RotationRateEditFieldLabel.HorizontalAlignment = 'right';
            app.RotationRateEditFieldLabel.Position = [4 174 146 22];
            app.RotationRateEditFieldLabel.Text = 'Rotation Rate (deg/s)';

            % Create RotationRateEditField
            app.RotationRateEditField = uieditfield( ...
                app.RotationModeButtonGroup, ...
                'numeric');
            app.RotationRateEditField.ValueChangedFcn = createCallbackFcn( ...
                app, ...
                @RotationRateEditFieldValueChanged, ...
                true);
            app.RotationRateEditField.Position = [154 174 90 22];
            app.RotationRateEditField.Value = ...
                rad2deg(app.audioManager.audioListener.rotationRateRadPerSec);

            % Create FixedRateStartingRotationEditFieldLabel
            app.FixedRateStartingRotationEditFieldLabel = uilabel( ...
                app.RotationModeButtonGroup);
            app.FixedRateStartingRotationEditFieldLabel.HorizontalAlignment = 'right';
            app.FixedRateStartingRotationEditFieldLabel.Position = [4 148 146 22];
            app.FixedRateStartingRotationEditFieldLabel.Text = ...
                'Starting Rotation (deg)';

            % Create FixedRateStartingRotationEditField
            app.FixedRateStartingRotationEditField = uieditfield( ...
                app.RotationModeButtonGroup, ...
                'numeric');
            app.FixedRateStartingRotationEditField.ValueChangedFcn = ...
                createCallbackFcn( ...
                    app, ...
                    @FixedRateStartingRotationEditFieldValueChanged, ...
                    true);
            app.FixedRateStartingRotationEditField.Position = [154 148 90 22];
            app.FixedRateStartingRotationEditField.Value = rad2deg( ...
                app.audioManager.audioListener.fixedRateStartingRotationRad);

            % Create SinusoidalRadioButton
            app.SinusoidalRadioButton = uiradiobutton(app.RotationModeButtonGroup);
            app.SinusoidalRadioButton.Text = 'Sinusoidal';
            app.SinusoidalRadioButton.Position = [4 120 240 22];
            app.RotationModeButtonGroup.SelectionChangedFcn = createCallbackFcn( ...
                app, ...
                @RotationModeButtonGroupSelectionChanged, ...
                true);

            % Create SinusoidalAmplitudeEditFieldLabel
            app.SinusoidalAmplitudeEditFieldLabel = uilabel( ...
                app.RotationModeButtonGroup);
            app.SinusoidalAmplitudeEditFieldLabel.HorizontalAlignment = 'right';
            app.SinusoidalAmplitudeEditFieldLabel.Position = [4 94 146 22];
            app.SinusoidalAmplitudeEditFieldLabel.Text = 'Amplitude (deg)';

            % Create SinusoidalAmplitudeEditField
            app.SinusoidalAmplitudeEditField = uieditfield( ...
                app.RotationModeButtonGroup, ...
                'numeric');
            app.SinusoidalAmplitudeEditField.ValueChangedFcn = createCallbackFcn( ...
                app, ...
                @SinusoidalAmplitudeEditFieldValueChanged, ...
                true);
            app.SinusoidalAmplitudeEditField.Position = [154 94 90 22];
            app.SinusoidalAmplitudeEditField.Value = rad2deg( ...
                app.audioManager.audioListener.sinusoidalAmplitudeRad);

            % Create SinusoidalOffsetEditFieldLabel
            app.SinusoidalOffsetEditFieldLabel = uilabel( ...
                app.RotationModeButtonGroup);
            app.SinusoidalOffsetEditFieldLabel.HorizontalAlignment = 'right';
            app.SinusoidalOffsetEditFieldLabel.Position = [4 70 146 22];
            app.SinusoidalOffsetEditFieldLabel.Text = 'Offset (deg)';

            % Create SinusoidalOffsetEditField
            app.SinusoidalOffsetEditField = uieditfield( ...
                app.RotationModeButtonGroup, ...
                'numeric');
            app.SinusoidalOffsetEditField.ValueChangedFcn = createCallbackFcn( ...
                app, ...
                @SinusoidalOffsetEditFieldValueChanged, ...
                true);
            app.SinusoidalOffsetEditField.Position = [154 70 90 22];
            app.SinusoidalOffsetEditField.Value = rad2deg( ...
                app.audioManager.audioListener.sinusoidalOffsetRad);

            % Create SinusoidalPeriodEditFieldLabel
            app.SinusoidalPeriodEditFieldLabel = uilabel( ...
                app.RotationModeButtonGroup);
            app.SinusoidalPeriodEditFieldLabel.HorizontalAlignment = 'right';
            app.SinusoidalPeriodEditFieldLabel.Position = [4 46 146 22];
            app.SinusoidalPeriodEditFieldLabel.Text = 'Period (s)';

            % Create SinusoidalPeriodEditField
            app.SinusoidalPeriodEditField = uieditfield( ...
                app.RotationModeButtonGroup, ...
                'numeric');
            app.SinusoidalPeriodEditField.ValueChangedFcn = createCallbackFcn( ...
                app, ...
                @SinusoidalPeriodEditFieldValueChanged, ...
                true);
            app.SinusoidalPeriodEditField.Limits = [0 Inf];
            app.SinusoidalPeriodEditField.LowerLimitInclusive = 'off';
            app.SinusoidalPeriodEditField.Position = [154 46 90 22];
            app.SinusoidalPeriodEditField.Value = ...
                app.audioManager.audioListener.sinusoidalPeriodSeconds;

            % Create SinusoidalPhaseShiftEditFieldLabel
            app.SinusoidalPhaseShiftEditFieldLabel = uilabel( ...
                app.RotationModeButtonGroup);
            app.SinusoidalPhaseShiftEditFieldLabel.HorizontalAlignment = 'right';
            app.SinusoidalPhaseShiftEditFieldLabel.Position = [4 22 146 22];
            app.SinusoidalPhaseShiftEditFieldLabel.Text = 'Phase Shift (deg)';

            % Create SinusoidalPhaseShiftEditField
            app.SinusoidalPhaseShiftEditField = uieditfield( ...
                app.RotationModeButtonGroup, ...
                'numeric');
            app.SinusoidalPhaseShiftEditField.ValueChangedFcn = createCallbackFcn( ...
                app, ...
                @SinusoidalPhaseShiftEditFieldValueChanged, ...
                true);
            app.SinusoidalPhaseShiftEditField.Position = [154 22 90 22];
            app.SinusoidalPhaseShiftEditField.Value = rad2deg( ...
                app.audioManager.audioListener.sinusoidalPhaseShiftRad);

            % Create SimulationPanel
            app.SimulationPanel = uipanel(app.UIFigure);
            app.SimulationPanel.Title = 'Simulation';
            app.SimulationPanel.Position = [684 1 268 318];

            % Create AttenuationRateEditFieldLabel
            app.AttenuationRateEditFieldLabel = uilabel(app.SimulationPanel);
            app.AttenuationRateEditFieldLabel.HorizontalAlignment = 'right';
            app.AttenuationRateEditFieldLabel.Position = [5 260 170 22];
            app.AttenuationRateEditFieldLabel.Text = ...
                'Attenuation Rate (per meter)';

            % Create AttenuationRateEditField
            app.AttenuationRateEditField = uieditfield( ...
                app.SimulationPanel, ...
                'numeric');
            app.AttenuationRateEditField.ValueChangedFcn = ...
                createCallbackFcn( ...
                    app, ...
                    @AttenuationRateEditFieldValueChanged, ...
                    true);
            app.AttenuationRateEditField.Limits = [0 Inf];
            app.AttenuationRateEditField.Position = [181 260 73 22];
            app.AttenuationRateEditField.Value = ...
                app.audioManager.attenuationRatePerMeter;

            % Create SpeedofSoundEditFieldLabel
            app.SpeedofSoundEditFieldLabel = uilabel(app.SimulationPanel);
            app.SpeedofSoundEditFieldLabel.HorizontalAlignment = 'right';
            app.SpeedofSoundEditFieldLabel.Position = [10 230 135 22];
            app.SpeedofSoundEditFieldLabel.Text = 'Speed of Sound (m/s)';

            % Create SpeedofSoundEditField
            app.SpeedofSoundEditField = uieditfield(app.SimulationPanel, 'numeric');
            app.SpeedofSoundEditField.ValueChangedFcn = createCallbackFcn(app, @SpeedofSoundEditFieldValueChanged, true);
            app.SpeedofSoundEditField.Position = [151 230 103 22];
            app.SpeedofSoundEditField.Value = app.audioManager.speedOfSound;

            % Create PreviewFrameLabel
            app.PreviewFrameLabel = uilabel(app.SimulationPanel);
            app.PreviewFrameLabel.HorizontalAlignment = 'center';
            app.PreviewFrameLabel.Position = [15 190 239 22];
            app.PreviewFrameLabel.Text = 'Preview Frame';

            % Create PreviewFrameSlider
            app.PreviewFrameSlider = uislider(app.SimulationPanel);
            app.PreviewFrameSlider.ValueChangedFcn = createCallbackFcn( ...
                app, ...
                @PreviewFrameSliderValueChanged, ...
                true);
            app.PreviewFrameSlider.Limits = [0 1];
            app.PreviewFrameSlider.MajorTicks = linspace(0, 1, 20);
            app.PreviewFrameSlider.MajorTickLabels = ...
                {'0s', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', '', ''};
            app.PreviewFrameSlider.MinorTicks = [];
            app.PreviewFrameSlider.Position = [15 170 239 3];
            app.PreviewFrameSlider.Enable = 'off';

            % Create SimulateButton
            app.SimulateButton = uibutton(app.SimulationPanel, 'push');
            app.SimulateButton.ButtonPushedFcn = createCallbackFcn(app, @SimulateButtonPushed, true);
            app.SimulateButton.Position = [15 120 100 22];
            app.SimulateButton.Text = 'Simulate';

            % Create PlayButton
            app.PlayButton = uibutton(app.SimulationPanel, 'push');
            app.PlayButton.ButtonPushedFcn = createCallbackFcn(app, @PlayButtonPushed, true);
            app.PlayButton.Position = [124 120 130 22];
            app.PlayButton.Text = 'Play';
            app.PlayButton.Enable = 'off';

            % Create OutputFolderLabel
            app.OutputFolderLabel = uilabel(app.SimulationPanel);
            app.OutputFolderLabel.Position = [15 90 239 22];
            app.OutputFolderLabel.Text = 'Output Folder';

            % Create OutputFolderEditField
            app.OutputFolderEditField = uieditfield( ...
                app.SimulationPanel, ...
                'text');
            app.OutputFolderEditField.Position = [15 68 180 22];
            app.OutputFolderEditField.Value = pwd;

            % Create BrowseButton
            app.BrowseButton = uibutton(app.SimulationPanel, 'push');
            app.BrowseButton.ButtonPushedFcn = createCallbackFcn( ...
                app, ...
                @BrowseButtonPushed, ...
                true);
            app.BrowseButton.Position = [200 68 54 22];
            app.BrowseButton.Text = 'Browse';

            % Create OutputFileNameLabel
            app.OutputFileNameLabel = uilabel(app.SimulationPanel);
            app.OutputFileNameLabel.Position = [15 40 239 22];
            app.OutputFileNameLabel.Text = 'File Name';

            % Create OutputFileNameEditField
            app.OutputFileNameEditField = uieditfield( ...
                app.SimulationPanel, ...
                'text');
            app.OutputFileNameEditField.Position = [15 18 130 22];
            app.OutputFileNameEditField.Value = 'output';

            % Create ExportButton
            app.ExportButton = uibutton(app.SimulationPanel, 'push');
            app.ExportButton.ButtonPushedFcn = createCallbackFcn( ...
                app, ...
                @ExportButtonPushed, ...
                true);
            app.ExportButton.Position = [151 18 103 22];
            app.ExportButton.Text = 'Export MP3';
            app.ExportButton.Enable = 'off';
            app.updateRotationFieldEnable();

            % Show the figure after all components are created
            app.UIFigure.Visible = 'on';
        end
    end

    % App creation and deletion
    methods (Access = public)

        % Construct app
        function app = projectMain

            app.audioManager = AudioManager();

            % Create UIFigure and components
            createComponents(app)

            % Register the app with App Designer
            registerApp(app, app.UIFigure)

            if nargout == 0
                clear app
            end
        end

        % Code that executes before app deletion
        function delete(app)

            app.audioManager.resetAudioEmitters();

            clear sound;

            % Delete UIFigure when app is deleted
            delete(app.UIFigure)
        end
    end
end