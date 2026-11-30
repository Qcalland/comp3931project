classdef AudioManager < handle

    properties (Constant)

        MAX_AUDIO_EMITTER_COUNT = 5

    end

    properties (Constant, Access = private)

        FRONT_FACTOR = 0.75
        NEAR_SIDE_FACTOR = 1.0
        FAR_SIDE_FACTOR = 0.1
        BACK_FACTOR = 0.4
        SIDE_ANGLE = pi / 2
        AUDIO_CHANNEL_COUNT = 2

    end

    properties(SetObservable)

        audioListener (1, 1) AudioListener = AudioListener(0, 0, pi / 2)
        fs (1, 1) double = 44100
        speedOfSound (1, 1) double = 343
        audioEmitters AudioEmitter = AudioEmitter.empty()
        attenuationRatePerMeter (1, 1) double {mustBeNonnegative} = 0
        
        audioOutput double

    end

    methods

        function obj = AudioManager()

            obj.resetAudioEmitters();

        end

        function resetAudioEmitters(obj)

            initialAudioEmitter = AudioEmitter(0, 5, 1.0);
            initialAudioEmitter.arrayIndex = 1;
            obj.audioEmitters = initialAudioEmitter;

        end

        function calculateAudioSignals(obj)

            emitterCount = numel(obj.audioEmitters);

            audioSignals = zeros(1, obj.AUDIO_CHANNEL_COUNT);

            for emitterIndex = 1:emitterCount

                currentEmitter = obj.audioEmitters(emitterIndex);
                monoSignal = mean(currentEmitter.fileContents, 2);
                volumeAdjustedSignal = monoSignal .* currentEmitter.volume;
                attenuatedSignal = obj.attenuateAudio(currentEmitter, volumeAdjustedSignal);
                delayedSignal = obj.generateDelayFilter(currentEmitter, attenuatedSignal);
                crossfeedFactors = obj.getCrossfeedFactors(currentEmitter);
                processedSignal = delayedSignal .* crossfeedFactors;
                processedSignalLength = size(processedSignal, 1);

                if size(audioSignals, 1) < processedSignalLength

                    audioSignals(end + 1:processedSignalLength, :) = 0;

                end

                audioSignals(1:processedSignalLength, :) = ...
                    audioSignals(1:processedSignalLength, :) + processedSignal;
  
            end

            peakAmplitude = max(abs(audioSignals), [], "all");

            if peakAmplitude > 0

                audioSignals = audioSignals ./ peakAmplitude;

            end

            obj.audioOutput = audioSignals;

        end

        function playSound(obj)

            sound(obj.audioOutput, obj.fs);

        end

        function result = attenuateAudio(obj, emitter, audioSignal)

            distance = obj.audioListener.getDistanceToAudioEmitter(emitter);
            attenuation = exp(-obj.attenuationRatePerMeter * distance);
            result = audioSignal .* attenuation;

        end

        function result = generateDelayFilter(obj, emitter, audioSignal)

            distance = obj.audioListener.getDistanceToAudioEmitter(emitter);
            delaySamples = round(distance / obj.speedOfSound * obj.fs);
            signalLength = size(audioSignal, 1);
            outputLength = signalLength + max(delaySamples);
            result = zeros(outputLength, obj.AUDIO_CHANNEL_COUNT);

            for channelIndex = 1:obj.AUDIO_CHANNEL_COUNT

                outputStartIndex = delaySamples(channelIndex) + 1;
                outputEndIndex = outputStartIndex + signalLength - 1;
                result(outputStartIndex:outputEndIndex, channelIndex) = ...
                    audioSignal(:, channelIndex);

            end

        end

        function result = getCrossfeedFactors(obj, emitter)

            listenerAngle = obj.audioListener.getAngleToAudioEmitter(emitter);
            angleMagnitude = abs(listenerAngle);

            if angleMagnitude <= obj.SIDE_ANGLE

                interpolationFactor = angleMagnitude / obj.SIDE_ANGLE;
                nearFactor = obj.FRONT_FACTOR ...
                    + (obj.NEAR_SIDE_FACTOR - obj.FRONT_FACTOR) * interpolationFactor;
                farFactor = obj.FRONT_FACTOR ...
                    + (obj.FAR_SIDE_FACTOR - obj.FRONT_FACTOR) * interpolationFactor;

            else

                interpolationFactor = (angleMagnitude - obj.SIDE_ANGLE) / obj.SIDE_ANGLE;
                nearFactor = obj.NEAR_SIDE_FACTOR ...
                    + (obj.BACK_FACTOR - obj.NEAR_SIDE_FACTOR) * interpolationFactor;
                farFactor = obj.FAR_SIDE_FACTOR ...
                    + (obj.BACK_FACTOR - obj.FAR_SIDE_FACTOR) * interpolationFactor;

            end

            if listenerAngle > 0

                result = [nearFactor, farFactor];

            elseif listenerAngle < 0

                result = [farFactor, nearFactor];

            else

                result = [nearFactor, nearFactor];

            end

        end

        function result = addAudioEmitter(obj)

            result = AudioEmitter.empty();

            if numel(obj.audioEmitters) >= obj.MAX_AUDIO_EMITTER_COUNT

                return;

            end

            result = AudioEmitter(0, 0, 1.0);
            obj.audioEmitters(end + 1) = result;

            result.arrayIndex = numel(obj.audioEmitters);

        end

        function removeAudioEmitter(obj, index)

            obj.audioEmitters(index) = [];

            for emitterIndex = index:numel(obj.audioEmitters)

                obj.audioEmitters(emitterIndex).arrayIndex = emitterIndex;

            end

        end

    end
    
end