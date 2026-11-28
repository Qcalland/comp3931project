classdef AudioEmitterComp < matlab.ui.componentcontainer.ComponentContainer

    % Properties that correspond to underlying components
    properties (Access = private, Transient, NonCopyable)

        audioEmitter AudioEmitter = AudioEmitter.empty();
        audioManager AudioManager
        AudioEmitterListeners event.proplistener
        AudioEmitterRemovedFcn = []
        AudioEmitterUpdatedFcn = []

        XButton                  matlab.ui.control.Button
        BrowseButton             matlab.ui.control.Button
        AudioFileEditField       matlab.ui.control.EditField
        AudioFileEditFieldLabel  matlab.ui.control.Label
        VolumeEditField          matlab.ui.control.NumericEditField
        VolumeEditFieldLabel     matlab.ui.control.Label
        YEditField               matlab.ui.control.NumericEditField
        YEditFieldLabel          matlab.ui.control.Label
        XEditField               matlab.ui.control.NumericEditField
        XEditFieldLabel          matlab.ui.control.Label
        
    end

    % Callbacks that handle component events
    methods (Access = private)

        % Button pushed function: BrowseButton
        function BrowseButtonPushed(comp, ~)
            [fileName, filePath] = uigetfile( ...
                {'*.wav;*.mp3;*.m4a;*.flac;*.ogg', 'Audio Files'}, ...
                'Select an Audio File');

            if isequal(fileName, 0)

                return;

            end

            comp.selectAudioFile(fileName, filePath);
        end

        % Value changed function: AudioFileEditField
        function AudioFileEditFieldValueChanged(comp, ~)
            [filePath, fileName, fileExtension] = fileparts( ...
                comp.AudioFileEditField.Value);
            comp.selectAudioFile( ...
                string(fileName) + string(fileExtension), filePath);
        end

        % Value changed function: VolumeEditField
        function VolumeEditFieldValueChanged(comp, ~)
            comp.audioEmitter.volume = comp.VolumeEditField.Value;
            comp.notifyAudioEmitterUpdated();
        end

        % Value changed function: YEditField
        function YEditFieldValueChanged(comp, ~)
            comp.audioEmitter.positionY = comp.YEditField.Value;
            comp.notifyAudioEmitterUpdated();
        end

        % Value changed function: XEditField
        function XEditFieldValueChanged(comp, ~)
            comp.audioEmitter.positionX = comp.XEditField.Value;
            comp.notifyAudioEmitterUpdated();
        end

        % Button pushed function: XButton
        function XButtonPushed(comp, ~)
            comp.removeAudioEmitter();
        end

        function notifyAudioEmitterUpdated(comp)
            if ~isempty(comp.AudioEmitterUpdatedFcn)

                comp.AudioEmitterUpdatedFcn();

            end
        end
    end

    methods (Access = protected)

        function attachListeners(comp)
            
            comp.AudioEmitterListeners = [
                listener(comp.audioEmitter, "filePath", "PostSet", @(src, evt)update(comp))
            ];

        end
        
        % Code that executes when the value of a property is changed
        function update(comp)
            % Use this function to update the underlying components
            if isempty(comp.audioEmitter)

            else

                comp.AudioFileEditField.Value = fullfile( ...
                    comp.audioEmitter.filePath, comp.audioEmitter.fileName);
                comp.VolumeEditField.Value = comp.audioEmitter.volume;
                comp.XEditField.Value = comp.audioEmitter.positionX;
                comp.YEditField.Value = comp.audioEmitter.positionY;

            end
        end

        % Create the underlying components
        function setup(comp)

            comp.Position = [1 1 632 55];

            % Create XEditFieldLabel
            comp.XEditFieldLabel = uilabel(comp);
            comp.XEditFieldLabel.HorizontalAlignment = 'center';
            comp.XEditFieldLabel.Position = [16 29 25 22];
            comp.XEditFieldLabel.Text = 'X';

            % Create XEditField
            comp.XEditField = uieditfield(comp, 'numeric');
            comp.XEditField.ValueChangedFcn = matlab.apps.createCallbackFcn(comp, @XEditFieldValueChanged, true);
            comp.XEditField.HorizontalAlignment = 'center';
            comp.XEditField.Position = [10 8 38 22];

            % Create YEditFieldLabel
            comp.YEditFieldLabel = uilabel(comp);
            comp.YEditFieldLabel.HorizontalAlignment = 'center';
            comp.YEditFieldLabel.Position = [66 29 25 22];
            comp.YEditFieldLabel.Text = 'Y';

            % Create YEditField
            comp.YEditField = uieditfield(comp, 'numeric');
            comp.YEditField.ValueChangedFcn = matlab.apps.createCallbackFcn(comp, @YEditFieldValueChanged, true);
            comp.YEditField.HorizontalAlignment = 'center';
            comp.YEditField.Position = [60 8 38 22];

            % Create VolumeEditFieldLabel
            comp.VolumeEditFieldLabel = uilabel(comp);
            comp.VolumeEditFieldLabel.HorizontalAlignment = 'right';
            comp.VolumeEditFieldLabel.Position = [142 30 45 22];
            comp.VolumeEditFieldLabel.Text = 'Volume';

            % Create VolumeEditField
            comp.VolumeEditField = uieditfield(comp, 'numeric');
            comp.VolumeEditField.Limits = [0 Inf];
            comp.VolumeEditField.ValueDisplayFormat = '%.2f';
            comp.VolumeEditField.ValueChangedFcn = matlab.apps.createCallbackFcn(comp, @VolumeEditFieldValueChanged, true);
            comp.VolumeEditField.Position = [110 9 100 22];
            comp.VolumeEditField.Value = 1;

            % Create AudioFileEditFieldLabel
            comp.AudioFileEditFieldLabel = uilabel(comp);
            comp.AudioFileEditFieldLabel.HorizontalAlignment = 'right';
            comp.AudioFileEditFieldLabel.Position = [219 30 58 22];
            comp.AudioFileEditFieldLabel.Text = 'Audio File';

            % Create AudioFileEditField
            comp.AudioFileEditField = uieditfield(comp, 'text');
            comp.AudioFileEditField.ValueChangedFcn = matlab.apps.createCallbackFcn(comp, @AudioFileEditFieldValueChanged, true);
            comp.AudioFileEditField.Position = [219 9 264 22];

            % Create BrowseButton
            comp.BrowseButton = uibutton(comp, 'push');
            comp.BrowseButton.ButtonPushedFcn = matlab.apps.createCallbackFcn(comp, @BrowseButtonPushed, true);
            comp.BrowseButton.Position = [496 8 67 22];
            comp.BrowseButton.Text = 'Browse';

            % Create XButton
            comp.XButton = uibutton(comp, 'push');
            comp.XButton.ButtonPushedFcn = matlab.apps.createCallbackFcn(comp, @XButtonPushed, true);
            comp.XButton.Position = [577 8 45 22];
            comp.XButton.Text = 'X';
        end
    end
    methods (Access = public)
        
        function initializeAudioEmitter( ...
                comp, emitter, audioManager, removedCallback, updatedCallback)
            comp.audioEmitter = emitter;
            comp.audioManager = audioManager;
            comp.AudioEmitterRemovedFcn = removedCallback;
            comp.AudioEmitterUpdatedFcn = updatedCallback;
            comp.attachListeners();
            comp.update();
        end

        function result = getAudioEmitterArrayIndex(comp)
            result = comp.audioEmitter.arrayIndex;
        end

        function selectAudioFile(comp, fileName, filePath)
            comp.audioEmitter.fileName = string(fileName);
            comp.audioEmitter.filePath = string(filePath);
            comp.audioEmitter.getAudioData();
            comp.update();
            comp.notifyAudioEmitterUpdated();
        end

        function removeAudioEmitter(comp)
            emitter = comp.audioEmitter;
            emitterIndex = emitter.arrayIndex;
            removedCallback = comp.AudioEmitterRemovedFcn;

            comp.audioManager.removeAudioEmitter(emitterIndex);
            delete(comp.AudioEmitterListeners);
            comp.audioEmitter = AudioEmitter.empty();
            delete(emitter);

            delete(comp);

            if ~isempty(removedCallback)

                removedCallback();

            end

        end

    end    
end