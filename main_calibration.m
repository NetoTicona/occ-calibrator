clc; clear; close all;

% =========================================================================
% 1. CONFIGURACIÓN
% =========================================================================

% --- Rutas (EDITAR AQUÍ) ---
% Carpeta donde están tus videos (video_1.mp4, video_2.mp4...)
RUTA_VIDEOS = 'videos'; 

% Carpeta donde quieres guardar las máscaras resultantes
RUTA_MASKS  = 'masks';

% --- Parámetros de Procesamiento ---
MORPH_KERNEL = [9, 9];   % Tamaño del filtro de limpieza
UMBRAL_RATIO = 0.5;      % Umbral relativo (50% del máximo)

% --- Dimensiones Físicas del Celular (Honor X6 según tu chat anterior) ---
ANCHO_REAL_M = 0.151;    % Metros
ALTO_REAL_M  = 0.066;    % Metros
AREA_REAL_M2 = ANCHO_REAL_M * ALTO_REAL_M;

% =========================================================================
% 2. GENERACIÓN DE MÁSCARAS Y RECOLECCIÓN DE DATOS
% =========================================================================

% Crear carpeta de salida si no existe
if ~exist(RUTA_MASKS, 'dir')
    mkdir(RUTA_MASKS);
end

datos_X = []; % Almacenará 1/sqrt(Area)
datos_Y = []; % Almacenará Distancia (Z)

fprintf('=== INICIANDO CALIBRACIÓN OCC ===\n');
fprintf('Procesando 10 videos (0.5m a 5.0m)...\n\n');

for i = 1:10
    % Construir nombres de archivo
    nombreVideo = sprintf('video_%d.mp4', i);
    rutaVideoFull = fullfile(RUTA_VIDEOS, nombreVideo);
    
    nombreMask = sprintf('mask_%d.png', i);
    rutaMaskFull = fullfile(RUTA_MASKS, nombreMask);
    
    % Distancia conocida (Video 1=0.5m, Video 10=5.0m)
    distancia_Z = i * 0.5; 
    
    if exist(rutaVideoFull, 'file')
        fprintf('  [%d/10] Procesando %s (Distancia: %.1fm)... ', i, nombreVideo, distancia_Z);
        
        % --- LLAMADA A LA FUNCIÓN EXTERNA ---
        mascara = generar_mascara(rutaVideoFull, MORPH_KERNEL, UMBRAL_RATIO);
        
        if ~isempty(mascara)
            % Guardar máscara en disco
            imwrite(mascara, rutaMaskFull);
            
            % Calcular Área en Píxeles (contar blancos)
            area_px = sum(mascara(:));
            
            if area_px > 0
                % --- LA MATEMÁTICA DE LINEALIZACIÓN ---
                % X = 1 / raiz(Area)
                val_X = 1.0 / sqrt(area_px);
                
                datos_X = [datos_X; val_X]; %#ok<AGROW>
                datos_Y = [datos_Y; distancia_Z]; %#ok<AGROW>
                
                fprintf('OK. Área: %d px. Guardada mask.\n', area_px);
            else
                fprintf('ADVERTENCIA: Máscara vacía.\n');
            end
        else
            fprintf('FALLO al generar máscara.\n');
        end
    else
        fprintf('  [%d/10] %s NO ENCONTRADO. Saltando.\n', i, nombreVideo);
    end
end

% =========================================================================
% 3. CÁLCULO DE REGRESIÓN LINEAL (ALPHA Y BETA)
% =========================================================================

if length(datos_X) < 2
    error('No hay suficientes datos para calibrar. Revisa las rutas.');
end

fprintf('\n=== RESULTADOS DE CALIBRACIÓN ===\n');

% Ajuste lineal: Y = Alpha*X + Beta
% polyfit(x, y, 1) devuelve [pendiente, intercepto]
p = polyfit(datos_X, datos_Y, 1);

ALPHA = p(1);
BETA  = p(2);

% Calcular Focal (f) en píxeles para validación
% Formula: f = Alpha / sqrt(Area_Real)
focal_px = ALPHA / sqrt(AREA_REAL_M2);

fprintf('Ecuación obtenida: Z = %.4f * (1/sqrt(Area_px)) + %.4f\n', ALPHA, BETA);
fprintf('-------------------------------------------------\n');
fprintf('  ALPHA (Pendiente):  %.6f\n', ALPHA);
fprintf('  BETA  (Intercepto): %.6f\n', BETA);
fprintf('-------------------------------------------------\n');
fprintf('  Focal Calculada:    %.2f píxeles\n', focal_px);

% =========================================================================
% 4. GRÁFICA DE VALIDACIÓN
% =========================================================================
figure('Name', 'Curva de Calibración OCC', 'Color', 'w');
plot(datos_X, datos_Y, 'ro', 'MarkerSize', 8, 'LineWidth', 2); hold on;

% Dibujar la línea de tendencia
x_fit = linspace(min(datos_X), max(datos_X), 100);
y_fit = ALPHA * x_fit + BETA;
plot(x_fit, y_fit, 'b-', 'LineWidth', 2);

title('Calibración: Distancia vs Tamaño Aparente');
xlabel('Inverso de Raíz del Área (1 / \sqrt{Area_{px}})');
ylabel('Distancia Real Z (metros)');
legend('Datos Medidos', 'Ajuste Lineal', 'Location', 'best');
grid on;

fprintf('\n✓ Calibración finalizada. Copia ALPHA y BETA a tu código principal.\n');