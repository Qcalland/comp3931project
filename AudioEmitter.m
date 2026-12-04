classdef AudioEmitter < handle
    %UNTITLED Summary of this class goes here
    %   Detailed explanation goes here

    properties (SetObservable)
        positionX (1, 1) double
        positionY (1, 1) double
        volume (1, 1) double
        filePath (1, 1) string
        fileName (1, 1) string
        sampleRate (1, 1) double
        arrayIndex (1, 1) int8
        
        fileContents double
        
    end

    methods
        function obj = AudioEmitter(initialX,initialY, initialVol)

            obj.positionX = initialX;
            obj.positionY = initialY;
            obj.volume = initialVol;

        end

        function getAudioData(obj)
            
            [x, fs] = audioread(fullfile(obj.filePath, obj.fileName));

            obj.fileContents = x;
            obj.sampleRate = fs;

        end
    end
end