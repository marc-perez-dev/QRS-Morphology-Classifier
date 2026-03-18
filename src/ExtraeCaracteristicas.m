function [features, names] = ExtraeCaracteristicas(QRS, fs)
    % ExtraeCaracteristicas Extrae un conjunto de características morfológicas de los QRS.
    %
    % Entradas:
    %   QRS: Matriz de [N_latidos x M_muestras]
    %   fs: Frecuencia de muestreo (Hz)
    %
    % Salidas:
    %   features: Matriz de [N_latidos x 4] con las características normalizadas.
    %   names: Nombres de las características extraídas.

    numLatidos = size(QRS, 1);
    f_raw = zeros(numLatidos, 6);
    
    for i = 1:numLatidos
        latido = QRS(i, :);
        
        % 1. Amplitud Pico a Pico
        f_raw(i, 1) = max(latido) - min(latido);
        
        % 2. Área bajo la curva (Rectificada)
        f_raw(i, 2) = sum(abs(latido));
        
        % 3. Pendiente Máxima (en V/s o unidades/s)
        f_raw(i, 3) = max(abs(diff(latido))) * fs;
        
        % 4. Número de Picos (Usando findpeaks)
        % Umbral mínimo para considerar un pico como válido
        umbral_pico = 0.1 * f_raw(i, 1);
        [pks, ~] = findpeaks(abs(latido), 'MinPeakHeight', umbral_pico);
        f_raw(i, 4) = length(pks);

        % 5. Asimetría (Skewness)
        % Mide la falta de simetría de la distribución de amplitud del latido
        f_raw(i, 5) = skewness(latido);

        % 6. Ancho del QRS (Duración aproximada)
        % Buscamos el punto de máxima amplitud absoluta (Pico R)
        [v_max, idx_max] = max(abs(latido));
        umbral_ancho = 0.1 * v_max; % Umbral al 10% del pico
        
        % Buscamos hacia atrás desde el pico el primer punto por debajo del umbral
        onset = find(abs(latido(1:idx_max)) < umbral_ancho, 1, 'last');
        if isempty(onset), onset = 1; end
        
        % Buscamos hacia adelante desde el pico el primer punto por debajo del umbral
        offset = find(abs(latido(idx_max:end)) < umbral_ancho, 1, 'first');
        if isempty(offset)
            offset = length(latido);
        else
            offset = offset + idx_max - 1;
        end
        
        f_raw(i, 6) = (offset - onset) / fs; % Ancho en segundos
    end
    
    % Normalización: Z-score (Estandarización)
    % Restamos la media y dividimos por la desviación típica para que cada
    % característica tenga media 0 y varianza 1.
    mu = mean(f_raw, 1);
    sigma = std(f_raw, 0, 1);
    
    % Evitar división por cero si alguna feature es constante (p. ej. si todos los QRS tienen el mismo NumPeaks)
    sigma(sigma == 0) = 1; 
    
    features = (f_raw - mu) ./ sigma;
    
    names = {'Vpp', 'Area', 'MaxSlope', 'NumPeaks', 'Skewness', 'Width'};
end
