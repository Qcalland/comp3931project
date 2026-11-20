classdef AudioManager < handle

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

            listenerAngle = obj.audioListener.getAngleToAudioEmitter(emiller);

        end

    end
    
end