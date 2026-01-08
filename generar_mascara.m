function mascara = generar_mascara(rutaVideo, kernelSize, umbralRatio)
%GENERAR_MASCARA Extrae la silueta del dispositivo OCC de un video
%   Entradas:
%     rutaVideo: Ruta completa al archivo .mp4
%     kernelSize: Vector [h, w] para elemento estructurante (ej: [9,9])
%     umbralRatio: Factor relativo para binarizar (ej: 0.5)
%   Salida:
%     mascara: Imagen lógica (binaria) con la silueta detectada

    % 1. Configuración interna
    nFramesLectura = 100; % Leemos solo los primeros 100 frames
    
    try
        v = VideoReader(rutaVideo);
        numFrames = min(nFramesLectura, v.NumFrames);
        
        % 2. Leer frames y convertir a double
        frames = read(v, [1 numFrames]);
        framesDouble = double(frames);
        
        % 3. Calcular actividad temporal (Desviación Estándar)
        % Dimensión 4 es el tiempo. Detecta qué píxeles cambian.
        stdRGB = std(framesDouble, 0, 4);
        
        % 4. Colapsar canales de color (Suma RGB)
        mapaActividad = sum(stdRGB, 3);
        
        % 5. Normalizar de 0 a 1
        maxVal = max(mapaActividad, [], 'all');
        if maxVal > 0
            mapaActividad = mapaActividad / maxVal;
        else
            mapaActividad = zeros(size(mapaActividad));
        end
        
        % 6. Limpieza morfológica (imopen)
        % Usamos el kernelSize que pasaste (ej. [9,9])
        se = strel('rectangle', kernelSize);
        imgLimpia = imopen(mapaActividad, se);
        
        % 7. Binarización
        % Usamos el umbralRatio que pasaste (ej. 0.5)
        umbralAbsoluto = max(imgLimpia, [], 'all') * umbralRatio;
        mascara = imgLimpia > umbralAbsoluto;
        
    catch ME
        warning('Error procesando %s: %s', rutaVideo, ME.message);
        mascara = [];
    end
end