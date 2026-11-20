classdef AudioListener < handle

    properties (Constant, Access = private)

        DEFAULT_EAR_SPACING = 0.18

    end

    properties(SetObservable)
    
        earSpacing (1, 1) double
        centerPositionX (1, 1) double
        centerPositionY (1, 1) double
        headRotationRad (1, 1) double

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
            obj.earSpacing = obj.DEFAULT_EAR_SPACING;

            obj.updateEarPositions();

        end

        function updateEarPositions(obj)

            halfSpacing = obj.earSpacing / 2;
            offsetX = halfSpacing * cos(obj.headRotationRad + pi / 2);
            offsetY = halfSpacing * sin(obj.headRotationRad + pi / 2);
            obj.leftEarVirtualPositionX = obj.centerPositionX + offsetX;
            obj.leftEarVirtualPositionY = obj.centerPositionY + offsetY;
            obj.rightEarVirtualPositionX = obj.centerPositionX - offsetX;
            obj.rightEarVirtualPositionY = obj.centerPositionY - offsetY;

        end

        function output = getDistanceToAudioEmitter(obj, emitter)
            
            leftDistance = hypot(obj.leftEarVirtualPositionX - emitter.positionX, ...
                obj.leftEarVirtualPositionY - emitter.positionY);
            rightDistance = hypot(obj.rightEarVirtualPositionX - emitter.positionX, ...
                obj.rightEarVirtualPositionY - emitter.positionY);
            output = [leftDistance, rightDistance];

        end

        function output = getAngleToAudioEmitter(obj, emitter)
            
            deltaX = emitter.positionX - obj.centerPositionX;
            deltaY = emitter.positionY - obj.centerPositionY;
            output = atan2(deltaY, deltaX) - obj.headRotationRad;
            output = atan2(sin(output), cos(output));

        end

    end

end