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

            useTimeVaryingRotation = obj.audioListener.rotationMode ~= "fixed";

            for emitterIndex = 1:emitterCount

                currentEmitter = obj.audioEmitters(emitterIndex);
                monoSignal = mean(currentEmitter.fileContents, 2);
                volumeAdjustedSignal = monoSignal .* currentEmitter.volume;

                if useTimeVaryingRotation

                    processedSignal = obj.renderTimeVaryingEmitter( ...
                        currentEmitter, ...
                        volumeAdjustedSignal);

                else

                    attenuatedSignal = obj.attenuateAudio( ...
                        currentEmitter, ...
                        volumeAdjustedSignal);
                    delayedSignal = obj.generateDelayFilter( ...
                        currentEmitter, ...
                        attenuatedSignal);
                    crossfeedFactors = obj.getCrossfeedFactors(currentEmitter);
                    processedSignal = delayedSignal .* crossfeedFactors;

                end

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

                delayFilter = zeros(delaySamples(channelIndex) + 1, 1);
                delayFilter(end) = 1;
                delayedChannel = conv( ...
                    audioSignal(:, channelIndex), ...
                    delayFilter);
                result(1:size(delayedChannel, 1), channelIndex) = ...
                    delayedChannel;

            end

        end

        function result = getCrossfeedFactors(obj, emitter)

            listenerAngle = obj.audioListener.getAngleToAudioEmitter(emitter);
            result = obj.crossfeedFactorsAtAngle(listenerAngle);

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

    methods (Access = private)

        function result = crossfeedFactorsAtAngle(obj, listenerAngle)

            angleMagnitude = abs(listenerAngle);
            frontSide = angleMagnitude <= obj.SIDE_ANGLE;
            frontInterpolation = angleMagnitude ./ obj.SIDE_ANGLE;
            backInterpolation = ...
                (angleMagnitude - obj.SIDE_ANGLE) ./ obj.SIDE_ANGLE;
            nearFront = obj.FRONT_FACTOR ...
                + (obj.NEAR_SIDE_FACTOR - obj.FRONT_FACTOR) .* frontInterpolation;
            farFront = obj.FRONT_FACTOR ...
                + (obj.FAR_SIDE_FACTOR - obj.FRONT_FACTOR) .* frontInterpolation;
            nearBack = obj.NEAR_SIDE_FACTOR ...
                + (obj.BACK_FACTOR - obj.NEAR_SIDE_FACTOR) .* backInterpolation;
            farBack = obj.FAR_SIDE_FACTOR ...
                + (obj.BACK_FACTOR - obj.FAR_SIDE_FACTOR) .* backInterpolation;
            nearFactor = nearFront .* frontSide + nearBack .* ~frontSide;
            farFactor = farFront .* frontSide + farBack .* ~frontSide;
            positiveAngle = listenerAngle > 0;
            negativeAngle = listenerAngle < 0;
            zeroAngle = ~(positiveAngle | negativeAngle);
            leftFactor = nearFactor .* positiveAngle ...
                + farFactor .* negativeAngle ...
                + nearFactor .* zeroAngle;
            rightFactor = farFactor .* positiveAngle ...
                + nearFactor .* negativeAngle ...
                + nearFactor .* zeroAngle;
            result = [leftFactor(:), rightFactor(:)];

        end

        function processedSignal = renderTimeVaryingEmitter(obj, emitter, audioSignal)

            listener = obj.audioListener;
            audioSignal = audioSignal(:);
            signalLength = size(audioSignal, 1);
            centerDistance = hypot( ...
                emitter.positionX - listener.centerPositionX, ...
                emitter.positionY - listener.centerPositionY);
            maxDistance = centerDistance + listener.earSpacing / 2;
            maxDelaySamples = ceil(maxDistance / obj.speedOfSound * obj.fs) + 1;
            outputLength = signalLength + maxDelaySamples;
            timeSeconds = (0:outputLength - 1).' / obj.fs;
            rotation = listener.rotationAtTime(timeSeconds);
            distance = listener.distancesAtRotation(emitter, rotation);
            attenuation = exp(-obj.attenuationRatePerMeter .* distance);
            listenerAngle = listener.angleAtRotation(emitter, rotation);
            gain = attenuation .* obj.crossfeedFactorsAtAngle(listenerAngle);
            delaySamples = distance ./ obj.speedOfSound .* obj.fs;
            processedSignal = zeros(outputLength, obj.AUDIO_CHANNEL_COUNT);
            processedSignal(:, 1) = obj.applyVariableDelay( ...
                audioSignal, ...
                delaySamples(:, 1), ...
                gain(:, 1));
            processedSignal(:, 2) = obj.applyVariableDelay( ...
                audioSignal, ...
                delaySamples(:, 2), ...
                gain(:, 2));

        end

        function channel = applyVariableDelay(~, audioSignal, delaySamples, gain)

            signalLength = size(audioSignal, 1);
            outputLength = size(delaySamples, 1);
            sourceIndex = (1:outputLength).' - delaySamples;

            if signalLength < 2

                channel = zeros(outputLength, 1);

                if signalLength == 1

                    inRange = sourceIndex >= 1 & sourceIndex < 2;
                    channel(inRange) = audioSignal(1);

                end

            else

                channel = interp1( ...
                    (1:signalLength).', ...
                    audioSignal, ...
                    sourceIndex, ...
                    "linear", ...
                    0);

            end

            channel = channel .* gain;

        end

    end
    
end