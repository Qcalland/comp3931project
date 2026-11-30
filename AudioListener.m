classdef AudioListener < handle

    properties (Constant, Access = private)

        DEFAULT_EAR_SPACING = 0.18

    end

    properties(SetObservable)
    
        earSpacing (1, 1) double
        centerPositionX (1, 1) double
        centerPositionY (1, 1) double
        headRotationRad (1, 1) double
        rotationMode (1, 1) string {mustBeMember(rotationMode, ["fixed", "fixedRate", "sinusoidal"])} = "fixed"
        fixedRotationRad (1, 1) double = pi / 2
        fixedRateStartingRotationRad (1, 1) double = 0
        rotationRateRadPerSec (1, 1) double = 0
        sinusoidalAmplitudeRad (1, 1) double = pi / 4
        sinusoidalOffsetRad (1, 1) double = pi / 2
        sinusoidalPhaseShiftRad (1, 1) double = 0
        sinusoidalSecondsPerCycle (1, 1) double {mustBePositive} = 4

        leftEarVirtualPositionX (1, 1) double
        leftEarVirtualPositionY (1, 1) double
        rightEarVirtualPositionX (1, 1) double
        rightEarVirtualPositionY (1, 1) double

    end

    methods

        function obj = AudioListener(initialX, initialY, initialRotation)
    
            obj.centerPositionX = initialX;
            obj.centerPositionY = initialY;
            obj.headRotationRad = initialRotation;
            obj.fixedRotationRad = initialRotation;
            obj.earSpacing = obj.DEFAULT_EAR_SPACING;

            obj.updateEarPositions();

        end

        function rotation = rotationAtTime(obj, timeSeconds)

            switch obj.rotationMode

                case "fixed"

                    rotation = obj.fixedRotationRad .* ones(size(timeSeconds));

                case "fixedRate"

                    rotation = obj.fixedRateStartingRotationRad ...
                        + obj.rotationRateRadPerSec .* timeSeconds;

                case "sinusoidal"

                    rotation = obj.sinusoidalOffsetRad ...
                        + obj.sinusoidalAmplitudeRad .* sin( ...
                            2 * pi * timeSeconds / obj.sinusoidalSecondsPerCycle ...
                            + obj.sinusoidalPhaseShiftRad);

                otherwise

                    rotation = obj.fixedRotationRad .* ones(size(timeSeconds));

            end

        end

        function updateEarPositions(obj)

            [obj.leftEarVirtualPositionX, obj.leftEarVirtualPositionY, ...
                obj.rightEarVirtualPositionX, obj.rightEarVirtualPositionY] = ...
                obj.earPositionsAtRotation(obj.headRotationRad);

        end

        function [leftX, leftY, rightX, rightY] = earPositionsAtRotation(obj, rotationRad)

            halfSpacing = obj.earSpacing / 2;
            offsetX = halfSpacing * cos(rotationRad + pi / 2);
            offsetY = halfSpacing * sin(rotationRad + pi / 2);
            leftX = obj.centerPositionX + offsetX;
            leftY = obj.centerPositionY + offsetY;
            rightX = obj.centerPositionX - offsetX;
            rightY = obj.centerPositionY - offsetY;

        end

        function output = getDistanceToAudioEmitter(obj, emitter)

            output = obj.distancesAtRotation(emitter, obj.headRotationRad);

        end

        function output = distancesAtRotation(obj, emitter, rotationRad)

            [leftX, leftY, rightX, rightY] = obj.earPositionsAtRotation(rotationRad);
            leftDistance = hypot(leftX - emitter.positionX, leftY - emitter.positionY);
            rightDistance = hypot(rightX - emitter.positionX, rightY - emitter.positionY);
            output = [leftDistance, rightDistance];

        end

        function output = getAngleToAudioEmitter(obj, emitter)

            output = obj.angleAtRotation(emitter, obj.headRotationRad);

        end

        function output = angleAtRotation(obj, emitter, rotationRad)

            deltaX = emitter.positionX - obj.centerPositionX;
            deltaY = emitter.positionY - obj.centerPositionY;
            output = atan2(deltaY, deltaX) - rotationRad;
            output = atan2(sin(output), cos(output));

        end

    end

end