classdef projectMain < matlab.apps.AppBase

    % Properties that correspond to app components
    properties (Access = public)

        audioManager (1, 1) AudioManager = AudioManager()

        UIFigure                    matlab.ui.Figure
        SimulationPanel             matlab.ui.container.Panel
        PlayButton                  matlab.ui.control.Button
        SimulateButton              matlab.ui.control.Button
        HeadRotationEditField       matlab.ui.control.NumericEditField
        HeadRotationEditFieldLabel  matlab.ui.control.Label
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

    % Callbacks that handle component events
    methods (Access = private)

        % Button pushed function: SimulateButton
        function SimulateButtonPushed(app, ~)
            app.PlayButton.Enable = "off";
            app.audioManager.calculateAudioSignals();
            app.PlayButton.Enable = "on";
        end

        % Button pushed function: PlayButton
        function PlayButtonPushed(app, ~)
            if strcmp(app.PlayButton.Enable, "off")

                return;

            end

            app.audioManager.playSound();
        end

        % Value changed function: HeadRotationEditField
        function HeadRotationEditFieldValueChanged(app, ~)
            app.audioManager.audioListener.headRotationRad = ...
                deg2rad(app.HeadRotationEditField.Value);
            app.audioManager.audioListener.updateEarPositions();
            app.AudioConfigurationChanged();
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

            % Create SimulationPanel
            app.SimulationPanel = uipanel(app.UIFigure);
            app.SimulationPanel.Title = 'Simulation';
            app.SimulationPanel.Position = [684 1 268 636];

            % Create AttenuationRateEditFieldLabel
            app.AttenuationRateEditFieldLabel = uilabel(app.SimulationPanel);
            app.AttenuationRateEditFieldLabel.HorizontalAlignment = 'right';
            app.AttenuationRateEditFieldLabel.Position = [5 584 170 22];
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
            app.AttenuationRateEditField.Position = [181 584 73 22];
            app.AttenuationRateEditField.Value = ...
                app.audioManager.attenuationRatePerMeter;

            % Create SpeedofSoundEditFieldLabel
            app.SpeedofSoundEditFieldLabel = uilabel(app.SimulationPanel);
            app.SpeedofSoundEditFieldLabel.HorizontalAlignment = 'right';
            app.SpeedofSoundEditFieldLabel.Position = [10 551 135 22];
            app.SpeedofSoundEditFieldLabel.Text = 'Speed of Sound (m/s)';

            % Create SpeedofSoundEditField
            app.SpeedofSoundEditField = uieditfield(app.SimulationPanel, 'numeric');
            app.SpeedofSoundEditField.ValueChangedFcn = createCallbackFcn(app, @SpeedofSoundEditFieldValueChanged, true);
            app.SpeedofSoundEditField.Position = [151 551 103 22];
            app.SpeedofSoundEditField.Value = app.audioManager.speedOfSound;

            % Create HeadRotationEditFieldLabel
            app.HeadRotationEditFieldLabel = uilabel(app.SimulationPanel);
            app.HeadRotationEditFieldLabel.HorizontalAlignment = 'right';
            app.HeadRotationEditFieldLabel.Position = [10 518 135 22];
            app.HeadRotationEditFieldLabel.Text = 'Head Rotation (deg)';

            % Create HeadRotationEditField
            app.HeadRotationEditField = uieditfield(app.SimulationPanel, 'numeric');
            app.HeadRotationEditField.ValueChangedFcn = createCallbackFcn(app, @HeadRotationEditFieldValueChanged, true);
            app.HeadRotationEditField.Position = [151 518 103 22];
            app.HeadRotationEditField.Value = ...
                rad2deg(app.audioManager.audioListener.headRotationRad);

            % Create SimulateButton
            app.SimulateButton = uibutton(app.SimulationPanel, 'push');
            app.SimulateButton.ButtonPushedFcn = createCallbackFcn(app, @SimulateButtonPushed, true);
            app.SimulateButton.Position = [15 481 100 22];
            app.SimulateButton.Text = 'Simulate';

            % Create PlayButton
            app.PlayButton = uibutton(app.SimulationPanel, 'push');
            app.PlayButton.ButtonPushedFcn = createCallbackFcn(app, @PlayButtonPushed, true);
            app.PlayButton.Position = [124 481 130 22];
            app.PlayButton.Text = 'Play';
            app.PlayButton.Enable = 'off';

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

            % Delete UIFigure when app is deleted
            delete(app.UIFigure)
        end
    end
end