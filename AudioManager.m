classdef AudioManager < handle

    properties (Constant, Access = private)

        FRONT_FACTOR = 0.75
        NEAR_SIDE_FACTOR = 1.0
        FAR_SIDE_FACTOR = 0.1
        BACK_FACTOR = 0.4
        SIDE_ANGLE = pi / 2
        AUDIO_CHANNEL_COUNT = 2

    end

    properties(SetObservable)

        audioListener (1, 1) AudioListener = AudioListener(0, 0, 0)
        fs (1, 1) double = 44100
        speedOfSound (1, 1) double = 343
        audioEmitters AudioEmitter = AudioEmitter.Empty()
        attenuationRatePerMeter (1, 1) double
        
        audioOutput double

    end

    methods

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

            emitter = AudioEmitter(0, 1, 1.0);

            if  (length(obj.audioEmitters) >= 5)

                return;

            end

            obj.emitters(end + 1) = emitter;

            emitter.arrayIndex = length(obj.emitters);

            result = emitter;

        end

        function removeAudioEmitter(obj, index)

            obj.audioEmitters(index) = AudioEmitter.Empty();

            for index = index:5

                if (index ==  5)

                    obj.audioEmitters(index) = AudioEmitter.Empty();

                else    
                    
                    obj.audioEmitters(index) = obj.audioEmitters(index + 1);

                    obj.audioEmitters.arrayIndex = index;

                end
                
            end

        end

    end
    
end