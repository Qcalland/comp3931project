classdef AudioManager < handle

    properties (Constant, Access = private)

        FRONT_FACTOR = 0.75
        NEAR_SIDE_FACTOR = 1.0
        FAR_SIDE_FACTOR = 0.1
        BACK_FACTOR = 0.4
        SIDE_ANGLE = pi / 2

    end

    properties(SetObservable)

        audioListener (1, 1) AudioListener = AudioListener(0, 0, 0)
        fs (1, 1) double = 44100
        speedOfSound (1, 1) double = 343
        audioEmitters AudioEmitter
        attenuationRatePerMeter (1, 1) double
        
        audioOutput double

    end

    methods

        function calculateAudioSignals(obj)

            emitterCount = numel(obj.audioEmitters);

            audioSignals = [0, 0];

            for emitterIndex = 1:emitterCount

                currentEmitter = obj.audioEmitters(emitterIndex);

                attenuatedSignal = obj.attenuateAudio(currentEmitter);

                %TODO
  
            end

            obj.audioOutput = audioSignals;

        end

        function playSound(obj)

            sound(obj.audioOutput, obj.fs);

        end

        function result = attenuateAudio(obj, emitter)

            distance = obj.audioListener.getDistanceToAudioEmitter(emitter);
            attenuation = exp(-obj.attenuationRatePerMeter * distance);
            result = emitter.audioSignal .* attenuation;

        end

        function result = generateDelayFilter(obj, emitter)

            distance = obj.audioListener.getDistanceToAudioEmitter(emitter);
            delaySamples = round(distance / obj.speedOfSound * obj.fs);
            result = [zeros(delaySamples, 1); emitter.audioSignal(:)];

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

    end
    
end